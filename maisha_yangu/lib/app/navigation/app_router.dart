import 'package:go_router/go_router.dart';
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
          return OtpVerifyScreen(phone: extra['phone'] as String, dateOfBirth: extra['dateOfBirth'] as DateTime);
        },
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeShell()),
    ],
  );
}
