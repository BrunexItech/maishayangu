/// §8 cycle prediction logic — pure, local-only (§16.3 #3: cycle data never
/// leaves the device by default). Every rule below is a direct spec
/// requirement, not an approximation:
///
/// 1. No predictions until at least 2 completed cycles are logged.
/// 2. Average cycle length = mean of the last up to 6 completed cycles,
///    excluding outliers more than 2 standard deviations from the mean
///    (flagged, not deleted).
/// 3. Next period estimate = last period start + average length, shown as a
///    window: ± max(2 days, 1 SD), rounded to whole days.
/// 4. Estimated ovulation ≈ next period start − 14 days; fertile window ≈
///    ovulation − 5 to ovulation + 1. Always labelled "estimate".
/// 5. If the SD exceeds 7 days, mark the cycle "irregular": widen the
///    window and turn off fertility estimates by default.
/// 6. Recompute whenever the user edits past data; never silently move
///    logged dates — this module only ever reads [completedCycles], never
///    mutates it.
library;

import 'dart:math';

class CompletedCycle {
  const CompletedCycle({required this.periodStart, required this.lengthDays});
  final DateTime periodStart;
  final int lengthDays; // days from this period's start to the next period's start
}

class CyclePrediction {
  const CyclePrediction({
    required this.hasEnoughData,
    this.averageLengthDays,
    this.standardDeviationDays,
    this.nextPeriodEstimate,
    this.windowDays,
    this.isIrregular = false,
    this.fertileWindowEnabled = true,
    this.ovulationEstimate,
    this.fertileWindowStart,
    this.fertileWindowEnd,
    this.excludedOutlierCount = 0,
  });

  /// Rule 1: fewer than 2 completed cycles -> show "log 2 periods" instead.
  final bool hasEnoughData;
  final double? averageLengthDays;
  final double? standardDeviationDays;
  final DateTime? nextPeriodEstimate;
  final int? windowDays;
  /// Rule 5: SD > 7 days.
  final bool isIrregular;
  /// Rule 5: off by default once irregular.
  final bool fertileWindowEnabled;
  final DateTime? ovulationEstimate;
  final DateTime? fertileWindowStart;
  final DateTime? fertileWindowEnd;
  final int excludedOutlierCount;
}

CyclePrediction predictNextCycle(List<CompletedCycle> completedCycles) {
  if (completedCycles.length < 2) {
    return const CyclePrediction(hasEnoughData: false);
  }

  // Rule 2: last up to 6 completed cycles, most recent first.
  final sorted = [...completedCycles]..sort((a, b) => b.periodStart.compareTo(a.periodStart));
  final recent = sorted.take(6).toList();
  final lengths = recent.map((c) => c.lengthDays.toDouble()).toList();

  final mean = lengths.reduce((a, b) => a + b) / lengths.length;
  final variance = lengths.map((l) => pow(l - mean, 2)).reduce((a, b) => a + b) / lengths.length;
  final stdDev = sqrt(variance);

  // Outliers >2 SD from the mean are excluded from the average, not deleted
  // from the user's history — [completedCycles] itself is never touched.
  final nonOutliers = lengths.where((l) => (l - mean).abs() <= 2 * stdDev).toList();
  final excludedCount = lengths.length - nonOutliers.length;
  final finalLengths = nonOutliers.isEmpty ? lengths : nonOutliers;
  final averageLength = finalLengths.reduce((a, b) => a + b) / finalLengths.length;

  final finalMean = finalLengths.reduce((a, b) => a + b) / finalLengths.length;
  final finalVariance = finalLengths.map((l) => pow(l - finalMean, 2)).reduce((a, b) => a + b) / finalLengths.length;
  final finalStdDev = sqrt(finalVariance);

  final lastPeriodStart = sorted.first.periodStart;
  final nextPeriodEstimate = lastPeriodStart.add(Duration(days: averageLength.round()));

  // Rule 3: window = ± max(2 days, 1 SD), rounded to whole days.
  final windowDays = max(2, finalStdDev.round());

  // Rule 5: irregular if SD exceeds 7 days.
  final isIrregular = finalStdDev > 7;

  // Rule 4: ovulation/fertile window, only meaningful if not irregular.
  DateTime? ovulationEstimate;
  DateTime? fertileStart;
  DateTime? fertileEnd;
  if (!isIrregular) {
    ovulationEstimate = nextPeriodEstimate.subtract(const Duration(days: 14));
    fertileStart = ovulationEstimate.subtract(const Duration(days: 5));
    fertileEnd = ovulationEstimate.add(const Duration(days: 1));
  }

  return CyclePrediction(
    hasEnoughData: true,
    averageLengthDays: averageLength,
    standardDeviationDays: finalStdDev,
    nextPeriodEstimate: nextPeriodEstimate,
    windowDays: windowDays,
    isIrregular: isIrregular,
    fertileWindowEnabled: !isIrregular,
    ovulationEstimate: ovulationEstimate,
    fertileWindowStart: fertileStart,
    fertileWindowEnd: fertileEnd,
    excludedOutlierCount: excludedCount,
  );
}

