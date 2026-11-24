import 'package:flutter/material.dart';
import '../../app/shared_widgets/empty_state.dart';

/// §12.1 Maisha AI. The chat UI, permission broker and safety layer are
/// server-side work not yet built (docs/architecture/roadmap.md) — this
/// screen is a real, honest empty state rather than a chat box that talks to
/// nothing (§16.1 rule 2: no dummy functionality).
class AssistantScreen extends StatelessWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: EmptyState(
        icon: Icons.chat_bubble_outline,
        message: 'Maisha AI isn\'t connected yet.\nIt will only ever read what you explicitly allow it to.',
      ),
    );
  }
}
