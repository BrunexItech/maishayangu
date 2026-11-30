import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/notifications_providers.dart';
import 'data/notifications_repository.dart';

/// §12.4 / §4.1: per-category notification preferences (enable, quiet
/// hours, show-content) backed by the existing generic
/// notification_preferences table (backend/src/modules/privacy/router.ts) —
/// the same four categories this module's own smart-alert detectors use.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  static const _categories = ['finance', 'habits', 'planner', 'goals'];

  String _categoryLabel(AppLocalizations l10n, String category) {
    switch (category) {
      case 'finance':
        return l10n.notificationsCategoryFinance;
      case 'habits':
        return l10n.notificationsCategoryHabits;
      case 'planner':
        return l10n.notificationsCategoryPlanner;
      case 'goals':
      default:
        return l10n.notificationsCategoryGoals;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final prefsAsync = ref.watch(notificationPreferencesProvider);
    final repo = ref.read(notificationsRepositoryProvider);

    NotificationPreference? prefFor(String category) => prefsAsync.maybeWhen(
          data: (prefs) => prefs.cast<NotificationPreference?>().firstWhere((p) => p?.category == category, orElse: () => null),
          orElse: () => null,
        );

    Future<void> toggle(String category, bool enabled) async {
      await repo.setPreference(category: category, enabled: enabled);
      ref.invalidate(notificationPreferencesProvider);
    }

    Future<void> pickQuietHours(String category, NotificationPreference current) async {
      final startParts = current.quietHoursStart.split(':');
      final start = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: int.parse(startParts[0]), minute: int.parse(startParts[1])),
      );
      if (start == null || !context.mounted) return;
      final endParts = current.quietHoursEnd.split(':');
      final end = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: int.parse(endParts[0]), minute: int.parse(endParts[1])),
      );
      if (end == null) return;
      String fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      await repo.setPreference(category: category, enabled: current.enabled, quietHoursStart: fmt(start), quietHoursEnd: fmt(end));
      ref.invalidate(notificationPreferencesProvider);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationsSettings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(l10n.notificationsSettingsIntro, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            for (final category in _categories) ...[
              // Defaults (enabled, 21:00–07:00 quiet hours, content shown)
              // apply even before the user has ever saved a preference row
              // for this category — the backend's own PUT defaults match.
              _CategoryPreferenceCard(
                title: _categoryLabel(l10n, category),
                preference: prefFor(category) ?? NotificationPreference(category: category, enabled: true, quietHoursStart: '21:00', quietHoursEnd: '07:00', showContent: true),
                onToggle: (value) => toggle(category, value),
                onEditQuietHours: (pref) => pickQuietHours(category, pref),
                onToggleShowContent: (value) async {
                  await repo.setPreference(category: category, enabled: true, showContent: value);
                  ref.invalidate(notificationPreferencesProvider);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryPreferenceCard extends StatelessWidget {
  const _CategoryPreferenceCard({
    required this.title,
    required this.preference,
    required this.onToggle,
    required this.onEditQuietHours,
    required this.onToggleShowContent,
  });

  final String title;
  final NotificationPreference preference;
  final ValueChanged<bool> onToggle;
  final ValueChanged<NotificationPreference> onEditQuietHours;
  final ValueChanged<bool> onToggleShowContent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: Text(title),
              value: preference.enabled,
              onChanged: onToggle,
            ),
            if (preference.enabled) ...[
              ListTile(
                dense: true,
                leading: const Icon(Icons.bedtime_outlined),
                title: Text(l10n.notificationsQuietHours(preference.quietHoursStart, preference.quietHoursEnd)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onEditQuietHours(preference),
              ),
              SwitchListTile(
                dense: true,
                title: Text(l10n.notificationsShowContent),
                subtitle: Text(l10n.notificationsShowContentDescription, style: Theme.of(context).textTheme.labelSmall),
                value: preference.showContent,
                onChanged: onToggleShowContent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
