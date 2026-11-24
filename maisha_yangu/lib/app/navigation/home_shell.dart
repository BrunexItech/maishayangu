import 'package:flutter/material.dart';
import '../localization/app_localizations.dart';
import '../shared_widgets/quick_log_sheet.dart';
import '../../features/dashboard/home_screen.dart';
import '../../features/insights/insights_screen.dart';
import '../../features/maisha_ai/assistant_screen.dart';
import '../../features/profile/profile_screen.dart';

/// Bottom navigation per spec §3: Home · Insights · Log (opens a quick-entry
/// sheet, not a tab body) · Maisha AI · Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  // Log is index 2 in the nav bar but is never a selectable tab body — it
  // always opens the quick-log sheet over whatever tab is currently showing.
  static const _tabScreens = [HomeScreen(), InsightsScreen(), AssistantScreen(), ProfileScreen()];

  void _onNavTap(int navIndex) {
    if (navIndex == 2) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const QuickLogSheet(),
      );
      return;
    }
    setState(() => _tabIndex = navIndex < 2 ? navIndex : navIndex - 1);
  }

  int get _selectedNavIndex => _tabIndex < 2 ? _tabIndex : _tabIndex + 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: _tabScreens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedNavIndex,
        onDestinationSelected: _onNavTap,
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
