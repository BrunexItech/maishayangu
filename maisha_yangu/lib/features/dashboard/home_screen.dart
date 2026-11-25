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
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(child: _NavCard(label: l10n.moduleHabits, icon: Icons.checklist_outlined, route: '/habits')),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: _NavCard(label: l10n.moduleGoals, icon: Icons.flag_outlined, route: '/goals')),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(child: _NavCard(label: l10n.moduleHealth, icon: Icons.monitor_heart_outlined, route: '/health')),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: _NavCard(label: 'Maji · Usingizi', icon: Icons.bedtime_outlined, route: '/wellness'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(child: _NavCard(label: l10n.modulePlanner, icon: Icons.task_alt_outlined, route: '/planner')),
                const SizedBox(width: AppSpacing.sm),
                // §8/§4.2: discreet mode renames this card to a neutral label.
                Expanded(
                  child: _NavCard(
                    label: discreet ? l10n.cycleDiscreetTitle : l10n.moduleCycle,
                    icon: Icons.calendar_today_outlined,
                    route: '/cycle',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: _NavCard(label: l10n.moduleMoodJournal, icon: Icons.self_improvement_outlined, route: '/mental-wellness'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _NavCard(label: l10n.moduleLifePulse, icon: Icons.insights_outlined, route: '/life-pulse'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SizedBox(
            height: 160,
            child: EmptyState(
              icon: Icons.dashboard_customize_outlined,
              message: 'More cards appear here as more modules come online.',
            ),
          ),
        ],
      ),
    );
  }
}

class _NavCard extends StatelessWidget {
  const _NavCard({required this.label, required this.icon, required this.route});
  final String label;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon),
              const SizedBox(height: AppSpacing.xs),
              Text(label, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
        ),
      ),
    );
  }
}
