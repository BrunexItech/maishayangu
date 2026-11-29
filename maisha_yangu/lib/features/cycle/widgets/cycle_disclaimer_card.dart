import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// §9.4/§17.5 — the standing "not contraception, not a diagnosis" notice.
/// One widget so the exact wording and styling can't drift between the
/// Fertility screen, Cycle Overview's fertility preview and Insights.
class CycleDisclaimerCard extends StatelessWidget {
  const CycleDisclaimerCard({super.key, required this.message, this.icon = Icons.info_outline});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.lavenderTint,
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary))),
        ],
      ),
    );
  }
}
