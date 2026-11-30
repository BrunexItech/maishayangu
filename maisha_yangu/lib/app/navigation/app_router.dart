import 'package:go_router/go_router.dart';
import '../../features/finance/add_account_screen.dart';
import '../../features/finance/add_transaction_screen.dart';
import '../../features/finance/bills_screen.dart';
import '../../features/finance/budgets_savings_debts_screen.dart';
import '../../features/finance/debt_payoff_screen.dart';
import '../../features/finance/finance_overview_screen.dart';
import '../../features/finance/import/finance_import_screen.dart';
import '../../features/finance/mpesa_paste_screen.dart';
import '../../features/finance/reports_screen.dart';
import '../../features/fitness/active_workout_screen.dart';
import '../../features/fitness/condition_recommendations_screen.dart';
import '../../features/fitness/exercise_details_screen.dart';
import '../../features/fitness/exercise_library_screen.dart';
import '../../features/fitness/fitness_assessment_screen.dart';
import '../../features/fitness/fitness_overview_screen.dart';
import '../../features/fitness/fitness_reminders_screen.dart';
import '../../features/fitness/workout_completion_screen.dart';
import '../../features/fitness/workout_history_screen.dart';
import '../../features/fitness/workout_plan_builder_screen.dart';
import '../../features/fitness/workout_plans_screen.dart';
import '../../features/shopping/product_comparison_screen.dart';
import '../../features/shopping/product_result_screen.dart';
import '../../features/shopping/product_scanner_screen.dart';
import '../../features/shopping/shopping_history_screen.dart';
import '../../features/shopping/shopping_list_details_screen.dart';
import '../../features/shopping/shopping_lists_screen.dart';
import '../../features/shopping/shopping_overview_screen.dart';
import '../../features/shopping/shopping_settings_screen.dart';
import '../../features/cycle/cycle_calendar_screen.dart';
import '../../features/cycle/cycle_daily_details_screen.dart';
import '../../features/cycle/cycle_education_screen.dart';
import '../../features/cycle/cycle_entry_details_screen.dart';
import '../../features/cycle/cycle_history_screen.dart';
import '../../features/cycle/cycle_insights_screen.dart';
import '../../features/cycle/cycle_screen.dart';
import '../../features/cycle/cycle_settings_screen.dart';
import '../../features/cycle/fertility_screen.dart';
import '../../features/cycle/log_period_screen.dart';
import '../../features/cycle/symptoms_screen.dart';
import '../../features/goals/archived_goals_screen.dart';
import '../../features/goals/completed_goals_screen.dart';
import '../../features/goals/create_edit_goal_screen.dart';
import '../../features/goals/data/goals_repository.dart';
import '../../features/goals/domain/goal_templates.dart';
import '../../features/goals/goal_action_plan_screen.dart';
import '../../features/goals/goal_calendar_screen.dart';
import '../../features/goals/goal_categories_screen.dart';
import '../../features/goals/goal_details_screen.dart';
import '../../features/goals/goal_insights_screen.dart';
import '../../features/goals/goal_milestones_screen.dart';
import '../../features/goals/goal_progress_update_screen.dart';
import '../../features/goals/goal_reminders_screen.dart';
import '../../features/goals/goal_templates_screen.dart';
import '../../features/goals/goals_screen.dart';
import '../../features/goals/my_goals_screen.dart';
import '../../features/goals/personal_growth_journal_screen.dart';
import '../../features/goals/vision_board_detail_screen.dart';
import '../../features/goals/vision_boards_screen.dart';
import '../../features/habits/habits_screen.dart';
import '../../features/habits/create_edit_habit_screen.dart';
import '../../features/habits/data/habits_repository.dart';
import '../../features/habits/domain/habit_templates.dart';
import '../../features/habits/habit_calendar_screen.dart';
import '../../features/habits/habit_details_screen.dart';
import '../../features/habits/habit_insights_screen.dart';
import '../../features/habits/habit_reminders_screen.dart';
import '../../features/habits/habit_templates_screen.dart';
import '../../features/habits/my_habits_screen.dart';
import '../../features/habits/routine_builder_screen.dart';
import '../../features/habits/routine_execution_screen.dart';
import '../../features/habits/routines_screen.dart';
import '../../features/health/health_screen.dart';
import '../../features/health/health_overview_screen.dart';
import '../../features/health/blood_pressure_screen.dart';
import '../../features/health/record_bp_screen.dart';
import '../../features/health/risk_assessment_screen.dart';
import '../../features/health/risk_results_screen.dart';
import '../../features/health/risk_assessment_history_screen.dart';
import '../../features/health/health_action_plan_screen.dart';
import '../../features/health/health_education_screen.dart';
import '../../features/health/health_trends_screen.dart';
import '../../features/health/health_reminders_screen.dart';
import '../../features/health/womens_health_screen.dart';
import '../../features/life_pulse/life_pulse_screen.dart';
import '../../features/health/medication_screen.dart';
import '../../features/mental_wellness/breathing_screen.dart';
import '../../features/mental_wellness/crisis_screen.dart';
import '../../features/mental_wellness/data/mental_wellness_repository.dart';
import '../../features/mental_wellness/journal_entry_screen.dart';
import '../../features/mental_wellness/mental_wellness_screen.dart';
import '../../features/nutrition/add_meal_screen.dart';
import '../../features/nutrition/lifestyle_recommendations_screen.dart';
import '../../features/nutrition/nutrition_screen.dart';
import '../../features/planner/create_edit_event_screen.dart';
import '../../features/planner/create_edit_task_screen.dart';
import '../../features/maisha_ai/ai_settings_screen.dart';
import '../../features/notifications/notification_inbox_screen.dart';
import '../../features/notifications/notification_settings_screen.dart';
import '../../features/planner/daily_planning_screen.dart';
import '../../features/planner/data/planner_repository.dart';
import '../../features/planner/events_screen.dart';
import '../../features/planner/planner_calendar_screen.dart';
import '../../features/planner/planner_insights_screen.dart';
import '../../features/planner/planner_reminders_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/planner/my_tasks_screen.dart';
import '../../features/planner/schedule_time_blocks_screen.dart';
import '../../features/planner/weekly_review_screen.dart';
import '../../features/wellness/wellness_screen.dart';
import '../../features/onboarding/language_screen.dart';
import '../../features/onboarding/auth_credentials_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import 'home_shell.dart';

