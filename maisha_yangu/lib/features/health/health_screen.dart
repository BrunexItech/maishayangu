import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../app/shared_widgets/measurement_result_dialog.dart';
import 'data/health_providers.dart';
import 'data/health_repository.dart';

/// §7.1 health measurements. BP/glucose/weight only for this phase, per
/// docs/architecture/roadmap.md. Every message shown here is the server's
/// draft, non-diagnostic classification — never a diagnosis.
class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  Future<void> _addBp(BuildContext context, WidgetRef ref) async {
    final systolicController = TextEditingController();
    final diastolicController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add blood pressure'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: systolicController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Systolic (top number)'),
            ),
            TextField(
              controller: diastolicController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Diastolic (bottom number)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
        ],
      ),
    );
    if (confirmed != true) return;
    final systolic = int.tryParse(systolicController.text);
    final diastolic = int.tryParse(diastolicController.text);
    if (systolic == null || diastolic == null) return;

    final result = await ref.read(healthRepositoryProvider).recordBp(
          systolic: systolic,
          diastolic: diastolic,
          measuredAt: DateTime.now(),
        );
    ref.invalidate(measurementsProvider);
    if (context.mounted) {
      await showMeasurementResult(context, classification: result.classification, trendFlag: result.trendFlag);
    }
  }

  Future<void> _addGlucose(BuildContext context, WidgetRef ref) async {
    final valueController = TextEditingController();
    var glucoseContext = 'fasting';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add blood glucose'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: valueController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'mmol/L'),
              ),
              DropdownButtonFormField<String>(
                initialValue: glucoseContext,
                items: const [
                  DropdownMenuItem(value: 'fasting', child: Text('Fasting')),
                  DropdownMenuItem(value: 'before_meal', child: Text('Before a meal')),
                  DropdownMenuItem(value: 'after_meal', child: Text('After a meal')),
                  DropdownMenuItem(value: 'random', child: Text('Random')),
                  DropdownMenuItem(value: 'bedtime', child: Text('Bedtime')),
                ],
                onChanged: (value) => setState(() => glucoseContext = value!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final value = double.tryParse(valueController.text);
    if (value == null) return;

    final result = await ref.read(healthRepositoryProvider).recordGlucose(
          mmolPerL: value,
          context: glucoseContext,
          measuredAt: DateTime.now(),
        );
    ref.invalidate(measurementsProvider);
    if (context.mounted) {
      await showMeasurementResult(context, classification: result.classification, trendFlag: result.trendFlag);
    }
  }

  Future<void> _addWeight(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add weight'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'kg'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
        ],
      ),
    );
    if (confirmed != true) return;
    final value = double.tryParse(controller.text);
    if (value == null) return;

    await ref.read(healthRepositoryProvider).recordWeight(kg: value, measuredAt: DateTime.now());
    ref.invalidate(measurementsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final measurementsAsync = ref.watch(measurementsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Afya Binafsi')),
      floatingActionButton: PopupMenuButton<String>(
        icon: const Icon(Icons.add),
        onSelected: (value) {
          if (value == 'bp') _addBp(context, ref);
          if (value == 'glucose') _addGlucose(context, ref);
          if (value == 'weight') _addWeight(context, ref);
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'bp', child: Text('Blood pressure')),
          PopupMenuItem(value: 'glucose', child: Text('Blood glucose')),
          PopupMenuItem(value: 'weight', child: Text('Weight')),
        ],
      ),
      body: measurementsAsync.when(
        data: (measurements) {
          if (measurements.isEmpty) {
            return const EmptyState(
              icon: Icons.monitor_heart_outlined,
              message: 'No readings yet. This is a personal notebook, not a diagnosis tool.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: measurements.length,
            itemBuilder: (context, index) => _MeasurementTile(measurement: measurements[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(child: Text('Could not load readings. Please try again.')),
      ),
    );
  }
}

class _MeasurementTile extends StatelessWidget {
  const _MeasurementTile({required this.measurement});
  final HealthMeasurement measurement;

  String get _subtitle {
    switch (measurement.type) {
      case 'bp':
        return '${measurement.valueJson['systolic']}/${measurement.valueJson['diastolic']} mmHg';
      case 'glucose':
        return '${measurement.valueJson['value']} mmol/L';
      case 'weight':
        return '${measurement.valueJson['value']} kg';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(_subtitle),
        subtitle: Text('${measurement.measuredAt.day}/${measurement.measuredAt.month}/${measurement.measuredAt.year}'),
      ),
    );
  }
}
