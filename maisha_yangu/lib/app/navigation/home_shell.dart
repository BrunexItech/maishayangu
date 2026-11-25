import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../localization/app_localizations.dart';
import '../shared_widgets/quick_log_sheet.dart';
import '../state/app_preferences.dart';
import '../../features/dashboard/home_screen.dart';
import '../../features/insights/insights_screen.dart';
import '../../features/maisha_ai/assistant_screen.dart';
import '../../features/profile/profile_screen.dart';

/// Bottom navigation per spec §3: Home · Insights · Log (opens a quick-entry
/// sheet, not a tab body) · Maisha AI · Profile.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  // Log is index 2 in the nav bar but is never a selectable tab body — it
  // always opens the quick-log sheet over whatever tab is currently showing.
  static const _tabScreens = [HomeScreen(), InsightsScreen(), AssistantScreen(), ProfileScreen()];

  void _onNavTap(WidgetRef ref, BuildContext context, int navIndex) {
    if (navIndex == 2) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const QuickLogSheet(),
      );
      return;
    }
    ref.read(homeShellTabIndexProvider.notifier).state = navIndex < 2 ? navIndex : navIndex - 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tabIndex = ref.watch(homeShellTabIndexProvider);
    final selectedNavIndex = tabIndex < 2 ? tabIndex : tabIndex + 1;

    return Scaffold(
      body: IndexedStack(index: tabIndex, children: _tabScreens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedNavIndex,
        onDestinationSelected: (index) => _onNavTap(ref, context, index),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: l10n.navHome),
          NavigationDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: l10n.navInsights),
          NavigationDestination(icon: const Icon(Icons.add_circle_outline), selectedIcon: const Icon(Icons.add_circle), label: l10n.navLog),
          NavigationDestination(icon: const Icon(Icons.chat_bubble_outline), selectedIcon: const Icon(Icons.chat_bubble), label: l10n.navAssistant),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: l10n.navProfile),
        ],
      ),
    );
  }
}
