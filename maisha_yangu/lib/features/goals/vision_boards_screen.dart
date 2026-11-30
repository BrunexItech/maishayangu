import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';

/// §16 — Personal Vision Board list. Local-only and private by default.
class VisionBoardsScreen extends ConsumerWidget {
  const VisionBoardsScreen({super.key});

  Future<void> _createBoard(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalsNewVisionBoard),
        content: TextField(controller: controller, decoration: InputDecoration(labelText: l10n.goalsVisionBoardName)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonCreate)),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final id = await ref.read(goalsLocalRepositoryProvider).createBoard(name);
      ref.invalidate(visionBoardsProvider);
      if (context.mounted) context.push('/goals/vision-board/$id', extra: name);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final boardsAsync = ref.watch(visionBoardsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsVisionBoardTitle)),
      floatingActionButton: FloatingActionButton(onPressed: () => _createBoard(context, ref), child: const Icon(Icons.add)),
      body: boardsAsync.when(
        data: (boards) {
          if (boards.isEmpty) {
            return EmptyState(
              icon: Icons.auto_stories_outlined,
              message: l10n.goalsNoVisionBoardYet,
              action: FilledButton(onPressed: () => _createBoard(context, ref), child: Text(l10n.goalsCreateVisionBoard)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: boards.length,
            itemBuilder: (context, index) {
              final board = boards[index];
              return Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ListTile(
                  leading: const Icon(Icons.auto_stories_outlined, color: AppColors.primary),
                  title: Text(board.name as String),
                  onTap: () => context.push('/goals/vision-board/${board.id}', extra: board.name),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.goalsCouldNotLoad)),
      ),
    );
  }
}
