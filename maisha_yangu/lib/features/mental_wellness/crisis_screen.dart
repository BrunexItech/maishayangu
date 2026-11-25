import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../maisha_ai/data/ai_repository.dart' show CrisisResource;
import 'data/mental_wellness_providers.dart';

/// §10 crisis protocol #2: "a calm, short screen that encourages immediate
/// human support, with one-tap call buttons. No further logging or AI
/// questions before the help options are shown." This screen does neither
/// — it only renders the resource list and dials. Shared by the Hisia
/// module and Maisha AI (§10 #1: "always-visible... in this module and in
/// Maisha AI") so there's one crisis screen, not two that could drift.
///
/// Draft content, not yet reviewed: §10 requires this protocol to be
/// "designed and approved by a qualified Kenyan mental-health
/// professional before release" — see docs/product/open_decisions.md and
/// roadmap.md's gates list. Resources come from GET /crisis/resources
/// (backend/src/modules/ai/safety.ts), not invented here.
class CrisisScreen extends ConsumerWidget {
  const CrisisScreen({super.key});

  /// "999 or 112" -> ["999", "112"]; "+254 722 178 177 (call, SMS,
  /// WhatsApp)" -> ["+254 722 178 177"]. Strips parenthetical notes, which
  /// [CrisisResource.notes] already carries separately.
  List<String> _dialableNumbers(String contact) {
    final withoutNotes = contact.replaceAll(RegExp(r'\(.*?\)'), '').trim();
    return withoutNotes.split(RegExp(r'\s+or\s+', caseSensitive: false)).map((n) => n.trim()).where((n) => n.isNotEmpty).toList();
  }

  Future<void> _call(String number) async {
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final resourcesAsync = ref.watch(crisisResourcesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.crisisScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(l10n.crisisScreenIntro, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.lg),
          resourcesAsync.when(
            data: (resources) => Column(
              children: [
                for (final resource in resources)
                  _ResourceCard(
                    resource: resource,
                    callLabel: l10n.crisisCall,
                    onCall: _call,
                    dialableNumbers: _dialableNumbers(resource.contact),
                  ),
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Column(
              children: [
                Text(l10n.crisisCouldNotLoad, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () => _call('999'),
                  icon: const Icon(Icons.call),
                  label: Text('${l10n.crisisCall} 999 / 112'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.resource, required this.callLabel, required this.onCall, required this.dialableNumbers});
  final CrisisResource resource;
  final String callLabel;
  final Future<void> Function(String) onCall;
  final List<String> dialableNumbers;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(resource.service, style: Theme.of(context).textTheme.titleMedium),
            if (resource.notes != null) Text(resource.notes!, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final number in dialableNumbers)
                  FilledButton.icon(
                    onPressed: () => onCall(number),
                    icon: const Icon(Icons.call),
                    label: Text('$callLabel $number'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
