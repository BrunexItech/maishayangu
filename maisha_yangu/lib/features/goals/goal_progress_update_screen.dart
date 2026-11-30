import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';

/// §14 — the dedicated progress-update interface. The user explicitly
/// chooses whether they are entering a new total or an incremental change
/// (spec: never let the server guess which one was meant).
class GoalProgressUpdateScreen extends ConsumerStatefulWidget {
  const GoalProgressUpdateScreen({super.key, required this.goal});
  final Goal goal;

  @override
  ConsumerState<GoalProgressUpdateScreen> createState() => _GoalProgressUpdateScreenState();
}

class _GoalProgressUpdateScreenState extends ConsumerState<GoalProgressUpdateScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String _mode = 'increment';
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isNumeric => widget.goal.progressMethod == 'numeric';

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitNumeric() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null) {
      setState(() => _errorMessage = AppLocalizations.of(context).goalsEnterValidNumber);
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref.read(goalsRepositoryProvider).recordProgress(
            widget.goal.id,
            mode: _mode,
            amount: amount,
            note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
          );
      ref.invalidate(goalProvider(widget.goal.id));
      ref.invalidate(goalProgressProvider(widget.goal.id));
      ref.invalidate(goalProgressUpdatesProvider(widget.goal.id));
      invalidateAllGoalsData(ref);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _submitUserReported(double fraction) async {
    setState(() => _isSaving = true);
    try {
      await ref.read(goalsRepositoryProvider).setUserReportedProgress(widget.goal.id, fraction);
      ref.invalidate(goalProgressProvider(widget.goal.id));
      invalidateAllGoalsData(ref);
      if (!mounted) return;
      context.pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = widget.goal.currentValue ?? widget.goal.startingValue ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsUpdateProgress)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: _isNumeric ? _buildNumericForm(l10n, current) : _buildUserReportedForm(l10n),
      ),
    );
  }

  Widget _buildNumericForm(AppLocalizations l10n, double current) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.goalsCurrentValueIs('$current ${widget.goal.unit ?? ''}')),
        const SizedBox(height: AppSpacing.md),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'increment', label: Text(l10n.goalsModeIncrement)),
            ButtonSegment(value: 'setValue', label: Text(l10n.goalsModeSetValue)),
          ],
          selected: {_mode},
          onSelectionChanged: (s) => setState(() => _mode = s.first),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _amountController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: _mode == 'increment' ? l10n.goalsAmountToAdd : l10n.goalsNewTotalValue),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(controller: _noteController, decoration: InputDecoration(labelText: l10n.goalsNoteOptional)),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _isSaving ? null : _submitNumeric,
          child: _isSaving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.commonSave),
        ),
      ],
    );
  }

  Widget _buildUserReportedForm(AppLocalizations l10n) {
    double fraction = 0.5;
    return StatefulBuilder(
      builder: (context, setLocalState) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.goalsHowFarAlong),
          const SizedBox(height: AppSpacing.md),
          Slider(
            value: fraction,
            activeColor: AppColors.primary,
            label: '${(fraction * 100).round()}%',
            onChanged: (v) => setLocalState(() => fraction = v),
          ),
          Text('${(fraction * 100).round()}%', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _isSaving ? null : () => _submitUserReported(fraction),
            child: _isSaving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}
