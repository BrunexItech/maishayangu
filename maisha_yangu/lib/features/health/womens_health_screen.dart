import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';

/// §1 navigation hierarchy: "Maisha Yangu → Health → Women's Health →
/// Menstrual & Cycle Tracking". This hub is the one new piece of navigation
/// the spec asks for — a plain list under Health, not a new global module —
/// so Cycle Overview is reachable the way the spec requires without the
/// existing home-dashboard "Cycle" shortcut (which points at the same
/// screen) being touched.
class WomensHealthScreen extends StatelessWidget {
  const WomensHealthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.womensHealthTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              leading: CircleAvatar(backgroundColor: AppColors.menstrualAccent, child: Icon(Icons.water_drop, color: AppColors.periodIndicator)),
              title: Text(l10n.moduleCycle, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(l10n.womensHealthCycleSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/health/womens-health/cycle'),
            ),
          ),
        ],
      ),
    );
  }
}
