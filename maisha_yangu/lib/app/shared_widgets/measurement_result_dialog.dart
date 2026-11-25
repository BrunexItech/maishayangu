import 'package:flutter/material.dart';
import '../../features/health/data/health_repository.dart';
import '../design_system/tokens.dart';
import '../localization/app_localizations.dart';

/// §7.1: "Never delay urgent care: emergency messages appear before any
/// logging or AI step." The reading is already saved by the time this shows
/// (the original value is never hidden), but nothing else in the app
/// proceeds until the user has seen and dismissed this — it is intentionally
/// not dismissible by tapping outside when the reading is an emergency one.
///
/// Note: [classification.message] itself comes pre-rendered in English from
/// the backend (modules/health/thresholds.ts) — only this dialog's chrome
/// (title/button) is localized so far. Translating the clinical safety
/// copy needs the same clinician sign-off gate as the English version
/// (docs/product/open_decisions.md #10), not just a translation pass, so
/// it is tracked there rather than guessed at here.
Future<void> showMeasurementResult(
  BuildContext context, {
  required MeasurementClassification classification,
  bool trendFlag = false,
}) async {
  final l10n = AppLocalizations.of(context);

  if (!classification.emergency && classification.message == null && !trendFlag) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonSaved)));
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
      title: Text(classification.emergency ? l10n.healthPleaseReadThis : l10n.healthReadingSaved),
      content: Text(classification.message ?? l10n.healthDefaultTrendMessage),
      actions: [
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.healthIUnderstand)),
      ],
    ),
  );
}