/// §8 health flags — non-diagnostic, never names a condition. Evaluated
/// from the user's own logged history, never a single reading in isolation
/// (mirrors the "repeated readings" rule in §7.1 for health measurements).
class CycleHealthFlags {
  const CycleHealthFlags({
    this.cycleLengthOutOfRange = false,
    this.periodTooLong = false,
    this.noPeriodFor90Days = false,
  });

  final bool cycleLengthOutOfRange; // consistently <21 or >35 days
  final bool periodTooLong; // >7 days
  final bool noPeriodFor90Days; // no period for 90+ days

  bool get hasAnyFlag => cycleLengthOutOfRange || periodTooLong || noPeriodFor90Days;
}

const cycleHealthFlagMessage = "Consider speaking to a health worker.";

/// A single logged period, decoupled from the drift-generated row type so
/// this stays a pure, easily-testable domain function like the rest of the
/// file. [end] is null for an ongoing/not-yet-closed period.
class PeriodRange {
  const PeriodRange({required this.start, this.end});
  final DateTime start;
  final DateTime? end;
}

enum CycleDayCategory { period, predictedPeriod, ovulation, fertile, none }

bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

bool _inRange(DateTime day, DateTime start, DateTime end) {
  final d = DateTime(day.year, day.month, day.day);
  final s = DateTime(start.year, start.month, start.day);
  final e = DateTime(end.year, end.month, end.day);
  return !d.isBefore(s) && !d.isAfter(e);
}

/// Calendar colouring for §8's "fertility days, safe days, period days"
/// view — every category here is derived straight from the user's own
/// logged periods and the same [predictNextCycle] used elsewhere, never a
/// separate guess. Logged history always wins over a prediction for the
/// same day (rule 6: predictions never override what was actually logged).
CycleDayCategory categorizeCycleDay(
  DateTime day, {
  required List<PeriodRange> loggedPeriods,
  required CyclePrediction prediction,
  int assumedPeriodLengthDays = 5,
}) {
  for (final period in loggedPeriods) {
    final end = period.end ?? period.start.add(Duration(days: assumedPeriodLengthDays - 1));
    if (_inRange(day, period.start, end)) return CycleDayCategory.period;
  }

  if (prediction.hasEnoughData && !prediction.isIrregular) {
    if (prediction.ovulationEstimate != null && _isSameDay(day, prediction.ovulationEstimate!)) {
      return CycleDayCategory.ovulation;
    }
    if (prediction.fertileWindowStart != null && prediction.fertileWindowEnd != null) {
      if (_inRange(day, prediction.fertileWindowStart!, prediction.fertileWindowEnd!)) {
        return CycleDayCategory.fertile;
      }
    }
  }

  if (prediction.hasEnoughData && prediction.nextPeriodEstimate != null) {
    final predictedEnd = prediction.nextPeriodEstimate!.add(Duration(days: assumedPeriodLengthDays - 1));
    if (_inRange(day, prediction.nextPeriodEstimate!, predictedEnd)) {
      return CycleDayCategory.predictedPeriod;
    }
  }

  return CycleDayCategory.none;
}

/// §4.2/§15.1/§17.5 — the four phases the circular cycle wheel segments and
/// labels. Ovulation is modelled as the single estimated day (consistent
/// with [predictNextCycle]'s `ovulationEstimate = nextPeriodStart - 14`),
/// not a multi-day span; the multi-day fertile window around it is a
/// separate concept (`fertileStartDay`..`fertileEndDay` below).
enum CyclePhase { menstrual, follicular, ovulation, luteal }

/// Where the user sits in their current cycle "today", for the circular
/// cycle wheel (§4) and the fertility screen's timeline (§9). All day
/// numbers are 1-indexed within the current cycle (cycle day 1 = the most
/// recent logged period's start date).
class CyclePhaseInfo {
  const CyclePhaseInfo({
    required this.hasPersonalData,
    required this.cycleDay,
    required this.totalCycleLengthDays,
    required this.phase,
    required this.periodLengthDays,
    required this.ovulationDay,
    required this.fertileStartDay,
    required this.fertileEndDay,
  });

