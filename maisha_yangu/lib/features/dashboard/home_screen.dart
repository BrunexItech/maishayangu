import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../app/state/app_preferences.dart';
import '../finance/data/finance_providers.dart';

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
    final l10n = AppLocalizations.of(context);
    final discreet = ref.watch(discreetModeProvider);
    final transactionsAsync = ref.watch(transactionsProvider);
    final greeting = switch (_greetingKey()) {
      'morning' => l10n.greetingMorning,
      'afternoon' => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };

    return SafeArea(
      child: ListView(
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
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Card(
              child: InkWell(
                onTap: () => context.push('/finance'),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: transactionsAsync.when(
                    data: (transactions) {
                      final now = DateTime.now();
                      final spentThisMonthMinor = transactions
                          .where((t) =>
                              (t.direction == 'expense' || t.direction == 'fee') &&
                              t.occurredAt.year == now.year &&
                              t.occurredAt.month == now.month)
                          .fold<int>(0, (sum, t) => sum + t.amountMinor);

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.moduleFinance, style: Theme.of(context).textTheme.titleSmall),
                              Text(
                                discreet ? '••••' : 'Spent this month: ${formatMinorAsKsh(spentThisMonthMinor)}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      );
                    },
                    loading: () => const SizedBox(height: 40, child: LinearProgressIndicator()),
                    error: (error, stackTrace) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l10n.moduleFinance, style: Theme.of(context).textTheme.titleSmall),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SizedBox(
            height: 200,
            child: EmptyState(
              icon: Icons.dashboard_customize_outlined,
              message: 'More cards appear here as you log habits, goals and health readings.',
            ),
          ),
        ],
      ),
    );
  }
}
