import 'goal_enums.dart';

/// §21 — predefined templates that only ever pre-fill the Create Goal form;
/// selecting one never creates a goal by itself (spec: "do not create fake
/// goals from templates").
class GoalTemplate {
  const GoalTemplate({
    required this.title,
    required this.categoryId,
    required this.description,
    required this.goalType,
    this.suggestedMilestones = const [],
    this.unit,
  });

  final String title;
  final String categoryId;
  final String description;
  final GoalType goalType;
  final List<String> suggestedMilestones;
  final String? unit;
}

const goalTemplates = <GoalTemplate>[
  // Financial
  GoalTemplate(
    title: 'Build an emergency fund',
    categoryId: 'financial',
    description: 'Save a cushion for unexpected expenses.',
    goalType: GoalType.numeric,
    unit: 'KES',
  ),
  GoalTemplate(
    title: 'Save for a major purchase',
    categoryId: 'financial',
    description: 'Put aside money toward something specific.',
    goalType: GoalType.numeric,
    unit: 'KES',
  ),
  GoalTemplate(
    title: 'Reduce debt',
    categoryId: 'financial',
    description: 'Pay down an existing debt over time.',
    goalType: GoalType.numeric,
    unit: 'KES',
  ),
  // Career
  GoalTemplate(
    title: 'Improve professional skills',
    categoryId: 'career',
    description: 'Build a specific skill relevant to your work.',
    goalType: GoalType.milestone,
    suggestedMilestones: ['Identify the skill to build', 'Find a course or mentor', 'Practice regularly', 'Apply it at work'],
  ),
  GoalTemplate(
    title: 'Earn a certification',
    categoryId: 'career',
    description: 'Work toward a professional certification.',
    goalType: GoalType.milestone,
    suggestedMilestones: ['Research requirements', 'Enroll', 'Study', 'Sit the exam'],
  ),
  GoalTemplate(
    title: 'Apply for a new role',
    categoryId: 'career',
    description: 'Move your job search forward deliberately.',
    goalType: GoalType.milestone,
    suggestedMilestones: ['Update CV', 'Identify target roles', 'Apply', 'Prepare for interviews'],
  ),
  // Education
  GoalTemplate(
    title: 'Complete a course',
    categoryId: 'education',
    description: 'Finish a course you have started or want to start.',
    goalType: GoalType.milestone,
  ),
  GoalTemplate(
    title: 'Learn a language',
    categoryId: 'education',
    description: 'Build conversational ability in a new language.',
    goalType: GoalType.numeric,
    unit: 'lessons',
  ),
  GoalTemplate(
    title: 'Complete a certification',
    categoryId: 'education',
    description: 'Work through a structured certification program.',
    goalType: GoalType.milestone,
  ),
  // Health & Fitness
  GoalTemplate(
    title: 'Improve fitness',
    categoryId: 'health_fitness',
    description: 'Build a consistent, sustainable fitness routine.',
    goalType: GoalType.habitLinked,
  ),
  GoalTemplate(
    title: 'Establish an exercise routine',
    categoryId: 'health_fitness',
    description: 'Make exercise a regular part of your week.',
    goalType: GoalType.habitLinked,
  ),
  GoalTemplate(
    title: 'Improve sleep consistency',
    categoryId: 'health_fitness',
    description: 'Build a more regular sleep schedule.',
    goalType: GoalType.habitLinked,
  ),
  // Personal
  GoalTemplate(
    title: 'Read more books',
    categoryId: 'personal',
    description: 'Set a reading target and track it.',
    goalType: GoalType.numeric,
    unit: 'books',
  ),
  GoalTemplate(
    title: 'Learn a new skill',
    categoryId: 'personal',
    description: 'Pick a skill and work toward it deliberately.',
    goalType: GoalType.milestone,
  ),
  GoalTemplate(
    title: 'Develop confidence',
    categoryId: 'personal',
    description: 'Work on confidence through small, practical steps.',
    goalType: GoalType.custom,
  ),
  // Lifestyle
  GoalTemplate(
    title: 'Organize my home',
    categoryId: 'lifestyle',
    description: 'Work through your home space by space.',
    goalType: GoalType.milestone,
  ),
  GoalTemplate(
    title: 'Plan a trip',
    categoryId: 'lifestyle',
    description: 'Turn a trip idea into a concrete plan.',
    goalType: GoalType.milestone,
    suggestedMilestones: ['Choose a destination', 'Set a budget', 'Book travel', 'Plan the itinerary'],
  ),
  GoalTemplate(
    title: 'Establish a consistent routine',
    categoryId: 'lifestyle',
    description: 'Bring more structure to your days.',
    goalType: GoalType.habitLinked,
  ),
  // Creativity
  GoalTemplate(
    title: 'Write a book',
    categoryId: 'creativity',
    description: 'Make steady progress on a writing project.',
    goalType: GoalType.numeric,
    unit: 'words',
  ),
  GoalTemplate(
    title: 'Complete an art project',
    categoryId: 'creativity',
    description: 'Finish a creative project you care about.',
    goalType: GoalType.milestone,
  ),
  GoalTemplate(
    title: 'Learn music',
    categoryId: 'creativity',
    description: 'Build a musical skill through regular practice.',
    goalType: GoalType.habitLinked,
  ),
];

const goalTemplateCategoryIds = [
  'personal', 'career', 'education', 'financial', 'health_fitness', 'relationships', 'lifestyle', 'creativity', 'other',
];
