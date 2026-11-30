import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/quick_log_sheet.dart';
import '../../app/state/app_preferences.dart';
import '../life_pulse/data/life_pulse_providers.dart';
import '../life_pulse/data/life_pulse_repository.dart';
import '../notifications/data/notifications_providers.dart';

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
    final colorScheme = Theme.of(context).colorScheme;
    final discreet = ref.watch(discreetModeProvider);
    final lifePulseAsync = ref.watch(lifePulseProvider);
    final greeting = switch (_greetingKey()) {
      'morning' => l10n.greetingMorning,
      'afternoon' => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _HeroHeader(greeting: greeting, discreet: discreet),
        Transform.translate(
          offset: const Offset(0, -28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: lifePulseAsync.when(
              data: (indicators) => _LifePulseCard(indicators: indicators),
              loading: () => const Card(child: Padding(padding: EdgeInsets.all(AppSpacing.lg), child: LinearProgressIndicator())),
              error: (error, stackTrace) => const SizedBox.shrink(),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.homeGlanceTitle, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.5,
            children: [
              _ModuleCard(label: l10n.moduleFinance, icon: Icons.account_balance_wallet_outlined, color: AppColors.financeAccent, route: '/finance'),
              _ModuleCard(label: l10n.moduleHealth, icon: Icons.favorite, color: AppColors.healthAccent, route: '/health'),
              _ModuleCard(
                label: discreet ? l10n.cycleDiscreetTitle : l10n.moduleCycle,
                icon: Icons.female,
                color: AppColors.menstrualAccent,
                route: '/cycle',
              ),
              _ModuleCard(label: l10n.moduleFitness, icon: Icons.fitness_center, color: AppColors.fitnessAccent, route: '/fitness'),
              _ModuleCard(label: l10n.moduleMoodJournal, icon: Icons.self_improvement, color: AppColors.mentalWellnessAccent, route: '/mental-wellness'),
              _ModuleCard(label: l10n.moduleGoals, icon: Icons.track_changes, color: AppColors.goalsAccent, route: '/goals'),
              _ModuleCard(label: l10n.moduleHabits, icon: Icons.checklist_outlined, color: AppColors.habitsAccent, route: '/habits'),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.homeQuickActionsTitle, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _QuickAction(icon: Icons.water_drop_outlined, label: l10n.homeLogWater, color: colorScheme.primary, onTap: () => context.push('/wellness')),
                      _QuickAction(icon: Icons.bedtime_outlined, label: l10n.homeTrackSleep, color: colorScheme.primary, onTap: () => context.push('/wellness')),
                      _QuickAction(icon: Icons.medication_outlined, label: l10n.homeTakeMedication, color: colorScheme.secondary, onTap: () => context.push('/medication')),
                      _QuickAction(icon: Icons.event_note_outlined, label: l10n.homePlanDay, color: colorScheme.secondary, onTap: () => context.push('/planner')),
                      _QuickAction(
                        icon: Icons.more_horiz,
                        label: l10n.navMore,
                        color: AppColors.textSecondary,
                        onTap: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          builder: (_) => const QuickLogSheet(showProfileLink: true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.greeting, required this.discreet});
  final String greeting;
  final bool discreet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 320,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/hero_wellness.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            // A returning signed-in user lands here directly (no welcome
            // screen in between to precache from) — this covers the one
            // frame or two a full-resolution JPEG takes to decode, instead
            // of a visible blank-then-pop-in.
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded || frame != null) return child;
              return ColoredBox(
                color: colorScheme.primaryContainer,
                child: Center(child: CircularProgressIndicator(color: colorScheme.primary)),
              );
            },
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black.withValues(alpha: 0.15), Colors.black.withValues(alpha: 0.55)],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: Image.asset('assets/images/logo_mark.png', height: 26, width: 26, fit: BoxFit.contain),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            l10n.appName,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          if (discreet) const Icon(Icons.visibility_off_outlined, color: Colors.white),
                          Consumer(
                            builder: (context, ref, _) {
                              final unreadAsync = ref.watch(unreadNotificationCountProvider);
                              final unread = unreadAsync.maybeWhen(data: (count) => count, orElse: () => 0);
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.notifications_outlined, color: Colors.white),
                                    onPressed: () => context.push('/notifications'),
                                  ),
                                  if (unread > 0)
                                    Positioned(
                                      right: 6,
                                      top: 6,
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: const BoxDecoration(color: AppColors.statusNegative, shape: BoxShape.circle),
                                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                        child: Text(
                                          unread > 9 ? '9+' : '$unread',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          CircleAvatar(backgroundColor: colorScheme.primaryContainer, child: Icon(Icons.person, color: colorScheme.primary)),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(greeting, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white70)),
                  Text(
                    l10n.appName,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  Text(l10n.homeHeroTagline, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70)),
                  const SizedBox(height: AppSpacing.xl * 1.5),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// §12.2 spec rule: "the default MUST NOT be one opaque life score." This
/// card therefore never blends indicators into a fabricated single number —
/// it surfaces one real, clearly-labelled indicator (the first with enough
/// data) and links to the full, separate-signals breakdown for the rest.
class _LifePulseCard extends StatelessWidget {
  const _LifePulseCard({required this.indicators});
  final LifePulseIndicators indicators;

  (String, int)? get _headline {
    if (indicators.habitCompletionTrend.hasEnoughData && indicators.habitCompletionTrend.percent != null) {
      return ('Habit completion', indicators.habitCompletionTrend.percent!);
    }
    if (indicators.movementConsistency.hasEnoughData) return ('Movement logging', indicators.movementConsistency.percent);
    if (indicators.financeTrackingConsistency.hasEnoughData) {
      return ('Money tracking', indicators.financeTrackingConsistency.percent);
    }
    if (indicators.healthLoggingConsistency.hasEnoughData) {
      return ('Health logging', indicators.healthLoggingConsistency.percent);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final headline = _headline;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: headline == null
            ? Row(
                children: [
                  Expanded(child: Text(l10n.lifePulseNotEnoughData)),
                  TextButton(onPressed: () => context.push('/life-pulse'), child: Text(l10n.homeViewAll)),
                ],
              )
            : Row(
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: headline.$2 / 100,
                          strokeWidth: 7,
                          backgroundColor: colorScheme.secondaryContainer,
                          valueColor: AlwaysStoppedAnimation(colorScheme.secondary),
                        ),
                        Text('${headline.$2}%', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(headline.$1, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colorScheme.primary, fontWeight: FontWeight.bold)),
                        Text(l10n.homeLifePulseHint, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  TextButton(onPressed: () => context.push('/life-pulse'), child: Text(l10n.homeViewAll)),
                ],
              ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.route,
  });
  final String label;
  final IconData icon;
  final Color color;
  final Color iconColor = AppColors.deepPurple;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              ),
              Icon(Icons.chevron_right, color: iconColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 22, backgroundColor: color.withValues(alpha: 0.15), child: Icon(icon, color: color)),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(width: 56, child: Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall)),
        ],
      ),
    );
  }
}
