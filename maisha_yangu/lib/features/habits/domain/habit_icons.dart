import 'package:flutter/material.dart';

/// §8 "allow users to select from an existing icon library... do not rely
/// on emojis as the main icon system." A small curated set, stored as a
/// stable string id (not the IconData itself, which isn't const-safe to
/// persist) so habits remain renderable after an app update even if the
/// underlying IconData changes.
const habitIconIds = <String>[
  'water_drop',
  'directions_walk',
  'fitness_center',
  'self_improvement',
  'menu_book',
  'bedtime',
  'edit_note',
  'restaurant',
  'spa',
  'school',
  'savings',
  'cleaning_services',
  'medication',
  'favorite',
  'check_circle',
];

IconData habitIconFor(String? id) => switch (id) {
      'water_drop' => Icons.water_drop_outlined,
      'directions_walk' => Icons.directions_walk,
      'fitness_center' => Icons.fitness_center,
      'self_improvement' => Icons.self_improvement,
      'menu_book' => Icons.menu_book_outlined,
      'bedtime' => Icons.bedtime_outlined,
      'edit_note' => Icons.edit_note,
      'restaurant' => Icons.restaurant_outlined,
      'spa' => Icons.spa_outlined,
      'school' => Icons.school_outlined,
      'savings' => Icons.savings_outlined,
      'cleaning_services' => Icons.cleaning_services_outlined,
      'medication' => Icons.medication_outlined,
      'favorite' => Icons.favorite_outline,
      _ => Icons.check_circle_outline,
    };
