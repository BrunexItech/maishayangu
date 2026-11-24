import 'package:flutter/material.dart';
import '../../app/shared_widgets/empty_state.dart';

/// §12.3. Cross-module insights need 3+ weeks of data in both modules and at
/// least 6 paired data points before anything is shown (spec rule) — so an
/// empty state is the correct default here, not a placeholder chart.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: EmptyState(
        icon: Icons.query_stats_outlined,
        message: 'Not enough data yet.\nInsights appear once you have a few weeks of logged data.',
      ),
    );
  }
}
