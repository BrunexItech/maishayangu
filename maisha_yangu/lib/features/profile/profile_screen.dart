import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/state/app_preferences.dart';
import '../../core/auth/auth_providers.dart';

/// §13.3 settings. Only real, wired controls appear here — language and
/// discreet mode actually change app behaviour; nothing else is listed until
/// its module exists (§16.1 rule 2).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);
    final discreet = ref.watch(discreetModeProvider);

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
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (context.mounted) context.go('/onboarding/language');
            },
          ),
        ],
      ),
    );
  }
}
