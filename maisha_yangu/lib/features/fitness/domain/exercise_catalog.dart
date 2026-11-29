/// §7/§8 Exercise Library — a bundled, curated catalog. There is no backend
/// exercise-content service (confirmed: no such module exists server-side),
/// so this ships with the app, the same way Cycle's education content does.
/// Each exercise's demonstration is a real bundled photo pair (see
/// [exercisesWithPhotoDemonstration] and assets/exercise_photos/) when one
/// exists from a verified, correctly-matched entry in the public-domain
/// (Unlicense) "free-exercise-db" dataset; otherwise it falls back to the
/// natively-drawn [AnimationPattern] illustration (§8's own "animated
/// skeletal/motion illustrations" option) — never a static image standing
/// in where no real photo was verified, and never a broken video player,
/// since no licensed video asset exists to embed.
library;

/// Exercise ids with a verified-correct real photo pair bundled at
/// assets/exercise_photos/<id>/0.jpg and 1.jpg. Every other catalog entry
/// uses the illustrated [AnimationPattern] fallback instead.
const exercisesWithPhotoDemonstration = <String>{
  'bodyweight_squat',
  'lunge',
  'push_up',
  'plank',
  'arm_circles',
  'leg_raise',
  'seated_hamstring_stretch',
  'jumping_jack',
};

enum ExerciseCategory { cardio, strength, mobility, flexibility, core, lowImpact, beginner, equipmentFree, homeWorkout, warmUp, coolDown }

enum AnimationPattern { squat, pushUp, plank, walkInPlace, armCircle, legRaise, stretch, jumpingJack, lunge, breathe }

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.categories,
    required this.difficulty,
    required this.muscleGroups,
    required this.equipment,
    required this.instructions,
    required this.startingPosition,
    required this.breathingGuidance,
    required this.commonMistakes,
    required this.modifications,
    required this.safetyGuidance,
    required this.defaultReps,
    required this.defaultDurationSeconds,
    required this.defaultRestSeconds,
    required this.animation,
    required this.tags,
    this.relatedExerciseIds = const [],
  });

  final String id;
  final String name;
  final List<ExerciseCategory> categories;
  final String difficulty; // beginner|intermediate|advanced
  final List<String> muscleGroups;
  final List<String> equipment; // empty = equipment-free
  final String instructions;
  final String startingPosition;
  final String breathingGuidance;
  final List<String> commonMistakes;
  final List<String> modifications;
  final String safetyGuidance;
  final int? defaultReps;
  final int? defaultDurationSeconds;
  final int defaultRestSeconds;
  final AnimationPattern animation;
  final List<String> tags;
  final List<String> relatedExerciseIds;

  bool get isEquipmentFree => equipment.isEmpty;
  bool get isLowImpact => categories.contains(ExerciseCategory.lowImpact);
  bool get hasPhotoDemonstration => exercisesWithPhotoDemonstration.contains(id);
  List<String> get photoFramePaths => [
        'assets/exercise_photos/$id/0.jpg',
        'assets/exercise_photos/$id/1.jpg',
      ];
}

