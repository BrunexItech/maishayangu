import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';
import '../../../app/localization/app_localizations.dart';

/// §6.3/§15.2 shared legend — the same markers mean the same thing on the
/// calendar, the wheel and the fertility screen (§15.2: "reuse this
/// component where appropriate across Cycle Overview, Cycle Calendar,
/// Fertility & Ovulation Estimates").
class CycleLegend extends StatelessWidget {
  const CycleLegend({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = [
      (AppColors.periodIndicator, l10n.cycleLegendPeriod),
      (AppColors.predictedPeriod, l10n.cycleLegendPredicted),
      (AppColors.fertileWindow, l10n.cycleLegendFertile),
      (AppColors.ovulationHighlight, l10n.cycleLegendOvulation),
    ];
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        for (final item in items) _LegendDot(color: item.$1, label: item.$2),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: AppColors.border))),
        const SizedBox(width: AppSpacing.xs),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
