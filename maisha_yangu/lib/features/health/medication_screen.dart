import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/medication_providers.dart';

/// §7.2 medication reminders, §7.3 appointments. The disclaimer banner is
/// always visible, not something the user has to dig for.
class MedicationScreen extends StatelessWidget {
  const MedicationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.medicationTitle),
          bottom: TabBar(tabs: [Tab(text: l10n.medicationTab), Tab(text: l10n.appointmentTab)]),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Text(l10n.medicationDisclaimer, style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
            ),
            const Expanded(child: TabBarView(children: [_MedicationTab(), _AppointmentTab()])),
          ],
        ),
      ),
    );
  }
}

class _MedicationTab extends ConsumerWidget {
  const _MedicationTab();

  Future<void> _addMedication(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController();
    final doseController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.medicationNewTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.medicationName)),
            TextField(controller: doseController, decoration: InputDecoration(labelText: l10n.medicationDoseInstructions)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (confirmed != true || nameController.text.trim().isEmpty) return;

    await ref.read(medicationRepositoryProvider).createMedication(
          name: nameController.text.trim(),
          doseInstructions: doseController.text.trim().isEmpty ? null : doseController.text.trim(),
        );
    ref.invalidate(medicationsListProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final medicationsAsync = ref.watch(medicationsListProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addMedication(context, ref),
        child: const Icon(Icons.add),
      ),
      body: medicationsAsync.when(
        data: (medications) {
          if (medications.isEmpty) {
            return EmptyState(icon: Icons.medication_outlined, message: l10n.medicationNoneYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: medications.length,
            itemBuilder: (context, index) {
              final med = medications[index];
              return Card(
                child: ListTile(
                  title: Text(med.name),
                  subtitle: med.doseInstructions != null ? Text(med.doseInstructions!) : null,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.check_circle_outline, color: AppColors.statusPositive),
                        tooltip: l10n.medicationTaken,
                        onPressed: () => ref.read(medicationRepositoryProvider).recordDose(med.id, 'taken'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        tooltip: l10n.medicationSkipped,
                        onPressed: () => ref.read(medicationRepositoryProvider).recordDose(med.id, 'skipped'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.medicationCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(medicationsListProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

class _AppointmentTab extends ConsumerWidget {
  const _AppointmentTab();

  Future<void> _addAppointment(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final facilityController = TextEditingController();
    var scheduledAt = DateTime.now().add(const Duration(days: 1));

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.appointmentNewTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.appointmentTitleField)),
              TextField(controller: facilityController, decoration: InputDecoration(labelText: l10n.appointmentFacility)),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.appointmentDateTime),
                subtitle: Text('${scheduledAt.day}/${scheduledAt.month}/${scheduledAt.year}'),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: scheduledAt,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => scheduledAt = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
          ],
        ),
      ),
    );
    if (confirmed != true || titleController.text.trim().isEmpty) return;

    await ref.read(medicationRepositoryProvider).createAppointment(
          title: titleController.text.trim(),
          facility: facilityController.text.trim().isEmpty ? null : facilityController.text.trim(),
          scheduledAt: scheduledAt,
        );
    ref.invalidate(appointmentsListProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final appointmentsAsync = ref.watch(appointmentsListProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addAppointment(context, ref),
        child: const Icon(Icons.add),
      ),
      body: appointmentsAsync.when(
        data: (appointments) {
          if (appointments.isEmpty) {
            return EmptyState(icon: Icons.event_outlined, message: l10n.appointmentNoneYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: appointments.length,
            itemBuilder: (context, index) {
              final appt = appointments[index];
              return Card(
                child: ListTile(
                  title: Text(appt.title),
                  subtitle: Text(
                    '${appt.facility ?? ''} · ${appt.scheduledAt.day}/${appt.scheduledAt.month}/${appt.scheduledAt.year}',
                  ),
                  trailing: appt.status == 'upcoming'
                      ? PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'complete') {
                              ref.read(medicationRepositoryProvider).completeAppointment(appt.id);
                            } else {
                              ref.read(medicationRepositoryProvider).cancelAppointment(appt.id);
                            }
                            ref.invalidate(appointmentsListProvider);
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(value: 'complete', child: Text(l10n.appointmentComplete)),
                            PopupMenuItem(value: 'cancel', child: Text(l10n.appointmentCancel)),
                          ],
                        )
                      : Text(appt.status),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.appointmentCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(appointmentsListProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}
