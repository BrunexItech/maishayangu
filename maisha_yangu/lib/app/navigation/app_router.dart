import 'package:go_router/go_router.dart';
import '../../features/onboarding/language_screen.dart';
import '../../features/onboarding/welcome_screen.dart';
import 'home_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/onboarding/language',
  routes: [
    GoRoute(
      path: '/onboarding/language',
      builder: (context, state) => const LanguageScreen(),
    ),
    GoRoute(
      path: '/onboarding/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeShell(),
    ),
  ],
);
