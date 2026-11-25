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
}
