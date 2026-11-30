import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/state/app_preferences.dart';
import '../goals/data/goals_providers.dart';
import '../planner/data/planner_providers.dart';
import 'data/ai_providers.dart';
import 'data/ai_repository.dart';

class _Exchange {
  _Exchange({required this.question, required this.answer});
  final String question;
  final AiAnswer answer;
  // 'confirmed' | 'rejected' | null (still pending). Mutated in place so
  // the tile can show the outcome without re-sending the question.
  String? proposalStatus;
}

/// §12.1/§21 Maisha AI. Grounded in the permission broker + narrow typed
/// tools (backend/src/modules/ai/) — when a real provider is configured on
/// the server, answers come from Claude's own tool-calling; otherwise the
/// honest rule-based fallback answers a known set of intents. Either way,
/// this UI only ever shows what the backend actually computed from the
/// user's own data, never invented text.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _controller = TextEditingController();
  final List<_Exchange> _exchanges = [];
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final question = _controller.text.trim();
    if (question.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    _controller.clear();
    try {
      final answer = await ref.read(aiRepositoryProvider).ask(question);
      setState(() => _exchanges.add(_Exchange(question: question, answer: answer)));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.aiTitle),
        actions: [
          // §10 crisis protocol #1: "an always-visible 'I need help now'
          // button in this module and in Maisha AI" — not conditional on a
          // crisis-language match in this chat.
          IconButton(
            icon: const Icon(Icons.sos_outlined, color: AppColors.statusNegative),
            tooltip: l10n.crisisHelpButton,
            onPressed: () => context.push('/crisis'),
          ),
          IconButton(
            icon: const Icon(Icons.tune_outlined),
            tooltip: l10n.aiSettingsTitle,
            onPressed: () => context.push('/maisha-ai/settings'),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_exchanges.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(l10n.aiIntro, style: Theme.of(context).textTheme.bodyMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: _QuickActionsRow(onPick: (q) {
                _controller.text = q;
                _send();
              }),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _exchanges.length,
              itemBuilder: (context, index) => _ExchangeTile(
                exchange: _exchanges[index],
                onProposalResolved: () => setState(() {}),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(hintText: l10n.aiInputHint),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.filled(
                    onPressed: _isSending ? null : _send,
                    icon: _isSending
                        ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExchangeTile extends ConsumerWidget {
  const _ExchangeTile({required this.exchange, required this.onProposalResolved});
  final _Exchange exchange;
  final VoidCallback onProposalResolved;

  Future<void> _confirm(WidgetRef ref) async {
    final proposal = exchange.answer.proposal!;
    await ref.read(aiRepositoryProvider).confirmProposal(proposal.id);
    if (proposal.proposalType == 'create_goal') {
      invalidateAllGoalsData(ref);
    } else {
      invalidateAllPlannerData(ref);
    }
    exchange.proposalStatus = 'confirmed';
    onProposalResolved();
  }

  Future<void> _reject(WidgetRef ref) async {
    await ref.read(aiRepositoryProvider).rejectProposal(exchange.answer.proposal!.id);
    exchange.proposalStatus = 'rejected';
    onProposalResolved();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final answer = exchange.answer;
    final isCrisis = answer.type == 'crisis_response';
    final isProposal = answer.type == 'action_proposal';

    return Card(
      color: isCrisis ? AppColors.statusNegative.withValues(alpha: 0.08) : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(exchange.question, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            Text(answer.message),
            if (isCrisis) ...[
              const SizedBox(height: AppSpacing.sm),
              ...answer.resources.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('${r.service}: ${r.contact}', style: Theme.of(context).textTheme.bodySmall),
                  )),
            ],
            if (answer.type == 'consent_required') ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                // Profile is a HomeShell tab (index 3 of the 4 tab bodies),
                // not a standalone route — switch the shared tab index
                // rather than pushing a new route on top.
                onPressed: () => ref.read(homeShellTabIndexProvider.notifier).state = 3,
                child: Text(l10n.aiGoToSettings),
              ),
            ],
            if (isProposal) ...[
              const SizedBox(height: AppSpacing.sm),
              if (exchange.proposalStatus == null)
                Row(
                  children: [
                    FilledButton(onPressed: () => _confirm(ref), child: Text(l10n.aiProposalConfirm)),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton(onPressed: () => _reject(ref), child: Text(l10n.aiProposalReject)),
                  ],
                )
              else
                Text(
                  exchange.proposalStatus == 'confirmed' ? l10n.aiProposalConfirmed : l10n.aiProposalRejected,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
            ],
            if (answer.dataUsed.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.aiDataUsedLabel(answer.dataUsed.join(', ')),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.outline),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Surfaces a handful of the known-supported intents (§12.1's own list of
/// what Maisha AI can answer) as one tap, rather than making the user guess
/// phrasing — this does not add any capability, only shortcuts to ones that
/// already exist in router.ts/anthropic_client.ts.
class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({required this.onPick});
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = <String>[
      l10n.aiQuickActionSpending,
      l10n.aiQuickActionHabits,
      l10n.aiQuickActionGoals,
      l10n.aiQuickActionPlanner,
      l10n.aiQuickActionOverall,
    ];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) => ActionChip(
          label: Text(actions[index]),
          onPressed: () => onPick(actions[index]),
        ),
      ),
    );
  }
}
