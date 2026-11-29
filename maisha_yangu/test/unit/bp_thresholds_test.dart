import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/health/domain/bp_thresholds.dart';

void main() {
  group('classifyBloodPressure (mirrors backend thresholds.ts)', () {
    test('typical range', () {
      final result = classifyBloodPressure(110, 70);
      expect(result.band, BpBand.typical);
      expect(result.emergency, isFalse);
      expect(result.message, isNull);
    });

    test('raised range', () {
      final result = classifyBloodPressure(125, 80);
      expect(result.band, BpBand.raised);
      expect(result.emergency, isFalse);
    });

    test('high range, not an emergency', () {
      final result = classifyBloodPressure(150, 95);
      expect(result.band, BpBand.high);
      expect(result.emergency, isFalse);
    });

    test('single extreme reading triggers immediate emergency, never waits for a trend', () {
      final result = classifyBloodPressure(185, 100);
      expect(result.band, BpBand.high);
      expect(result.emergency, isTrue);
      expect(result.message, contains('999'));
    });

    test('diastolic alone can trigger the emergency branch', () {
      final result = classifyBloodPressure(150, 125);
      expect(result.emergency, isTrue);
    });
  });

  group('detectHighBpTrend', () {
    test('never fires on fewer than 3 high readings', () {
      final points = [
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 1)),
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 2)),
      ];
      expect(detectHighBpTrend(points), isFalse);
    });

    test('never fires when all high readings are on the same day', () {
      final points = [
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 1)),
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 1)),
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 1)),
      ];
      expect(detectHighBpTrend(points), isFalse);
    });

    test('fires with 3+ high readings across 2+ distinct days', () {
      final points = [
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 1)),
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 2)),
        BpTrendPoint(band: BpBand.high, occurredOnDate: DateTime(2026, 1, 2)),
      ];
      expect(detectHighBpTrend(points), isTrue);
    });
  });
}
