import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/state/app_preferences.dart';
import '../../app/localization/app_localizations.dart';

/// §4.1: language choice is the first onboarding screen, before anything else
/// is collected — including before the welcome/value-proposition screen.
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Choose your language · Chagua lugha yako',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xl),
              _LanguageOption(
                label: 'English',
                selected: locale.languageCode == 'en',
                onTap: () => ref.read(localeProvider.notifier).state = const Locale('en'),
              ),
              const SizedBox(height: AppSpacing.sm),
              _LanguageOption(
                label: 'Kiswahili',
                selected: locale.languageCode == 'sw',
                onTap: () => ref.read(localeProvider.notifier).state = const Locale('sw'),
              ),
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton(
                onPressed: () => context.go('/onboarding/welcome'),
                child: Text(AppLocalizations.of(context).onboardingContinue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // A solid fill + white text for "selected", not a light tonal tint —
    // two shades of green both read as "green" at a glance, which made the
    // selected option hard to tell apart from the unselected one.
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppTouchTarget.minimum),
        backgroundColor: selected ? colorScheme.primary : null,
        foregroundColor: selected ? colorScheme.onPrimary : colorScheme.primary,
        iconColor: selected ? colorScheme.onPrimary : colorScheme.primary,
        side: BorderSide(color: selected ? colorScheme.primary : colorScheme.outline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (selected) const Icon(Icons.check_circle, size: 18),
          if (selected) const SizedBox(width: AppSpacing.sm),
          Text(label),
        ],
      ),
    );
  }
}
