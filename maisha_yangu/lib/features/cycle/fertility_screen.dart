import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/cycle_providers.dart';
import 'widgets/cycle_disclaimer_card.dart';
import 'widgets/cycle_legend.dart';
import 'widgets/fertility_timeline.dart';

/// §9 Fertility & Ovulation Estimates — educational, never certain. Shown
/// only when there is enough data to estimate from (§9.5); the mandatory
/// visual (§9.3) is [FertilityTimeline], driven by the same
/// `computeCyclePhaseInfo` the cycle wheel uses, never a static image.
class FertilityScreen extends ConsumerWidget {
  const FertilityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final phaseInfoAsync = ref.watch(cyclePhaseInfoProvider);
    final predictionAsync = ref.watch(cyclePredictionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fertilityWindowTitle)),
      body: phaseInfoAsync.when(
        data: (phaseInfo) => predictionAsync.when(
          data: (prediction) {
            final canEstimate = phaseInfo != null && prediction.hasEnoughData && prediction.fertileWindowEnabled;
            if (!canEstimate) {
              return EmptyState(
                icon: Icons.favorite_border,
                message: l10n.fertilityNeedMoreData,
                action: OutlinedButton(onPressed: () => context.push('/cycle/education'), child: Text(l10n.cycleLearnAboutYourCycle)),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.fertilityEstimatedWindow, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: AppSpacing.xs),
                        Text(l10n.cycleFertileWindow(
                          '${prediction.fertileWindowStart!.day}/${prediction.fertileWindowStart!.month}',
                          '${prediction.fertileWindowEnd!.day}/${prediction.fertileWindowEnd!.month}',
                        )),
                        const SizedBox(height: AppSpacing.sm),
                        Text(l10n.fertilityEstimatedOvulation('${prediction.ovulationEstimate!.day}/${prediction.ovulationEstimate!.month}')),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.fertilityCurrentCycle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: AppSpacing.md),
                        FertilityTimeline(phaseInfo: phaseInfo),
                        const SizedBox(height: AppSpacing.md),
                        const CycleLegend(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                CycleDisclaimerCard(message: l10n.fertilityDisclaimerBody, icon: Icons.info_outline),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, s) => Text(l10n.commonCouldNotLoad),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(cyclePhaseInfoProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}
