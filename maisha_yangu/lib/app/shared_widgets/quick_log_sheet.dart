import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../design_system/tokens.dart';
import '../localization/app_localizations.dart';
import '../state/app_preferences.dart';

/// §3 quick-log hub, also doubling as the "More" bottom-nav destination's
/// sheet (profile/settings doesn't need a dedicated tab slot). Each module's
/// quick-add action is added here only once that module's logging screen
/// actually exists — per §16.1 rule 2, this never lists a tappable action
/// for a module that isn't built yet. [showProfileLink] is true only when
/// opened from the "More" tab — the original "Log" entry point doesn't need
/// it, since Profile already had its own dedicated tab there.
class QuickLogSheet extends ConsumerWidget {
  const QuickLogSheet({super.key, this.showProfileLink = false});

  final bool showProfileLink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.arrow_upward, color: AppColors.statusNegative),
              title: Text(l10n.financeAddExpenseTitle),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/finance/transactions/add?direction=expense');
              },
            ),
            ListTile(
              leading: const Icon(Icons.arrow_downward, color: AppColors.statusPositive),
              title: Text(l10n.financeAddIncomeTitle),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/finance/transactions/add?direction=income');
              },
            ),
            ListTile(
              leading: const Icon(Icons.sms_outlined),
              title: Text(l10n.financePasteMpesa),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/finance/mpesa-paste');
              },
            ),
            if (showProfileLink) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(l10n.navProfile),
                onTap: () {
                  Navigator.of(context).pop();
                  ref.read(homeShellTabIndexProvider.notifier).state = 3;
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
