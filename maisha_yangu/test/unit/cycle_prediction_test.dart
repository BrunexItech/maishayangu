import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/cycle/domain/cycle_prediction.dart';

CompletedCycle _cycle(DateTime start, int length) => CompletedCycle(periodStart: start, lengthDays: length);

void main() {
  group('rule 1: no predictions until 2+ completed cycles (§8)', () {
    test('returns hasEnoughData=false with 0 or 1 cycles', () {
      expect(predictNextCycle([]).hasEnoughData, isFalse);
      expect(predictNextCycle([_cycle(DateTime(2026, 1, 1), 28)]).hasEnoughData, isFalse);
    });

    test('returns hasEnoughData=true with exactly 2 cycles', () {
      final result = predictNextCycle([
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 1, 29), 28),
      ]);
      expect(result.hasEnoughData, isTrue);
    });
  });

  group('rule 2: average of last up to 6 cycles, excluding >2SD outliers (§8)', () {
    test('averages a consistent history correctly', () {
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 1, 29), 28),
        _cycle(DateTime(2026, 2, 26), 28),
      ];
      final result = predictNextCycle(cycles);
      expect(result.averageLengthDays, 28.0);
      expect(result.excludedOutlierCount, 0);
    });

    test('only uses the most recent 6 cycles when more exist', () {
      // 7 cycles of length 30, then one very old outlier-length cycle that
      // should never even be considered since only the 6 most recent count.
      final cycles = [
        _cycle(DateTime(2025, 1, 1), 100), // 8th most recent -> excluded by recency, not by outlier logic
        _cycle(DateTime(2025, 6, 1), 30),
        _cycle(DateTime(2025, 7, 1), 30),
        _cycle(DateTime(2025, 8, 1), 30),
        _cycle(DateTime(2025, 9, 1), 30),
        _cycle(DateTime(2025, 10, 1), 30),
        _cycle(DateTime(2025, 11, 1), 30),
      ];
      final result = predictNextCycle(cycles);
      expect(result.averageLengthDays, 30.0);
    });

    test('excludes a genuine outlier (>2 SD from the mean) from the average, without deleting it', () {
      // Five cycles of 28 days, one wild outlier of 90 days.
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 1, 29), 28),
        _cycle(DateTime(2026, 2, 26), 28),
        _cycle(DateTime(2026, 3, 26), 28),
        _cycle(DateTime(2026, 4, 23), 90),
        _cycle(DateTime(2026, 7, 22), 28),
      ];
      final result = predictNextCycle(cycles);
      // The 90-day entry is far enough from the mean to be excluded.
      expect(result.excludedOutlierCount, greaterThan(0));
      expect(result.averageLengthDays, closeTo(28, 0.01));
    });
  });

  group('rule 3: next period estimate and window (§8)', () {
    test('estimates next period as last start + average length', () {
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 1, 29), 28),
      ];
      final result = predictNextCycle(cycles);
      expect(result.nextPeriodEstimate, DateTime(2026, 2, 26));
    });

    test('window is at least 2 days even for a perfectly consistent history', () {
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 1, 29), 28),
        _cycle(DateTime(2026, 2, 26), 28),
      ];
      final result = predictNextCycle(cycles);
      expect(result.windowDays, 2); // SD is 0, so max(2, 0) = 2
    });

    test('window widens to roughly 1 SD when cycles vary', () {
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 25),
        _cycle(DateTime(2026, 1, 26), 31),
        _cycle(DateTime(2026, 2, 26), 25),
        _cycle(DateTime(2026, 3, 23), 31),
      ];
      final result = predictNextCycle(cycles);
      expect(result.windowDays, greaterThan(2));
    });
  });

  group('rule 4: ovulation and fertile window are always labelled estimates (§8)', () {
    test('computes ovulation 14 days before the next period estimate', () {
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 1, 29), 28),
      ];
      final result = predictNextCycle(cycles);
      expect(result.ovulationEstimate, result.nextPeriodEstimate!.subtract(const Duration(days: 14)));
      expect(result.fertileWindowStart, result.ovulationEstimate!.subtract(const Duration(days: 5)));
      expect(result.fertileWindowEnd, result.ovulationEstimate!.add(const Duration(days: 1)));
    });
  });

  group('rule 5: SD > 7 days marks the cycle irregular and disables fertility estimates by default (§8)', () {
    test('a highly variable history is marked irregular with fertility estimates off', () {
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 21),
        _cycle(DateTime(2026, 1, 22), 45),
        _cycle(DateTime(2026, 3, 8), 20),
        _cycle(DateTime(2026, 3, 28), 50),
      ];
      final result = predictNextCycle(cycles);
      expect(result.isIrregular, isTrue);
      expect(result.fertileWindowEnabled, isFalse);
      expect(result.ovulationEstimate, isNull);
    });

    test('a consistent history is not marked irregular and fertility estimates stay on', () {
      final cycles = [
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 1, 29), 29),
      ];
      final result = predictNextCycle(cycles);
      expect(result.isIrregular, isFalse);
      expect(result.fertileWindowEnabled, isTrue);
    });
  });

  group('property: predictions never mutate or reorder the input history (rule 6)', () {
    test('input list order and contents are unchanged after prediction', () {
      final cycles = [
        _cycle(DateTime(2026, 3, 1), 30),
        _cycle(DateTime(2026, 1, 1), 28),
        _cycle(DateTime(2026, 2, 1), 27),
      ];
      final snapshot = cycles.map((c) => (c.periodStart, c.lengthDays)).toList();
      predictNextCycle(cycles);
      final after = cycles.map((c) => (c.periodStart, c.lengthDays)).toList();
      expect(after, snapshot);
    });
  });

  group('health flags (§8): non-diagnostic, never a single reading in isolation', () {
    test('hasAnyFlag is true if any individual flag is set', () {
      expect(const CycleHealthFlags(cycleLengthOutOfRange: true).hasAnyFlag, isTrue);
      expect(const CycleHealthFlags(periodTooLong: true).hasAnyFlag, isTrue);
      expect(const CycleHealthFlags().hasAnyFlag, isFalse);
    });

    test('the flag message never names a condition', () {
      expect(cycleHealthFlagMessage.toLowerCase(), isNot(contains('pcos')));
      expect(cycleHealthFlagMessage.toLowerCase(), isNot(contains('endometriosis')));
      expect(cycleHealthFlagMessage, contains('health worker'));
    });
  });

  group('categorizeCycleDay: calendar colouring (§8 fertility/safe/period days)', () {
    test('a day inside a logged period (with no end yet) is "period"', () {
      final loggedPeriods = [PeriodRange(start: DateTime(2026, 6, 1))];
      const prediction = CyclePrediction(hasEnoughData: false);
      expect(
        categorizeCycleDay(DateTime(2026, 6, 3), loggedPeriods: loggedPeriods, prediction: prediction),
        CycleDayCategory.period,
      );
      expect(
        categorizeCycleDay(DateTime(2026, 6, 10), loggedPeriods: loggedPeriods, prediction: prediction),
        CycleDayCategory.none,
      );
    });

    test('a day inside a logged period WITH an end date respects that end, not the assumed length', () {
      final loggedPeriods = [PeriodRange(start: DateTime(2026, 6, 1), end: DateTime(2026, 6, 2))];
      const prediction = CyclePrediction(hasEnoughData: false);
      expect(
        categorizeCycleDay(DateTime(2026, 6, 2), loggedPeriods: loggedPeriods, prediction: prediction),
        CycleDayCategory.period,
      );
      expect(
        categorizeCycleDay(DateTime(2026, 6, 3), loggedPeriods: loggedPeriods, prediction: prediction),
        CycleDayCategory.none,
      );
    });

    test('ovulation day and fertile window come from the prediction when regular', () {
      final prediction = predictNextCycle([
        _cycle(DateTime(2026, 4, 1), 28),
        _cycle(DateTime(2026, 5, 1), 28),
      ]);
      final ovulation = prediction.ovulationEstimate!;
      expect(categorizeCycleDay(ovulation, loggedPeriods: const [], prediction: prediction), CycleDayCategory.ovulation);
      expect(
        categorizeCycleDay(prediction.fertileWindowStart!, loggedPeriods: const [], prediction: prediction),
        CycleDayCategory.fertile,
      );
    });

    test('irregular cycles never mark a fertile/ovulation day (fertility estimates off)', () {
      final prediction = predictNextCycle([
        _cycle(DateTime(2026, 1, 1), 21),
        _cycle(DateTime(2026, 1, 22), 45),
      ]);
      expect(prediction.isIrregular, isTrue);
      final day = prediction.nextPeriodEstimate!.subtract(const Duration(days: 14));
      expect(
        categorizeCycleDay(day, loggedPeriods: const [], prediction: prediction),
        isNot(CycleDayCategory.ovulation),
      );
    });

    test('a future day in the predicted next-period range is "predictedPeriod" when not logged', () {
      final prediction = predictNextCycle([
        _cycle(DateTime(2026, 4, 1), 28),
        _cycle(DateTime(2026, 4, 29), 28),
      ]);
      final predictedDay = prediction.nextPeriodEstimate!;
      expect(
        categorizeCycleDay(predictedDay, loggedPeriods: const [], prediction: prediction),
        CycleDayCategory.predictedPeriod,
      );
    });

    test('a logged period always wins over an overlapping prediction (rule 6)', () {
      final prediction = predictNextCycle([
        _cycle(DateTime(2026, 4, 1), 28),
        _cycle(DateTime(2026, 4, 29), 28),
      ]);
      final predictedDay = prediction.nextPeriodEstimate!;
      final loggedPeriods = [PeriodRange(start: predictedDay)];
      expect(
        categorizeCycleDay(predictedDay, loggedPeriods: loggedPeriods, prediction: prediction),
        CycleDayCategory.period,
      );
    });
  });

  group('computeCyclePhaseInfo (§4.3/§17.5): the cycle wheel\'s data source', () {
    test('returns null when no period has ever been logged (§4.11)', () {
      expect(
        computeCyclePhaseInfo(today: DateTime(2026, 1, 1), loggedPeriods: [], prediction: const CyclePrediction(hasEnoughData: false)),
        isNull,
      );
    });

    test('with no prediction, falls back to the default 28-day/5-day generic wheel', () {
      final info = computeCyclePhaseInfo(
        today: DateTime(2026, 1, 6),
        loggedPeriods: [PeriodRange(start: DateTime(2026, 1, 1))],
        prediction: const CyclePrediction(hasEnoughData: false),
      );
      expect(info, isNotNull);
      expect(info!.hasPersonalData, isFalse);
      expect(info.cycleDay, 6);
      expect(info.totalCycleLengthDays, 28);
      expect(info.periodLengthDays, 5);
      expect(info.phase, CyclePhase.follicular); // day 6 is past the 5-day default period
    });

    test('classifies the menstrual phase on logged period days', () {
      final info = computeCyclePhaseInfo(
        today: DateTime(2026, 1, 2),
        loggedPeriods: [PeriodRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 5))],
        prediction: const CyclePrediction(hasEnoughData: false),
      );
      expect(info!.periodLengthDays, 5); // §17.2 inclusive: Jan 1-5 = 5 days
      expect(info.phase, CyclePhase.menstrual);
    });

    test('uses the real prediction\'s average length and marks it personal when regular', () {
      final prediction = predictNextCycle([
        CompletedCycle(periodStart: DateTime(2026, 1, 1), lengthDays: 30),
        CompletedCycle(periodStart: DateTime(2026, 1, 31), lengthDays: 30),
      ]);
      final info = computeCyclePhaseInfo(
        today: DateTime(2026, 2, 15),
        loggedPeriods: [PeriodRange(start: DateTime(2026, 1, 31))],
        prediction: prediction,
      );
      expect(info!.hasPersonalData, isTrue);
      expect(info.totalCycleLengthDays, 30);
      expect(info.ovulationDay, 16); // 30 - 14
    });

    test('an overdue period still gets a wheel marker, clamped to the last slot', () {
      final info = computeCyclePhaseInfo(
        today: DateTime(2026, 2, 1), // 32 days after a 28-day cycle start
        loggedPeriods: [PeriodRange(start: DateTime(2026, 1, 1))],
        prediction: const CyclePrediction(hasEnoughData: false),
      );
      expect(info!.cycleDay, 32);
      expect(info.cycleDayForWheel, 28);
      expect(info.phase, CyclePhase.luteal);
    });
  });

  group('computeCycleStatistics (§10.1/§17): real, non-outlier-excluded history stats', () {
    test('no data at all reports both series as empty', () {
      final stats = computeCycleStatistics([]);
      expect(stats.hasCycleLengthData, isFalse);
      expect(stats.hasPeriodDurationData, isFalse);
    });

    test('computes average/min/max cycle length from consecutive period starts (§17.1)', () {
      final stats = computeCycleStatistics([
        PeriodRange(start: DateTime(2026, 1, 1)),
        PeriodRange(start: DateTime(2026, 1, 29)), // 28 days
        PeriodRange(start: DateTime(2026, 2, 28)), // 30 days
      ]);
      expect(stats.hasCycleLengthData, isTrue);
      expect(stats.averageCycleLengthDays, 29.0);
      expect(stats.shortestCycleLengthDays, 28);
      expect(stats.longestCycleLengthDays, 30);
      expect(stats.cycleLengthSeries, hasLength(2));
    });

    test('period duration is inclusive of start and end day (§17.2), only for closed periods', () {
      final stats = computeCycleStatistics([
        PeriodRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 5)), // 5 days inclusive
        PeriodRange(start: DateTime(2026, 2, 1)), // still ongoing -> excluded
      ]);
      expect(stats.hasPeriodDurationData, isTrue);
      expect(stats.averagePeriodDurationDays, 5.0);
      expect(stats.periodDurationSeries, hasLength(1));
    });

    test('does not exclude outliers the way the prediction average does (§10.1 vs §8)', () {
      final stats = computeCycleStatistics([
        PeriodRange(start: DateTime(2026, 1, 1)),
        PeriodRange(start: DateTime(2026, 1, 29)), // 28 days
        PeriodRange(start: DateTime(2026, 2, 26)), // 28 days
        PeriodRange(start: DateTime(2026, 5, 26)), // 89 days — a genuine outlier, still counted here
      ]);
      expect(stats.cycleLengthSeries, hasLength(3));
      expect(stats.longestCycleLengthDays, 89);
    });
  });

  group('findOverlappingPeriod (§5.7/§17.3): overlap/duplicate detection', () {
    test('no overlap with an empty or non-overlapping history', () {
      expect(findOverlappingPeriod(DateTime(2026, 2, 1), DateTime(2026, 2, 5), []), isNull);
      expect(
        findOverlappingPeriod(DateTime(2026, 2, 1), DateTime(2026, 2, 5), [PeriodRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 5))]),
        isNull,
      );
    });

    test('detects an overlap with a closed existing period', () {
      final overlap = findOverlappingPeriod(
        DateTime(2026, 1, 3),
        DateTime(2026, 1, 8),
        [PeriodRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 5))],
      );
      expect(overlap, isNotNull);
    });

    test('detects an overlap with an open (ongoing) existing period', () {
      final overlap = findOverlappingPeriod(
        DateTime(2026, 1, 10),
        null,
        [PeriodRange(start: DateTime(2026, 1, 1))], // no end -> open-ended
      );
      expect(overlap, isNotNull);
    });
  });
}