  /// False when there is no real prediction to draw on (fewer than 2
  /// completed cycles, or cycles too irregular — §9.5/§4.5): the wheel still
  /// renders using [defaultCycleLengthDays]/[defaultPeriodLengthDays] (or the
  /// user's own §12.2 typical-length preferences if set), but callers must
  /// label it as a generic/simplified wheel, never a personal prediction.
  final bool hasPersonalData;
  final int cycleDay;
  final int totalCycleLengthDays;
  final CyclePhase phase;
  final int periodLengthDays;
  final int ovulationDay;
  final int fertileStartDay;
  final int fertileEndDay;

  /// [cycleDay] clamped to the wheel's own length, for drawing the current-
  /// position marker — an overdue period (cycleDay > totalCycleLengthDays)
  /// still needs a marker somewhere on a ring that only has this many slots.
  int get cycleDayForWheel => cycleDay > totalCycleLengthDays ? totalCycleLengthDays : cycleDay;
}

/// Returns null only when there is no logged period at all (§4.11's
/// first-use empty state) — once at least one period exists there is always
/// *something* to show, even if it's the generic wheel described above.
CyclePhaseInfo? computeCyclePhaseInfo({
  required DateTime today,
  required List<PeriodRange> loggedPeriods,
  required CyclePrediction prediction,
  int? typicalCycleLengthDays,
  int? typicalPeriodDurationDays,
  int defaultCycleLengthDays = 28,
  int defaultPeriodLengthDays = 5,
}) {
  if (loggedPeriods.isEmpty) return null;

  final sorted = [...loggedPeriods]..sort((a, b) => b.start.compareTo(a.start));
  final mostRecent = sorted.first;
  final startOfToday = DateTime(today.year, today.month, today.day);
  final periodStartDay = DateTime(mostRecent.start.year, mostRecent.start.month, mostRecent.start.day);
  final rawCycleDay = startOfToday.difference(periodStartDay).inDays + 1;
  final cycleDay = rawCycleDay < 1 ? 1 : rawCycleDay; // guards a future-dated log (§5.2 validation should prevent this)

  final hasPersonal = prediction.hasEnoughData && !prediction.isIrregular;
  final totalLength = hasPersonal ? prediction.averageLengthDays!.round() : (typicalCycleLengthDays ?? defaultCycleLengthDays);

  final periodLength = mostRecent.end != null
      ? mostRecent.end!.difference(periodStartDay).inDays + 1 // §17.2: inclusive of both start and end day
      : (typicalPeriodDurationDays ?? defaultPeriodLengthDays);

  final ovulationDay = (totalLength - 14).clamp(periodLength + 1, totalLength);
  final fertileStart = (ovulationDay - 5).clamp(1, totalLength);
  final fertileEnd = (ovulationDay + 1).clamp(1, totalLength);

  final CyclePhase phase;
  if (cycleDay <= periodLength) {
    phase = CyclePhase.menstrual;
  } else if (cycleDay == ovulationDay) {
    phase = CyclePhase.ovulation;
  } else if (cycleDay < ovulationDay) {
    phase = CyclePhase.follicular;
  } else {
    phase = CyclePhase.luteal;
  }

  return CyclePhaseInfo(
    hasPersonalData: hasPersonal,
    cycleDay: cycleDay,
    totalCycleLengthDays: totalLength,
    phase: phase,
    periodLengthDays: periodLength,
    ovulationDay: ovulationDay,
    fertileStartDay: fertileStart,
    fertileEndDay: fertileEnd,
  );
}

/// One historical data point for the Cycle Insights trend charts (§10.2).
class CycleLengthPoint {
  const CycleLengthPoint({required this.periodStart, required this.lengthDays});
  final DateTime periodStart;
  final int lengthDays;
}

class PeriodDurationPoint {
  const PeriodDurationPoint({required this.periodStart, required this.durationDays});
  final DateTime periodStart;
  final int durationDays;
}

/// §10.1/§17.3 real, documented cycle statistics — distinct from
/// [predictNextCycle]'s outlier-robust average, which exists only to
/// stabilise the *next-period estimate*. Insights shows the user's actual
/// recorded history, so every completed cycle and every closed period
/// counts once, with no outlier exclusion (just the basic "0 or negative
/// length is a bad record, drop it" validity check from §17.3).
class CycleStatistics {
  const CycleStatistics({
    required this.hasCycleLengthData,
    this.averageCycleLengthDays,
    this.shortestCycleLengthDays,
    this.longestCycleLengthDays,
    this.cycleLengthVariabilityDays,
    this.cycleLengthSeries = const [],
    required this.hasPeriodDurationData,
    this.averagePeriodDurationDays,
    this.shortestPeriodDurationDays,
    this.longestPeriodDurationDays,
    this.periodDurationSeries = const [],
  });

