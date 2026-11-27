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
import '../../features/cycle/cycle_screen.dart';
import '../../features/goals/goals_screen.dart';
import '../../features/habits/habits_screen.dart';
import '../../features/health/health_screen.dart';
import '../../features/life_pulse/life_pulse_screen.dart';
import '../../features/health/medication_screen.dart';
import '../../features/mental_wellness/breathing_screen.dart';
import '../../features/mental_wellness/crisis_screen.dart';
import '../../features/mental_wellness/data/mental_wellness_repository.dart';
import '../../features/mental_wellness/journal_entry_screen.dart';
import '../../features/mental_wellness/mental_wellness_screen.dart';
import '../../features/nutrition/add_meal_screen.dart';
import '../../features/nutrition/nutrition_screen.dart';
import '../../features/planner/planner_screen.dart';
import '../../features/wellness/wellness_screen.dart';
import '../../features/onboarding/language_screen.dart';
import '../../features/onboarding/otp_verify_screen.dart';
import '../../features/onboarding/phone_entry_screen.dart';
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
      GoRoute(path: '/onboarding/phone', builder: (context, state) => const PhoneEntryScreen()),
      GoRoute(
        path: '/onboarding/otp',
        builder: (context, state) {
          final extra = state.extra as Map<String, Object?>;
          return OtpVerifyScreen(
            phone: extra['phone'] as String,
            dateOfBirth: extra['dateOfBirth'] as DateTime,
            devOtp: extra['devOtp'] as String?,
          );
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
      GoRoute(path: '/goals', builder: (context, state) => const GoalsScreen()),
      GoRoute(path: '/health', builder: (context, state) => const HealthScreen()),
      GoRoute(path: '/medication', builder: (context, state) => const MedicationScreen()),
      GoRoute(path: '/nutrition', builder: (context, state) => const NutritionScreen()),
      GoRoute(path: '/nutrition/add', builder: (context, state) => const AddMealScreen()),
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
      GoRoute(path: '/cycle', builder: (context, state) => const CycleScreen()),
    ],
  );
}