/// Built once at startup with the right starting screen already known
/// (main.dart checks secure storage for a session before calling this), so a
/// returning signed-in user never flashes through onboarding on cold start.
GoRouter buildAppRouter({required String initialLocation}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/onboarding/language', builder: (context, state) => const LanguageScreen()),
      GoRoute(path: '/onboarding/welcome', builder: (context, state) => const WelcomeScreen()),
      GoRoute(
        path: '/onboarding/phone',
        builder: (context, state) {
          final extra = state.extra as Map<String, Object?>?;
          return AuthCredentialsScreen(isSignUp: extra?['isSignUp'] as bool? ?? false);
        },
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeShell()),
      GoRoute(path: '/finance', builder: (context, state) => const FinanceOverviewScreen()),
      GoRoute(path: '/finance/accounts/add', builder: (context, state) => const AddAccountScreen()),
      GoRoute(
        path: '/finance/transactions/add',
        builder: (context, state) {
          final direction = state.uri.queryParameters['direction'] ?? 'expense';
          return AddTransactionScreen(initialDirection: direction);
        },
      ),
      GoRoute(path: '/finance/mpesa-paste', builder: (context, state) => const MpesaPasteScreen()),
      GoRoute(path: '/finance/import', builder: (context, state) => const FinanceImportScreen()),
      GoRoute(path: '/finance/budgets-savings-debts', builder: (context, state) => const BudgetsSavingsDebtsScreen()),
      GoRoute(path: '/finance/bills', builder: (context, state) => const BillsScreen()),
      GoRoute(path: '/finance/debt-payoff', builder: (context, state) => const DebtPayoffScreen()),
      GoRoute(path: '/finance/reports', builder: (context, state) => const ReportsScreen()),
      GoRoute(path: '/habits', builder: (context, state) => const HabitsScreen()),
      GoRoute(path: '/habits/all', builder: (context, state) => const MyHabitsScreen()),
      GoRoute(path: '/habits/calendar', builder: (context, state) => const HabitCalendarScreen()),
      GoRoute(path: '/habits/insights', builder: (context, state) => const HabitInsightsScreen()),
      GoRoute(path: '/habits/templates', builder: (context, state) => const HabitTemplatesScreen()),
      GoRoute(path: '/habits/reminders', builder: (context, state) => const HabitRemindersScreen()),
      GoRoute(
        path: '/habits/add',
        builder: (context, state) => CreateEditHabitScreen(template: state.extra as HabitTemplate?),
      ),
      GoRoute(path: '/habits/routines', builder: (context, state) => const RoutinesScreen()),
      GoRoute(
        path: '/habits/routines/builder',
        builder: (context, state) => RoutineBuilderScreen(existingRoutineId: state.extra as String?),
      ),
      GoRoute(
        path: '/habits/routines/:id/execute',
        builder: (context, state) => RoutineExecutionScreen(routineId: state.pathParameters['id']!, executionId: state.extra as String),
      ),
      GoRoute(
        path: '/habits/:id/edit',
        builder: (context, state) => CreateEditHabitScreen(existingHabit: state.extra as Habit),
      ),
      GoRoute(
        path: '/habits/:id',
        builder: (context, state) => HabitDetailsScreen(habitId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/goals', builder: (context, state) => const GoalsScreen()),
      GoRoute(path: '/goals/all', builder: (context, state) => const MyGoalsScreen()),
      GoRoute(path: '/goals/categories', builder: (context, state) => const GoalCategoriesScreen()),
      GoRoute(path: '/goals/calendar', builder: (context, state) => const GoalCalendarScreen()),
      GoRoute(path: '/goals/insights', builder: (context, state) => const GoalInsightsScreen()),
      GoRoute(path: '/goals/templates', builder: (context, state) => const GoalTemplatesScreen()),
      GoRoute(path: '/goals/completed', builder: (context, state) => const CompletedGoalsScreen()),
      GoRoute(path: '/goals/archived', builder: (context, state) => const ArchivedGoalsScreen()),
      GoRoute(path: '/goals/vision-board', builder: (context, state) => const VisionBoardsScreen()),
      GoRoute(
        path: '/goals/vision-board/:id',
        builder: (context, state) => VisionBoardDetailScreen(boardId: state.pathParameters['id']!, boardName: state.extra as String? ?? ''),
      ),
      GoRoute(
        path: '/goals/journal',
        builder: (context, state) {
          final extra = state.extra as Map<String, Object?>?;
          return PersonalGrowthJournalScreen(goalId: extra?['goalId'] as String?);
        },
      ),
      GoRoute(
        path: '/goals/add',
        builder: (context, state) {
          final extra = state.extra as Map<String, Object?>?;
          return CreateEditGoalScreen(
            template: extra?['template'] as GoalTemplate?,
            initialCategoryId: extra?['categoryId'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/goals/:id/edit',
        builder: (context, state) => CreateEditGoalScreen(existingGoal: state.extra as Goal),
      ),
      GoRoute(
        path: '/goals/:id/milestones',
        builder: (context, state) => GoalMilestonesScreen(goalId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/goals/:id/action-plan',
        builder: (context, state) => GoalActionPlanScreen(goalId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/goals/:id/progress-update',
        builder: (context, state) => GoalProgressUpdateScreen(goal: state.extra as Goal),
      ),
      GoRoute(
        path: '/goals/:id/reminders',
        builder: (context, state) {
          final extra = state.extra as Map<String, Object?>;
          return GoalRemindersScreen(goalId: state.pathParameters['id']!, goalTitle: extra['title'] as String);
        },
      ),
      GoRoute(
        path: '/goals/:id',
        builder: (context, state) => GoalDetailsScreen(goalId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/health', builder: (context, state) => const HealthOverviewScreen()),
      GoRoute(path: '/health/measurements', builder: (context, state) => const HealthScreen()),
      GoRoute(path: '/health/bp', builder: (context, state) => const BloodPressureScreen()),
      GoRoute(path: '/health/bp/record', builder: (context, state) => const RecordBpScreen()),
      GoRoute(path: '/health/risk-assessment', builder: (context, state) => const RiskAssessmentScreen()),
      GoRoute(
        path: '/health/risk-assessment/results',
        builder: (context, state) => RiskResultsScreen(assessmentId: state.extra as String),
      ),
      GoRoute(path: '/health/risk-assessment/history', builder: (context, state) => const RiskAssessmentHistoryScreen()),
      GoRoute(path: '/health/action-plan', builder: (context, state) => const HealthActionPlanScreen()),
      GoRoute(path: '/health/education', builder: (context, state) => const HealthEducationScreen()),
      GoRoute(path: '/health/reminders', builder: (context, state) => const HealthRemindersScreen()),
      GoRoute(path: '/health/womens-health', builder: (context, state) => const WomensHealthScreen()),
      GoRoute(path: '/health/womens-health/cycle', builder: (context, state) => const CycleScreen()),
      GoRoute(path: '/health/trends', builder: (context, state) => const HealthTrendsScreen()),
      GoRoute(path: '/medication', builder: (context, state) => const MedicationScreen()),
      GoRoute(path: '/nutrition', builder: (context, state) => const NutritionScreen()),
      GoRoute(path: '/nutrition/add', builder: (context, state) => const AddMealScreen()),
      GoRoute(path: '/nutrition/lifestyle-recommendations', builder: (context, state) => const LifestyleRecommendationsScreen()),
      GoRoute(path: '/mental-wellness', builder: (context, state) => const MentalWellnessScreen()),
      GoRoute(path: '/mental-wellness/journal/new', builder: (context, state) => const JournalEntryScreen()),
      GoRoute(
        path: '/mental-wellness/journal/:id',
        builder: (context, state) => JournalEntryScreen(existing: state.extra as JournalEntry?),
      ),
      GoRoute(
        path: '/mental-wellness/breathing/:exercise',
        builder: (context, state) => BreathingScreen(exercise: state.pathParameters['exercise']!),
      ),
      GoRoute(path: '/crisis', builder: (context, state) => const CrisisScreen()),
      GoRoute(path: '/life-pulse', builder: (context, state) => const LifePulseScreen()),
      GoRoute(path: '/wellness', builder: (context, state) => const WellnessScreen()),
      GoRoute(path: '/planner', builder: (context, state) => const PlannerScreen()),
      GoRoute(path: '/planner/tasks', builder: (context, state) => const MyTasksScreen()),
      GoRoute(path: '/planner/tasks/add', builder: (context, state) => const CreateEditTaskScreen()),
      GoRoute(
        path: '/planner/tasks/:id/edit',
        builder: (context, state) => CreateEditTaskScreen(existingTask: state.extra as PlannerTask),
      ),
      GoRoute(
        path: '/planner/tasks/:id/reminders',
        builder: (context, state) {
          final extra = state.extra as Map<String, Object?>;
          return PlannerRemindersScreen(entityType: 'task', entityId: state.pathParameters['id']!, title: extra['title'] as String, defaultAt: extra['at'] as DateTime);
        },
      ),
      GoRoute(path: '/planner/events', builder: (context, state) => const EventsScreen()),
      GoRoute(path: '/planner/events/add', builder: (context, state) => const CreateEditEventScreen()),
      GoRoute(path: '/planner/calendar', builder: (context, state) => const PlannerCalendarScreen()),
      GoRoute(path: '/planner/schedule', builder: (context, state) => const ScheduleTimeBlocksScreen()),
      GoRoute(path: '/planner/plan-day', builder: (context, state) => const DailyPlanningScreen()),
      GoRoute(path: '/planner/weekly-review', builder: (context, state) => const WeeklyReviewScreen()),
      GoRoute(path: '/planner/insights', builder: (context, state) => const PlannerInsightsScreen()),
      GoRoute(path: '/maisha-ai/settings', builder: (context, state) => const AiSettingsScreen()),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationInboxScreen()),
      GoRoute(path: '/notifications/settings', builder: (context, state) => const NotificationSettingsScreen()),
      GoRoute(path: '/fitness', builder: (context, state) => const FitnessOverviewScreen()),
      GoRoute(path: '/fitness/assessment', builder: (context, state) => const FitnessAssessmentScreen()),
      GoRoute(path: '/fitness/exercises', builder: (context, state) => const ExerciseLibraryScreen()),
      GoRoute(path: '/fitness/condition-recommendations', builder: (context, state) => const ConditionRecommendationsScreen()),
      GoRoute(
        path: '/fitness/exercises/:id',
        builder: (context, state) => ExerciseDetailsScreen(exerciseId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/fitness/plans', builder: (context, state) => const WorkoutPlansScreen()),
      GoRoute(
        path: '/fitness/plans/builder',
        builder: (context, state) => WorkoutPlanBuilderScreen(existingPlanId: state.extra as String?),
      ),
      GoRoute(
        path: '/fitness/workout/active',
        builder: (context, state) => ActiveWorkoutScreen(sessionId: state.extra as String),
      ),
      GoRoute(
        path: '/fitness/workout/completion',
        builder: (context, state) => WorkoutCompletionScreen(sessionId: state.extra as String),
      ),
      GoRoute(path: '/fitness/history', builder: (context, state) => const WorkoutHistoryScreen()),
      GoRoute(path: '/fitness/reminders', builder: (context, state) => const FitnessRemindersScreen()),
      GoRoute(path: '/shopping', builder: (context, state) => const ShoppingOverviewScreen()),
      GoRoute(path: '/shopping/lists', builder: (context, state) => const ShoppingListsScreen()),
      GoRoute(
        path: '/shopping/lists/:id',
        builder: (context, state) => ShoppingListDetailsScreen(listId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/shopping/scanner', builder: (context, state) => const ProductScannerScreen()),
      GoRoute(
        path: '/shopping/scanner/result/:barcode',
        builder: (context, state) => ProductResultScreen(barcode: state.pathParameters['barcode']!),
      ),
      GoRoute(path: '/shopping/compare', builder: (context, state) => const ProductComparisonScreen()),
      GoRoute(path: '/shopping/history', builder: (context, state) => const ShoppingHistoryScreen()),
      GoRoute(path: '/shopping/settings', builder: (context, state) => const ShoppingSettingsScreen()),
      GoRoute(path: '/cycle', builder: (context, state) => const CycleScreen()),
      GoRoute(path: '/cycle/check-in', builder: (context, state) => CycleDailyDetailsScreen()),
      GoRoute(
        path: '/cycle/log',
        builder: (context, state) {
          final extra = state.extra as Map<String, Object?>?;
          return LogPeriodScreen(
            existingLogId: extra?['id'] as String?,
            existingStart: extra?['start'] as DateTime?,
            existingEnd: extra?['end'] as DateTime?,
            existingNotes: extra?['notes'] as String?,
          );
        },
      ),
      GoRoute(path: '/cycle/calendar', builder: (context, state) => const CycleCalendarScreen()),
      GoRoute(
        path: '/cycle/day',
        builder: (context, state) => CycleDailyDetailsScreen(date: state.extra as DateTime?),
      ),
      GoRoute(
        path: '/cycle/symptoms',
        builder: (context, state) => SymptomsScreen(date: state.extra as DateTime?),
      ),
      GoRoute(path: '/cycle/fertility', builder: (context, state) => const FertilityScreen()),
      GoRoute(path: '/cycle/insights', builder: (context, state) => const CycleInsightsScreen()),
      GoRoute(path: '/cycle/history', builder: (context, state) => const CycleHistoryScreen()),
      GoRoute(
        path: '/cycle/history/:id',
        builder: (context, state) => CycleEntryDetailsScreen(cycleLogId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/cycle/settings', builder: (context, state) => const CycleSettingsScreen()),
      GoRoute(path: '/cycle/education', builder: (context, state) => const CycleEducationScreen()),
    ],
  );
}
