import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'domain/exercise_catalog.dart';

/// Exercise Library + Search/Filtering (§7), combined per the spec's own
/// "screens may be combined" allowance — filtering a catalog this small
/// doesn't warrant a separate page.
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key});

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  String _query = '';
  ExerciseCategory? _category;
  bool _equipmentFreeOnly = false;

  List<Exercise> get _filtered {
    return exerciseCatalog.where((e) {
      if (_query.isNotEmpty && !e.name.toLowerCase().contains(_query.toLowerCase())) return false;
      if (_category != null && !e.categories.contains(_category)) return false;
      if (_equipmentFreeOnly && !e.isEquipmentFree) return false;
      return true;
    }).toList();
  }

  String _categoryLabel(AppLocalizations l10n, ExerciseCategory c) => switch (c) {
        ExerciseCategory.cardio => l10n.fitnessCategoryCardio,
        ExerciseCategory.strength => l10n.fitnessCategoryStrength,
        ExerciseCategory.mobility => l10n.fitnessCategoryMobility,
        ExerciseCategory.flexibility => l10n.fitnessCategoryFlexibility,
        ExerciseCategory.core => l10n.fitnessCategoryCore,
        ExerciseCategory.lowImpact => l10n.fitnessCategoryLowImpact,
        ExerciseCategory.beginner => l10n.fitnessCategoryBeginner,
        ExerciseCategory.equipmentFree => l10n.fitnessCategoryEquipmentFree,
        ExerciseCategory.homeWorkout => l10n.fitnessCategoryHomeWorkout,
        ExerciseCategory.warmUp => l10n.fitnessCategoryWarmUp,
        ExerciseCategory.coolDown => l10n.fitnessCategoryCoolDown,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = _filtered;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fitnessExerciseLibraryTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.fitnessSearchExercises,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: FilterChip(label: Text(l10n.fitnessEquipmentFreeOnly), selected: _equipmentFreeOnly, onSelected: (v) => setState(() => _equipmentFreeOnly = v)),
                ),
                for (final category in ExerciseCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(
                      label: Text(_categoryLabel(l10n, category)),
                      selected: _category == category,
                      onSelected: (v) => setState(() => _category = v ? category : null),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: results.isEmpty
                ? Center(child: Text(l10n.fitnessNoExercisesFound))
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final e = results[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: AppColors.fitnessAccent, child: Icon(Icons.fitness_center, color: AppColors.primary)),
                          title: Text(e.name),
                          subtitle: Text('${e.difficulty} · ${e.muscleGroups.join(', ')}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/fitness/exercises/${e.id}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
