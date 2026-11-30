import 'package:flutter/material.dart';

/// §9 — the fixed category list plus an icon for each, shared by the
/// category picker, the Goal Categories explore screen and goal cards.
/// "Other" always lets a user type a custom category instead.
class GoalCategory {
  const GoalCategory({required this.id, required this.label, required this.icon, required this.examples});
  final String id;
  final String label;
  final IconData icon;
  final List<String> examples;
}

const goalCategories = <GoalCategory>[
  GoalCategory(
    id: 'personal',
    label: 'Personal',
    icon: Icons.self_improvement_outlined,
    examples: ['Develop confidence', 'Improve communication', 'Learn a new skill', 'Become more disciplined'],
  ),
  GoalCategory(
    id: 'career',
    label: 'Career',
    icon: Icons.work_outline,
    examples: ['Get promoted', 'Find a new job', 'Start a business', 'Develop professional skills'],
  ),
  GoalCategory(
    id: 'education',
    label: 'Education',
    icon: Icons.school_outlined,
    examples: ['Complete a course', 'Learn a language', 'Finish a certification', 'Complete a degree'],
  ),
  GoalCategory(
    id: 'financial',
    label: 'Financial',
    icon: Icons.savings_outlined,
    examples: ['Build an emergency fund', 'Reduce debt', 'Save for a major purchase', 'Increase income'],
  ),
  GoalCategory(
    id: 'health_fitness',
    label: 'Health & Fitness',
    icon: Icons.favorite_outline,
    examples: ['Improve fitness', 'Establish a walking routine', 'Improve sleep consistency', 'Develop healthy habits'],
  ),
  GoalCategory(
    id: 'relationships',
    label: 'Relationships',
    icon: Icons.groups_outlined,
    examples: ['Spend more time with family', 'Improve communication', 'Maintain friendships', 'Strengthen relationships'],
  ),
  GoalCategory(
    id: 'lifestyle',
    label: 'Lifestyle',
    icon: Icons.home_outlined,
    examples: ['Travel', 'Organize a home', 'Establish a better routine', 'Improve daily living'],
  ),
  GoalCategory(
    id: 'spiritual_values',
    label: 'Spiritual & Values',
    icon: Icons.nightlight_outlined,
    examples: ['Develop a personal reflective practice', 'Spend more time reflecting on values', 'Establish meaningful personal routines'],
  ),
  GoalCategory(
    id: 'creativity',
    label: 'Creativity',
    icon: Icons.palette_outlined,
    examples: ['Write a book', 'Learn music', 'Develop an artistic skill', 'Complete a creative project'],
  ),
  GoalCategory(
    id: 'other',
    label: 'Other',
    icon: Icons.category_outlined,
    examples: [],
  ),
];

GoalCategory? goalCategoryById(String? id) {
  if (id == null) return null;
  for (final c in goalCategories) {
    if (c.id == id) return c;
  }
  return null;
}

IconData goalCategoryIcon(String? id) => goalCategoryById(id)?.icon ?? Icons.flag_outlined;