  final bool hasCycleLengthData;
  final double? averageCycleLengthDays;
  final int? shortestCycleLengthDays;
  final int? longestCycleLengthDays;
  final double? cycleLengthVariabilityDays; // standard deviation
  final List<CycleLengthPoint> cycleLengthSeries; // chronological, oldest first

  final bool hasPeriodDurationData;
  final double? averagePeriodDurationDays;
  final int? shortestPeriodDurationDays;
  final int? longestPeriodDurationDays;
  final List<PeriodDurationPoint> periodDurationSeries; // chronological, oldest first
}

/// §5.7/§17.3: detects whether a new period record would overlap or
/// duplicate an existing one, so the caller can show a review/confirmation
/// step instead of silently duplicating or merging records. An ongoing
/// existing period (no end yet) is treated as open-ended for this check.
/// Returns the first conflicting record, or null if there is no conflict.
PeriodRange? findOverlappingPeriod(
  DateTime newStart,
  DateTime? newEnd,
  List<PeriodRange> existing, {
  String? excludingId,
  List<String>? existingIds,
}) {
  final newEndOrOpen = newEnd ?? DateTime(9999);
  for (var i = 0; i < existing.length; i++) {
    if (excludingId != null && existingIds != null && existingIds[i] == excludingId) continue;
    final period = existing[i];
    final periodEndOrOpen = period.end ?? DateTime(9999);
    final overlaps = !newStart.isAfter(periodEndOrOpen) && !period.start.isAfter(newEndOrOpen);
    if (overlaps) return period;
  }
  return null;
}

/// §17.1: cycle length is always the gap between consecutive period *start*
/// dates (never end dates). §17.2: period duration is inclusive of both the
/// start and end day, from the user's own closed periods only — an ongoing
/// period has no duration yet.
CycleStatistics computeCycleStatistics(List<PeriodRange> loggedPeriods) {
  final sorted = [...loggedPeriods]..sort((a, b) => a.start.compareTo(b.start));

  final cycleLengths = <CycleLengthPoint>[];
  for (var i = 0; i < sorted.length - 1; i++) {
    final length = sorted[i + 1].start.difference(sorted[i].start).inDays;
    if (length > 0) cycleLengths.add(CycleLengthPoint(periodStart: sorted[i].start, lengthDays: length));
  }

  final periodDurations = <PeriodDurationPoint>[];
  for (final period in sorted) {
    if (period.end == null) continue;
    final duration = period.end!.difference(period.start).inDays + 1;
    if (duration > 0) periodDurations.add(PeriodDurationPoint(periodStart: period.start, durationDays: duration));
  }

  double? avgCycle;
  int? minCycle;
  int? maxCycle;
  double? variability;
  if (cycleLengths.isNotEmpty) {
    final values = cycleLengths.map((c) => c.lengthDays).toList();
    avgCycle = values.reduce((a, b) => a + b) / values.length;
    minCycle = values.reduce(min);
    maxCycle = values.reduce(max);
    if (values.length > 1) {
      final variance = values.map((v) => pow(v - avgCycle!, 2)).reduce((a, b) => a + b) / values.length;
      variability = sqrt(variance);
    }
  }

  double? avgDuration;
  int? minDuration;
  int? maxDuration;
  if (periodDurations.isNotEmpty) {
    final values = periodDurations.map((p) => p.durationDays).toList();
    avgDuration = values.reduce((a, b) => a + b) / values.length;
    minDuration = values.reduce(min);
    maxDuration = values.reduce(max);
  }

  return CycleStatistics(
    hasCycleLengthData: cycleLengths.isNotEmpty,
    averageCycleLengthDays: avgCycle,
    shortestCycleLengthDays: minCycle,
    longestCycleLengthDays: maxCycle,
    cycleLengthVariabilityDays: variability,
    cycleLengthSeries: cycleLengths,
    hasPeriodDurationData: periodDurations.isNotEmpty,
    averagePeriodDurationDays: avgDuration,
    shortestPeriodDurationDays: minDuration,
    longestPeriodDurationDays: maxDuration,
    periodDurationSeries: periodDurations,
  );
}
