import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/state/app_preferences.dart';
import '../../core/auth/auth_providers.dart';
import '../privacy/data/privacy_providers.dart';

/// §13.3 settings. Only real, wired controls appear here — language and
/// discreet mode actually change app behaviour; nothing else is listed until
/// its module exists (§16.1 rule 2).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _showExportSummary(BuildContext context, WidgetRef ref) async {
    showDialog<void>(
      context: context,
      builder: (context) => const AlertDialog(
        title: Text('Preparing your data'),
        content: SizedBox(height: 60, child: Center(child: CircularProgressIndicator())),
      ),
    );
    final summary = await ref.read(privacyRepositoryProvider).exportSummary();
    if (!context.mounted) return;
    Navigator.of(context).pop(); // close the loading dialog
    final nonEmpty = summary.entries.where((e) => e.value > 0);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your data'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: nonEmpty.isEmpty
                ? [const Text('Nothing recorded yet.')]
                : nonEmpty.map((e) => Text('${e.key}: ${e.value} record(s)')).toList(),
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
      ),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
          'This permanently deletes your account and everything in it — finances, health readings, '
          'habits, goals and all logged data. This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.statusNegative),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(privacyRepositoryProvider).deleteAccount();
    await ref.read(authRepositoryProvider).signOut();
    if (context.mounted) context.go('/onboarding/language');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final discreet = ref.watch(discreetModeProvider);
    final consentAsync = ref.watch(consentListProvider);
    final aiConsentGranted = consentAsync.maybeWhen(
      data: (records) => records.any((r) => r.category == 'ai_access' && r.granted),
      orElse: () => false,
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.navProfile, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            title: const Text('Language'),
            subtitle: Text(locale.languageCode == 'sw' ? 'Kiswahili' : 'English'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              final next = locale.languageCode == 'sw' ? const Locale('en') : const Locale('sw');
              ref.read(localeProvider.notifier).state = next;
            },
          ),
          SwitchListTile(
            title: Text(l10n.discreetModeLabel),
            subtitle: Text(l10n.discreetModeDescription),
            value: discreet,
            onChanged: (value) => ref.read(discreetModeProvider.notifier).state = value,
          ),
          const Divider(height: AppSpacing.lg),
          Text('Privacy', style: Theme.of(context).textTheme.titleMedium),
          SwitchListTile(
            title: const Text('Let Maisha AI read my data'),
            subtitle: const Text('Off by default. Revoking this stops future access immediately (§12.1).'),
            value: aiConsentGranted,
            onChanged: (value) async {
              final repo = ref.read(privacyRepositoryProvider);
              if (value) {
                await repo.grantConsent('ai_access');
              } else {
                await repo.revokeConsent('ai_access');
              }
              ref.invalidate(consentListProvider);
            },
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('Download my data'),
            onTap: () => _showExportSummary(context, ref),
          ),
          const Divider(height: AppSpacing.lg),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) context.go('/onboarding/language');
            },
          ),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
            title: Text('Delete my account', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            onTap: () => _confirmDeleteAccount(context, ref),
          ),
        ],
      ),
    );
  }
}
