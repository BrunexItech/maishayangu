import 'package:flutter/material.dart';
import '../design_system/tokens.dart';
import 'empty_state.dart';

/// §3 quick-log hub. Each module's quick-add action is added here only once
/// that module's logging screen actually exists — per §16.1 rule 2, this
/// never lists a tappable action for a module that isn't built yet.
class QuickLogSheet extends StatelessWidget {
  const QuickLogSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: SizedBox(
          height: 240,
          child: EmptyState(
            icon: Icons.bolt_outlined,
            message: 'Quick logging will appear here as each module comes online.',
          ),
        ),
      ),
    );
  }
}
