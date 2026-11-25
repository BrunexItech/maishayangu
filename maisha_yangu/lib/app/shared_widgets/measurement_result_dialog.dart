import 'package:flutter/material.dart';
import '../../features/health/data/health_repository.dart';
import '../design_system/tokens.dart';

/// §7.1: "Never delay urgent care: emergency messages appear before any
/// logging or AI step." The reading is already saved by the time this shows
/// (the original value is never hidden), but nothing else in the app
/// proceeds until the user has seen and dismissed this — it is intentionally
/// not dismissible by tapping outside when the reading is an emergency one.
Future<void> showMeasurementResult(
  BuildContext context, {
  required MeasurementClassification classification,
  bool trendFlag = false,
}) async {
  if (!classification.emergency && classification.message == null && !trendFlag) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved.')));
    return;
  }

  await showDialog<void>(
    context: context,
    barrierDismissible: !classification.emergency,
    builder: (context) => AlertDialog(
      icon: Icon(
        classification.emergency ? Icons.warning_amber_rounded : Icons.info_outline,
        color: classification.emergency ? AppColors.statusNegative : AppColors.statusWarning,
      ),
      title: Text(classification.emergency ? 'Please read this' : 'Reading saved'),
      content: Text(
        classification.message ?? 'A few of your recent readings have been outside the typical range. Consider speaking to a health worker.',
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('I understand')),
      ],
    ),
  );
}
