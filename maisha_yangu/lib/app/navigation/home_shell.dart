import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../localization/app_localizations.dart';
import '../shared_widgets/quick_log_sheet.dart';
import '../state/app_preferences.dart';
import '../../features/dashboard/home_screen.dart';
import '../../features/insights/insights_screen.dart';
import '../../features/maisha_ai/assistant_screen.dart';
import '../../features/profile/profile_screen.dart';

/// Bottom navigation: Home · Insights · Maisha AI · More. "More" opens a
/// sheet (quick-add actions + Profile) rather than taking its own tab slot —
/// Profile stays reachable (index 3 of the IndexedStack below), it's just
/// not a directly-tappable nav destination any more.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  static const _tabScreens = [HomeScreen(), InsightsScreen(), AssistantScreen(), ProfileScreen()];

  void _onNavTap(WidgetRef ref, BuildContext context, int navIndex) {
    if (navIndex == 3) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const QuickLogSheet(showProfileLink: true),
      );
      return;
    }
    ref.read(homeShellTabIndexProvider.notifier).state = navIndex;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tabIndex = ref.watch(homeShellTabIndexProvider);
    // "More" (index 3) never becomes the selected nav item — it only opens a
    // sheet — except right after the sheet's own Profile tile sets tabIndex
    // to 3 to actually show ProfileScreen; the nav bar reflects that too.
    final selectedNavIndex = tabIndex;

    return Scaffold(
      body: IndexedStack(index: tabIndex, children: _tabScreens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedNavIndex,
        onDestinationSelected: (index) => _onNavTap(ref, context, index),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: l10n.navHome),
          NavigationDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: l10n.navInsights),
          NavigationDestination(
            icon: _AiNavIcon(color: colorScheme.primary),
            selectedIcon: _AiNavIcon(color: colorScheme.primary, filled: true),
            label: l10n.navAssistant,
          ),
          NavigationDestination(icon: const Icon(Icons.apps_outlined), selectedIcon: const Icon(Icons.apps), label: l10n.navMore),
        ],
      ),
    );
  }
}

/// A small filled-circle treatment for the AI tab so it reads as the
/// distinctive "ask AI" entry point the design calls for, without the
/// fragility of a true floating center button docked into a Material
/// NavigationBar.
class _AiNavIcon extends StatelessWidget {
  const _AiNavIcon({required this.color, this.filled = false});
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: filled ? color : Colors.transparent, shape: BoxShape.circle),
      child: Icon(Icons.auto_awesome, size: 20, color: filled ? Colors.white : color),
    );
  }
}
