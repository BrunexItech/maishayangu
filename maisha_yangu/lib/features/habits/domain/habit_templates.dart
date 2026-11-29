import 'habit_frequency.dart';

/// §14 Habit Templates — a bundled starter library, same "ships with the
/// app" precedent as the Fitness exercise catalog. Selecting one only
/// pre-fills the create form (§14 "must not create habits automatically
/// without user confirmation") — nothing here writes to the repository.
class HabitTemplate {
  const HabitTemplate({
    required this.name,
    required this.category,
    required this.icon,
    required this.description,
    required this.frequency,
    this.trackingType = 'simple',
    this.targetValue,
    this.targetUnit,
  });

  final String name;
  final String category;
  final String icon;
  final String description;
  final HabitFrequency frequency;
  final String trackingType;
  final double? targetValue;
  final String? targetUnit;
}

final habitTemplates = <HabitTemplate>[
  const HabitTemplate(
    name: 'Drink water',
    category: 'Health',
    icon: 'water_drop',
    description: 'Stay hydrated through the day.',
    frequency: HabitFrequency.daily(),
    trackingType: 'numeric',
    targetValue: 8,
    targetUnit: 'glasses',
  ),
  const HabitTemplate(
    name: 'Prepare a healthy meal',
    category: 'Health',
    icon: 'restaurant',
    description: 'Cook or prepare one nutritious meal.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Walk 30 minutes',
    category: 'Fitness',
    icon: 'directions_walk',
    description: 'A brisk walk, any time of day.',
    frequency: HabitFrequency.daily(),
    trackingType: 'duration',
    targetValue: 30,
    targetUnit: 'minutes',
  ),
  const HabitTemplate(
    name: 'Stretch',
    category: 'Fitness',
    icon: 'fitness_center',
    description: 'A short stretching session.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Exercise',
    category: 'Fitness',
    icon: 'fitness_center',
    description: 'Any form of structured exercise.',
    frequency: HabitFrequency.timesPerWeek(3),
  ),
  const HabitTemplate(
    name: 'Meditate',
    category: 'Mindfulness',
    icon: 'self_improvement',
    description: 'A few quiet minutes to reset.',
    frequency: HabitFrequency.daily(),
    trackingType: 'duration',
    targetValue: 10,
    targetUnit: 'minutes',
  ),
  const HabitTemplate(
    name: 'Practice gratitude',
    category: 'Mindfulness',
    icon: 'favorite',
    description: 'Note down something you\'re grateful for.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Journal',
    category: 'Mindfulness',
    icon: 'edit_note',
    description: 'Write a few lines about your day.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Plan the day',
    category: 'Productivity',
    icon: 'edit_note',
    description: 'A few minutes to set your priorities.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Focused work',
    category: 'Productivity',
    icon: 'school',
    description: 'A block of uninterrupted, focused time.',
    frequency: HabitFrequency.daily(),
    trackingType: 'duration',
    targetValue: 60,
    targetUnit: 'minutes',
  ),
  const HabitTemplate(
    name: 'Brush teeth',
    category: 'Personal Care',
    icon: 'cleaning_services',
    description: 'Morning and evening care.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Skincare routine',
    category: 'Personal Care',
    icon: 'spa',
    description: 'A few minutes for your skin.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Read 10 pages',
    category: 'Learning',
    icon: 'menu_book',
    description: 'A little reading, every day.',
    frequency: HabitFrequency.daily(),
    trackingType: 'numeric',
    targetValue: 10,
    targetUnit: 'pages',
  ),
  const HabitTemplate(
    name: 'Learn a new skill',
    category: 'Learning',
    icon: 'school',
    description: 'Time set aside for learning.',
    frequency: HabitFrequency.timesPerWeek(3),
  ),
  const HabitTemplate(
    name: 'Consistent bedtime',
    category: 'Sleep',
    icon: 'bedtime',
    description: 'Go to bed at roughly the same time.',
    frequency: HabitFrequency.daily(),
  ),
  const HabitTemplate(
    name: 'Prepare for bed',
    category: 'Sleep',
    icon: 'bedtime',
    description: 'Wind down before sleeping.',
    frequency: HabitFrequency.daily(),
  ),
];

const habitTemplateCategories = <String>[
  'Health',
  'Fitness',
  'Mindfulness',
  'Productivity',
  'Personal Care',
  'Learning',
  'Lifestyle',
  'Sleep',
];