const exerciseCatalog = <Exercise>[
  Exercise(
    id: 'bodyweight_squat',
    name: 'Bodyweight Squat',
    categories: [ExerciseCategory.strength, ExerciseCategory.equipmentFree, ExerciseCategory.beginner, ExerciseCategory.homeWorkout],
    difficulty: 'beginner',
    muscleGroups: ['legs', 'glutes'],
    equipment: [],
    instructions: 'Lower your hips back and down as if sitting into a chair, keeping your chest up, then push back up to standing.',
    startingPosition: 'Stand with feet shoulder-width apart, toes slightly out.',
    breathingGuidance: 'Inhale as you lower, exhale as you stand up.',
    commonMistakes: ['Letting knees cave inward', 'Rising onto toes', 'Rounding the lower back'],
    modifications: ['Hold onto a chair or counter for balance', 'Reduce depth if knees are uncomfortable'],
    safetyGuidance: 'Stop if you feel sharp knee or lower-back pain. Keep movements slow and controlled.',
    defaultReps: 12,
    defaultDurationSeconds: null,
    defaultRestSeconds: 30,
    animation: AnimationPattern.squat,
    tags: ['legs', 'no equipment', 'beginner friendly'],
    relatedExerciseIds: ['lunge', 'wall_sit'],
  ),
  Exercise(
    id: 'lunge',
    name: 'Forward Lunge',
    categories: [ExerciseCategory.strength, ExerciseCategory.equipmentFree, ExerciseCategory.homeWorkout],
    difficulty: 'intermediate',
    muscleGroups: ['legs', 'glutes'],
    equipment: [],
    instructions: 'Step forward and lower your hips until both knees are bent at about 90 degrees, then push back to standing.',
    startingPosition: 'Stand tall with feet together.',
    breathingGuidance: 'Inhale stepping forward, exhale pushing back up.',
    commonMistakes: ['Letting the front knee go past the toes', 'Leaning the torso too far forward'],
    modifications: ['Use a shorter step', 'Hold a wall or chair for balance'],
    safetyGuidance: 'Avoid on uneven or slippery surfaces. Stop with any sharp knee pain.',
    defaultReps: 10,
    defaultDurationSeconds: null,
    defaultRestSeconds: 30,
    animation: AnimationPattern.lunge,
    tags: ['legs', 'no equipment'],
    relatedExerciseIds: ['bodyweight_squat'],
  ),
  Exercise(
    id: 'push_up',
    name: 'Push-Up',
    categories: [ExerciseCategory.strength, ExerciseCategory.equipmentFree, ExerciseCategory.homeWorkout],
    difficulty: 'intermediate',
    muscleGroups: ['chest', 'arms', 'core'],
    equipment: [],
    instructions: 'Lower your chest toward the floor by bending the elbows, then press back up to the starting position.',
    startingPosition: 'Hands under shoulders, body in a straight line from head to heels, or knees down for an easier version.',
    breathingGuidance: 'Inhale lowering down, exhale pressing up.',
    commonMistakes: ['Letting the hips sag', 'Flaring elbows out wide', 'Partial range of motion'],
    modifications: ['Perform from the knees', 'Perform against a wall or raised surface'],
    safetyGuidance: 'Stop if you feel wrist or shoulder pain; try the knee or wall version instead.',
    defaultReps: 10,
    defaultDurationSeconds: null,
    defaultRestSeconds: 30,
    animation: AnimationPattern.pushUp,
    tags: ['upper body', 'no equipment'],
  ),
  Exercise(
    id: 'plank',
    name: 'Plank Hold',
    categories: [ExerciseCategory.core, ExerciseCategory.equipmentFree, ExerciseCategory.homeWorkout],
    difficulty: 'beginner',
    muscleGroups: ['core'],
    equipment: [],
    instructions: 'Hold a straight line from head to heels, supported on forearms and toes (or knees), keeping the core braced.',
    startingPosition: 'Forearms on the floor, elbows under shoulders.',
    breathingGuidance: 'Breathe steadily throughout — never hold your breath.',
    commonMistakes: ['Letting the hips drop', 'Raising the hips too high'],
    modifications: ['Hold from the knees instead of toes', 'Reduce hold time'],
    safetyGuidance: 'Stop if you feel lower-back strain. Keep the core braced rather than the back arched.',
    defaultReps: null,
    defaultDurationSeconds: 30,
    defaultRestSeconds: 30,
    animation: AnimationPattern.plank,
    tags: ['core', 'no equipment'],
  ),
  Exercise(
    id: 'walk_in_place',
    name: 'Walk in Place',
    categories: [ExerciseCategory.cardio, ExerciseCategory.lowImpact, ExerciseCategory.beginner, ExerciseCategory.equipmentFree, ExerciseCategory.warmUp],
    difficulty: 'beginner',
    muscleGroups: ['legs', 'heart'],
    equipment: [],
    instructions: 'March in place at a steady pace, swinging your arms naturally.',
    startingPosition: 'Stand tall with feet hip-width apart.',
    breathingGuidance: 'Breathe naturally and steadily.',
    commonMistakes: ['Shuffling feet without lifting knees'],
    modifications: ['Hold a support for balance', 'March slower'],
    safetyGuidance: 'A good, low-impact warm-up or standalone activity — suitable for most fitness levels.',
    defaultReps: null,
    defaultDurationSeconds: 120,
    defaultRestSeconds: 15,
    animation: AnimationPattern.walkInPlace,
    tags: ['cardio', 'low impact', 'no equipment'],
  ),
  Exercise(
    id: 'jumping_jack',
    name: 'Jumping Jack',
    categories: [ExerciseCategory.cardio, ExerciseCategory.equipmentFree, ExerciseCategory.homeWorkout],
    difficulty: 'beginner',
    muscleGroups: ['legs', 'shoulders', 'heart'],
    equipment: [],
    instructions: 'Jump while spreading your legs and raising your arms overhead, then jump back to the starting position.',
    startingPosition: 'Stand with feet together, arms at your sides.',
    breathingGuidance: 'Breathe rhythmically with the movement.',
    commonMistakes: ['Landing stiff-legged'],
    modifications: ['Step side to side instead of jumping, for a low-impact version'],
    safetyGuidance: 'Avoid if you have knee or ankle concerns — use the step-touch modification instead.',
    defaultReps: 20,
    defaultDurationSeconds: null,
    defaultRestSeconds: 30,
    animation: AnimationPattern.jumpingJack,
    tags: ['cardio', 'no equipment'],
  ),
  Exercise(
    id: 'arm_circles',
    name: 'Arm Circles',
    categories: [ExerciseCategory.mobility, ExerciseCategory.warmUp, ExerciseCategory.equipmentFree, ExerciseCategory.beginner],
    difficulty: 'beginner',
    muscleGroups: ['shoulders'],
    equipment: [],
    instructions: 'Extend your arms out to the sides and make slow, controlled circles, then reverse direction.',
    startingPosition: 'Stand tall with arms extended at shoulder height.',
    breathingGuidance: 'Breathe steadily throughout.',
    commonMistakes: ['Circling too fast to control'],
    modifications: ['Make smaller circles', 'Lower the arms if shoulders are uncomfortable'],
    safetyGuidance: 'Keep movements slow and controlled, especially if you have shoulder discomfort.',
    defaultReps: null,
    defaultDurationSeconds: 30,
    defaultRestSeconds: 10,
    animation: AnimationPattern.armCircle,
    tags: ['warm-up', 'mobility', 'no equipment'],
  ),
  Exercise(
    id: 'leg_raise',
    name: 'Lying Leg Raise',
    categories: [ExerciseCategory.core, ExerciseCategory.equipmentFree, ExerciseCategory.homeWorkout],
    difficulty: 'intermediate',
    muscleGroups: ['core'],
    equipment: [],
    instructions: 'Lying on your back, raise both legs toward the ceiling, keeping them straight, then lower slowly without touching the floor.',
    startingPosition: 'Lie flat on your back, legs extended, hands by your sides or under your lower back.',
    breathingGuidance: 'Exhale raising the legs, inhale lowering them.',
    commonMistakes: ['Arching the lower back'],
    modifications: ['Bend the knees to reduce difficulty', 'Raise one leg at a time'],
    safetyGuidance: 'Stop if you feel lower-back strain; try the bent-knee version instead.',
    defaultReps: 12,
    defaultDurationSeconds: null,
    defaultRestSeconds: 30,
    animation: AnimationPattern.legRaise,
    tags: ['core', 'no equipment'],
  ),
  Exercise(
    id: 'seated_hamstring_stretch',
    name: 'Seated Hamstring Stretch',
    categories: [ExerciseCategory.flexibility, ExerciseCategory.coolDown, ExerciseCategory.equipmentFree, ExerciseCategory.beginner, ExerciseCategory.lowImpact],
    difficulty: 'beginner',
    muscleGroups: ['hamstrings'],
    equipment: [],
    instructions: 'Sitting with one leg extended, gently reach toward your toes, keeping your back long rather than rounded.',
    startingPosition: 'Sit on the floor with one leg extended, the other bent with the foot near the inner thigh.',
    breathingGuidance: 'Breathe slowly and deeply, easing deeper into the stretch on each exhale.',
    commonMistakes: ['Bouncing into the stretch', 'Rounding the back sharply'],
    modifications: ['Use a towel around the foot if you can\'t reach it', 'Keep a slight bend in the knee'],
    safetyGuidance: 'Ease in gently — a stretch should feel like mild tension, never pain.',
    defaultReps: null,
    defaultDurationSeconds: 30,
    defaultRestSeconds: 10,
    animation: AnimationPattern.stretch,
    tags: ['flexibility', 'cool-down', 'no equipment'],
  ),
  Exercise(
    id: 'deep_breathing',
    name: 'Deep Breathing',
    categories: [ExerciseCategory.coolDown, ExerciseCategory.mobility, ExerciseCategory.equipmentFree, ExerciseCategory.beginner, ExerciseCategory.lowImpact],
    difficulty: 'beginner',
    muscleGroups: ['none'],
    equipment: [],
    instructions: 'Breathe in slowly through the nose for 4 counts, hold briefly, then breathe out slowly through the mouth for 6 counts.',
    startingPosition: 'Sit or lie comfortably with your shoulders relaxed.',
    breathingGuidance: 'This exercise is the breathing itself — keep it slow and unforced.',
    commonMistakes: ['Breathing too fast or shallow'],
    modifications: ['Shorten the counts if 4-6 feels difficult at first'],
    safetyGuidance: 'Stop if you feel light-headed and return to normal breathing.',
    defaultReps: null,
    defaultDurationSeconds: 60,
    defaultRestSeconds: 0,
    animation: AnimationPattern.breathe,
    tags: ['cool-down', 'low impact', 'no equipment'],
  ),
  Exercise(
    id: 'wall_sit',
    name: 'Wall Sit',
    categories: [ExerciseCategory.strength, ExerciseCategory.lowImpact, ExerciseCategory.equipmentFree, ExerciseCategory.beginner, ExerciseCategory.homeWorkout],
    difficulty: 'beginner',
    muscleGroups: ['legs'],
    equipment: [],
    instructions: 'Slide down a wall until your knees are bent at about 90 degrees and hold the position.',
    startingPosition: 'Stand with your back against a wall, feet shoulder-width apart.',
    breathingGuidance: 'Breathe steadily throughout the hold.',
    commonMistakes: ['Letting the knees go past the toes'],
    modifications: ['Hold for a shorter time', 'Use a shallower knee bend'],
    safetyGuidance: 'Stop with any sharp knee pain.',
    defaultReps: null,
    defaultDurationSeconds: 30,
    defaultRestSeconds: 30,
    animation: AnimationPattern.squat,
    tags: ['legs', 'low impact', 'no equipment'],
  ),
];

Exercise? findExercise(String id) {
  for (final e in exerciseCatalog) {
    if (e.id == id) return e;
  }
  return null;
}
