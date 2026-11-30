import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/planner_providers.dart';

/// §12 — Events & Appointments: view/create/edit/delete, search handled via
/// simple client-side filter over the upcoming window.
class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final eventsAsync = ref.watch(upcomingEventsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.plannerEventsTitle),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: () => context.push('/planner/events/add'))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l10n.plannerSearchEvents, isDense: true, border: const OutlineInputBorder()),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: eventsAsync.when(
              data: (events) {
                final filtered = _search.isEmpty ? events : events.where((e) => e.title.toLowerCase().contains(_search)).toList();
                if (filtered.isEmpty) {
                  return EmptyState(icon: Icons.event_busy_outlined, message: l10n.plannerNoUpcomingEvents, action: FilledButton(onPressed: () => context.push('/planner/events/add'), child: Text(l10n.plannerAddEvent)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final e = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ListTile(
                        leading: const Icon(Icons.event_outlined, color: AppColors.primary),
                        title: Text(e.title),
                        subtitle: Text('${e.startsAt.day}/${e.startsAt.month}/${e.startsAt.year} · ${e.startsAt.hour.toString().padLeft(2, '0')}:${e.startsAt.minute.toString().padLeft(2, '0')}${e.location != null ? ' · ${e.location}' : ''}'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'delete') {
                              await ref.read(plannerRepositoryProvider).deleteEvent(e.id, wholeSeries: e.recurrenceParentId != null);
                              ref.invalidate(upcomingEventsProvider);
                            }
                          },
                          itemBuilder: (context) => [PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete))],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => EmptyState(icon: Icons.cloud_off_outlined, message: l10n.plannerCouldNotLoad),
            ),
          ),
        ],
      ),
    );
  }
}
