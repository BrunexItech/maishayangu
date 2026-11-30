import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_local_repository.dart';
import 'data/goals_providers.dart';

/// §16 — a single vision board: image/goal/text cards the user arranges via
/// functional move-up/move-down controls (no fake drag-and-drop).
class VisionBoardDetailScreen extends ConsumerStatefulWidget {
  const VisionBoardDetailScreen({super.key, required this.boardId, required this.boardName});
  final String boardId;
  final String boardName;

  @override
  ConsumerState<VisionBoardDetailScreen> createState() => _VisionBoardDetailScreenState();
}

class _VisionBoardDetailScreenState extends ConsumerState<VisionBoardDetailScreen> {
  List<VisionBoardElementData> _elements = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final elements = await ref.read(goalsLocalRepositoryProvider).listElements(widget.boardId);
    if (mounted) {
      setState(() {
        _elements = elements;
        _loading = false;
      });
    }
  }

  Future<void> _addImage() async {
    final result = await FilePicker.pickFile(type: FileType.image);
    if (result == null) return;
    await ref.read(goalsLocalRepositoryProvider).addElement(
          widget.boardId,
          type: 'image',
          content: {'path': result},
          position: _elements.length,
        );
    await _refresh();
  }

  Future<void> _addText() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalsAddStatement),
        content: TextField(controller: controller, maxLines: 3, decoration: InputDecoration(labelText: l10n.goalsStatementText)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonAdd)),
        ],
      ),
    );
    if (text != null && text.isNotEmpty) {
      await ref.read(goalsLocalRepositoryProvider).addElement(widget.boardId, type: 'text', content: {'text': text}, position: _elements.length);
      await _refresh();
    }
  }

  Future<void> _move(int index, int delta) async {
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= _elements.length) return;
    final a = _elements[index];
    final b = _elements[newIndex];
    final repo = ref.read(goalsLocalRepositoryProvider);
    await repo.updateElement(a.id, position: newIndex);
    await repo.updateElement(b.id, position: index);
    await _refresh();
  }

  Future<void> _delete(String elementId) async {
    await ref.read(goalsLocalRepositoryProvider).deleteElement(elementId);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.boardName),
        actions: [
          IconButton(icon: const Icon(Icons.image_outlined), onPressed: _addImage, tooltip: l10n.goalsAddImage),
          IconButton(icon: const Icon(Icons.format_quote_outlined), onPressed: _addText, tooltip: l10n.goalsAddStatement),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _elements.isEmpty
              ? EmptyState(icon: Icons.auto_stories_outlined, message: l10n.goalsVisionBoardEmpty)
              : GridView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: AppSpacing.sm, crossAxisSpacing: AppSpacing.sm, childAspectRatio: 0.95),
                  itemCount: _elements.length,
                  itemBuilder: (context, index) {
                    final element = _elements[index];
                    return _VisionCard(
                      element: element,
                      onMoveLeft: index > 0 ? () => _move(index, -1) : null,
                      onMoveRight: index < _elements.length - 1 ? () => _move(index, 1) : null,
                      onDelete: () => _delete(element.id),
                    );
                  },
                ),
    );
  }
}

class _VisionCard extends StatelessWidget {
  const _VisionCard({required this.element, required this.onMoveLeft, required this.onMoveRight, required this.onDelete});
  final VisionBoardElementData element;
  final VoidCallback? onMoveLeft;
  final VoidCallback? onMoveRight;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: switch (element.type) {
              'image' => Image.file(File(element.content['path'] as String), fit: BoxFit.cover, width: double.infinity),
              'text' => Container(
                  width: double.infinity,
                  color: AppColors.lavenderTint,
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Center(child: Text(element.content['text'] as String? ?? '', textAlign: TextAlign.center)),
                ),
              _ => const SizedBox.shrink(),
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(iconSize: 18, icon: const Icon(Icons.arrow_back), onPressed: onMoveLeft),
              IconButton(iconSize: 18, icon: const Icon(Icons.delete_outline), onPressed: onDelete),
              IconButton(iconSize: 18, icon: const Icon(Icons.arrow_forward), onPressed: onMoveRight),
            ],
          ),
        ],
      ),
    );
  }
}
