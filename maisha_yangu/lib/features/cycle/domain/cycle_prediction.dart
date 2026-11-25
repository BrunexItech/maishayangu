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
