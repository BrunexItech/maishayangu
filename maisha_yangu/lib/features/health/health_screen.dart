import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);
    final systolicController = TextEditingController();
    final diastolicController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.healthAddBp),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: systolicController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.healthSystolic),
            ),
            TextField(
              controller: diastolicController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.healthDiastolic),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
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
    final l10n = AppLocalizations.of(context);
    final valueController = TextEditingController();
    var glucoseContext = 'fasting';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.healthAddGlucose),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: valueController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: l10n.healthMmolPerL),
              ),
              DropdownButtonFormField<String>(
                initialValue: glucoseContext,
                items: [
                  DropdownMenuItem(value: 'fasting', child: Text(l10n.healthContextFasting)),
                  DropdownMenuItem(value: 'before_meal', child: Text(l10n.healthContextBeforeMeal)),
                  DropdownMenuItem(value: 'after_meal', child: Text(l10n.healthContextAfterMeal)),
                  DropdownMenuItem(value: 'random', child: Text(l10n.healthContextRandom)),
                  DropdownMenuItem(value: 'bedtime', child: Text(l10n.healthContextBedtime)),
                ],
                onChanged: (value) => setState(() => glucoseContext = value!),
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
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.healthAddWeight),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l10n.healthKg),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (confirmed != true) return;
    final value = double.tryParse(controller.text);
    if (value == null) return;

    await ref.read(healthRepositoryProvider).recordWeight(kg: value, measuredAt: DateTime.now());
    ref.invalidate(measurementsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonSaved)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final measurementsAsync = ref.watch(measurementsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.healthTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.female_outlined),
            tooltip: l10n.womensHealthTitle,
            onPressed: () => context.push('/health/womens-health'),
          ),
          IconButton(
            icon: const Icon(Icons.medication_outlined),
            tooltip: l10n.medicationTitle,
            onPressed: () => context.push('/medication'),
          ),
          IconButton(
            icon: const Icon(Icons.restaurant_outlined),
            tooltip: l10n.nutritionTitle,
            onPressed: () => context.push('/nutrition'),
          ),
        ],
      ),
      floatingActionButton: Builder(
        builder: (context) => PopupMenuButton<String>(
          tooltip: '',
          onSelected: (value) {
            if (value == 'bp') _addBp(context, ref);
            if (value == 'glucose') _addGlucose(context, ref);
            if (value == 'weight') _addWeight(context, ref);
          },
          itemBuilder: (context) => [
            PopupMenuItem(value: 'bp', child: Text(l10n.healthBloodPressure)),
            PopupMenuItem(value: 'glucose', child: Text(l10n.healthBloodGlucose)),
            PopupMenuItem(value: 'weight', child: Text(l10n.healthWeight)),
          ],
          child: Material(
            color: Theme.of(context).colorScheme.primary,
            shape: const CircleBorder(),
            elevation: 4,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Icon(Icons.add, color: Colors.white),
            ),
          ),
        ),
      ),
      body: measurementsAsync.when(
        data: (measurements) {
          if (measurements.isEmpty) {
            return EmptyState(icon: Icons.monitor_heart_outlined, message: l10n.healthNoReadingsYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: measurements.length,
            itemBuilder: (context, index) => _MeasurementTile(measurement: measurements[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.healthCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(measurementsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

class _MeasurementTile extends StatelessWidget {
  const _MeasurementTile({required this.measurement});
  final HealthMeasurement measurement;

  String get _value {
    switch (measurement.type) {
      case 'bp':
        return '${measurement.valueJson['systolic']}/${measurement.valueJson['diastolic']}';
      case 'glucose':
        return '${measurement.valueJson['value']}';
      case 'weight':
        return '${measurement.valueJson['value']}';
      default:
        return '';
    }
  }

  String get _unit {
    switch (measurement.type) {
      case 'bp':
        return 'mmHg';
      case 'glucose':
        return 'mmol/L';
      case 'weight':
        return 'kg';
      default:
        return '';
    }
  }

  IconData get _icon {
    switch (measurement.type) {
      case 'bp':
        return Icons.favorite;
      case 'glucose':
        return Icons.water_drop;
      case 'weight':
        return Icons.monitor_weight_outlined;
      default:
        return Icons.monitor_heart_outlined;
    }
  }

  String _label(AppLocalizations l10n) {
    switch (measurement.type) {
      case 'bp':
        return l10n.healthBloodPressure;
      case 'glucose':
        return l10n.healthBloodGlucose;
      case 'weight':
        return l10n.healthWeight;
      default:
        return '';
    }
  }

  Color _color(ColorScheme colorScheme) {
    switch (measurement.type) {
      case 'bp':
        return AppColors.statusNegative;
      case 'glucose':
        return colorScheme.secondary;
      default:
        return colorScheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final color = _color(colorScheme);
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.12), child: Icon(_icon, color: color)),
        title: Text(_label(l10n), style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${measurement.measuredAt.day}/${measurement.measuredAt.month}/${measurement.measuredAt.year}'),
        trailing: Text(
          '$_value $_unit',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: color),
        ),
      ),
    );
  }
}
