import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// §8.5/§15.6 — the interactive, icon-supported, multi-select symptom chip
/// used by the Symptoms & Body Signals screen (and anywhere else a quick
/// symptom pick is needed), replacing a plain unformatted list.
class SymptomChip extends StatelessWidget {
  const SymptomChip({super.key, required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colorScheme.primary : AppColors.softLavender,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: selected ? Colors.white : colorScheme.primary),
              const SizedBox(width: AppSpacing.xs),
              Text(label, style: TextStyle(color: selected ? Colors.white : AppColors.textLight, fontWeight: selected ? FontWeight.bold : null)),
            ],
          ),
        ),
      ),
    );
  }
}
