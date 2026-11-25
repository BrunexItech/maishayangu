import 'package:flutter/material.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';

/// §10: "Breathing and grounding exercises (e.g. 4-7-8 breathing, 5-4-3-2-1
/// grounding); short guided routines (content can be added later)." This
/// is exactly that static starting content — static text, no timer logic
/// to get wrong, nothing that claims to treat anything.
class BreathingScreen extends StatelessWidget {
  const BreathingScreen({super.key, required this.exercise});

  /// '478' or 'grounding'.
  final String exercise;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isBreathing = exercise == '478';
    final title = isBreathing ? l10n.hisiaBreathing478Title : l10n.hisiaGrounding54321Title;
    final description = isBreathing ? l10n.hisiaBreathing478Desc : l10n.hisiaGrounding54321Desc;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isBreathing ? Icons.air_outlined : Icons.spa_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(description, style: Theme.of(context).textTheme.bodyLarge),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.control),
              ),
              child: Text(
                l10n.hisiaExerciseDisclaimer,
                style: Theme.of(context).textTheme.labelSmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
