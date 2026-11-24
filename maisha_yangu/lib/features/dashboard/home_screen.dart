import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../app/state/app_preferences.dart';

/// §4.2 home dashboard. Shows a greeting plus whatever the enabled modules
/// have to report. With no module data yet, it shows the required
/// "not enough data yet" empty state rather than an invented summary.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greetingKey() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final discreet = ref.watch(discreetModeProvider);
    final greeting = switch (_greetingKey()) {
      'morning' => l10n.greetingMorning,
      'afternoon' => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(greeting, style: Theme.of(context).textTheme.titleMedium),
                    Text(l10n.appName, style: Theme.of(context).textTheme.headlineSmall),
                  ],
                ),
                if (discreet) const Icon(Icons.visibility_off_outlined),
              ],
            ),
          ),
          const Expanded(
            child: EmptyState(
              icon: Icons.dashboard_customize_outlined,
              message: 'Not enough data yet.\nTurn on a module from your profile to start tracking.',
            ),
          ),
        ],
      ),
    );
  }
}
