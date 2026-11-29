import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';
import '../../../app/localization/app_localizations.dart';
import '../domain/cycle_prediction.dart';

/// §9.3/§15.4 — the mandatory visual representation for the Fertility &
/// Ovulation Estimates screen: a horizontal day-by-day strip of the current
/// cycle showing period days, the fertile window, ovulation and today, all
/// derived from [phaseInfo]. Text-only would not satisfy §9.3.
class FertilityTimeline extends StatelessWidget {
  const FertilityTimeline({super.key, required this.phaseInfo});

  final CyclePhaseInfo phaseInfo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = phaseInfo.totalCycleLengthDays;

    Color colorForDay(int day) {
      if (day <= phaseInfo.periodLengthDays) return AppColors.periodIndicator;
      if (day == phaseInfo.ovulationDay) return AppColors.ovulationHighlight;
      if (day >= phaseInfo.fertileStartDay && day <= phaseInfo.fertileEndDay) return AppColors.fertileWindow;
      return AppColors.border;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: Row(
            children: [
              for (var day = 1; day <= total; day++)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: colorForDay(day),
                      borderRadius: BorderRadius.circular(4),
                      border: day == phaseInfo.cycleDayForWheel ? Border.all(color: AppColors.textLight, width: 2) : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.fertilityTimelineDay1, style: Theme.of(context).textTheme.labelSmall),
            Text(l10n.fertilityTimelineToday, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold)),
            Text(l10n.fertilityTimelineDayN('$total'), style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ],
    );
  }
}
