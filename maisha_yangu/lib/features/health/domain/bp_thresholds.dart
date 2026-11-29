/// Dart mirror of backend/src/modules/health/thresholds.ts's
/// classifyBloodPressure/detectHighTrend — kept numerically identical so
/// client-side re-classification (chart banding, history coloring, trend
/// nudges on locally cached readings) never disagrees with what the server
/// returned at record time. Same DRAFT/non-diagnostic status as the backend
/// file: do not change a number here without updating that file too.
library;

enum BpBand { typical, raised, high }

class BpClassification {
  const BpClassification({required this.band, required this.emergency, this.message});
  final BpBand band;
  final bool emergency;
  final String? message;
}

const kEmergencyNumber = '999 or 112';
const kRedCrossNumber = 'Kenya Red Cross toll-free 1199';

BpClassification classifyBloodPressure(int systolic, int diastolic) {
  if (systolic >= 180 || diastolic >= 120) {
    return const BpClassification(
      band: BpBand.high,
      emergency: true,
      message:
          'This reading is very high. Please seek medical care today. If you also have chest pain, a severe headache, '
          'vision change or weakness, go to emergency care now — call $kEmergencyNumber or contact $kRedCrossNumber.',
    );
  }
  if (systolic >= 140 || diastolic >= 90) {
    return const BpClassification(band: BpBand.high, emergency: false, message: 'This reading is in a high range.');
  }
  if (systolic >= 120 || diastolic >= 80) {
    return const BpClassification(band: BpBand.raised, emergency: false, message: 'This reading is in a raised range.');
  }
  return const BpClassification(band: BpBand.typical, emergency: false, message: null);
}

class BpTrendPoint {
  BpTrendPoint({required this.band, required this.occurredOnDate});
  final BpBand band;
  final DateTime occurredOnDate;
}

/// §7.1: 3+ "high" readings across 2+ distinct days — never fires on a
/// single reading, which is handled separately (and immediately) via
/// [BpClassification.emergency].
bool detectHighBpTrend(List<BpTrendPoint> points) {
  final highPoints = points.where((p) => p.band == BpBand.high).toList();
  final distinctDays = highPoints.map((p) => '${p.occurredOnDate.year}-${p.occurredOnDate.month}-${p.occurredOnDate.day}').toSet();
  return highPoints.length >= 3 && distinctDays.length >= 2;
}

const kBpTrendMessage = 'A few of your recent readings have been outside the typical range. Consider speaking to a health worker.';
