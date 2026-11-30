import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../privacy/data/privacy_providers.dart';

/// §7/§12.1: per-module AI context toggles, on top of the master `ai_access`
/// switch already in ProfileScreen. Each category here is a free-text
/// consent category `ai_access_<category>` in backend/src/modules/privacy's
/// generic consent_records table — matching permission_broker.ts's
/// `categoryKey`, so no schema or endpoint beyond the existing
/// /privacy/consent/* routes is needed for this screen.
class AiSettingsScreen extends ConsumerWidget {
  const AiSettingsScreen({super.key});

  static const _categories = <String, String>{
    'finance': 'aiSettingsCategoryFinance',
    'health': 'aiSettingsCategoryHealth',
    'fitness': 'aiSettingsCategoryFitness',
    'habits': 'aiSettingsCategoryHabits',
    'goals': 'aiSettingsCategoryGoals',
    'planner': 'aiSettingsCategoryPlanner',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final consentAsync = ref.watch(consentListProvider);
    final repo = ref.read(privacyRepositoryProvider);

    bool isGranted(String category) => consentAsync.maybeWhen(
          data: (records) => records.any((r) => r.category == category && r.granted),
          orElse: () => false,
        );

    final masterGranted = isGranted('ai_access');

    Future<void> setConsent(String category, bool value) async {
      if (value) {
        await repo.grantConsent(category);
      } else {
        await repo.revokeConsent(category);
      }
      ref.invalidate(consentListProvider);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.aiSettingsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(l10n.aiSettingsIntro, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              title: Text(l10n.aiSettingsMasterToggle),
              subtitle: Text(l10n.aiSettingsMasterToggleDescription),
              value: masterGranted,
              onChanged: (value) => setConsent('ai_access', value),
            ),
            const Divider(height: AppSpacing.lg),
            for (final entry in _categories.entries)
              SwitchListTile(
                title: Text(_categoryLabel(l10n, entry.value)),
                value: isGranted('ai_access_${entry.key}'),
                // §12.1: a module category is meaningless without the master
                // switch on, so it's disabled (not just unchecked) until then.
                onChanged: masterGranted ? (value) => setConsent('ai_access_${entry.key}', value) : null,
              ),
          ],
        ),
      ),
    );
  }

  String _categoryLabel(AppLocalizations l10n, String key) {
    switch (key) {
      case 'aiSettingsCategoryFinance':
        return l10n.aiSettingsCategoryFinance;
      case 'aiSettingsCategoryHealth':
        return l10n.aiSettingsCategoryHealth;
      case 'aiSettingsCategoryFitness':
        return l10n.aiSettingsCategoryFitness;
      case 'aiSettingsCategoryHabits':
        return l10n.aiSettingsCategoryHabits;
      case 'aiSettingsCategoryGoals':
        return l10n.aiSettingsCategoryGoals;
      case 'aiSettingsCategoryPlanner':
      default:
        return l10n.aiSettingsCategoryPlanner;
    }
  }
}
