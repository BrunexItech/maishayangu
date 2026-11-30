import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/design_system/theme.dart';
import 'app/localization/app_localizations.dart';
import 'app/navigation/app_router.dart';
import 'app/state/app_preferences.dart';
import 'core/auth/auth_providers.dart';

Future<void> main() async {
  // Required before any platform-channel call (FlutterSecureStorage below
  // goes through one) — without this, release builds crash on launch with
  // "Null check operator used on a null value" in ServicesBinding.instance,
  // which shows as a black screen that never recovers since nothing is
  // listening for the error. Debug runs can mask this because tooling
  // sometimes initializes the binding earlier.
  WidgetsFlutterBinding.ensureInitialized();

  final container = ProviderContainer();
  // Checked once, before the first frame, so a returning signed-in user
  // never flashes through onboarding on cold start (§4.1: sessions persist).
  final signedIn = await container.read(authRepositoryProvider).isSignedIn();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: MaishaYanguApp(initialLocation: signedIn ? '/home' : '/onboarding/welcome'),
    ),
  );
}

class MaishaYanguApp extends ConsumerStatefulWidget {
  const MaishaYanguApp({super.key, this.initialLocation = '/onboarding/welcome'});

  final String initialLocation;

  @override
  ConsumerState<MaishaYanguApp> createState() => _MaishaYanguAppState();
}

class _MaishaYanguAppState extends ConsumerState<MaishaYanguApp> {
  // Built once per app launch, not per rebuild — recreating the GoRouter on
  // every rebuild (e.g. when the locale changes) would reset navigation state.
  late final router = buildAppRouter(initialLocation: widget.initialLocation);

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'Maisha Yangu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Always light, regardless of the phone's system setting — simpler
      // and more reliable than maintaining a second, fully dark-aware
      // palette across every screen; avoids the whack-a-mole of dark-mode
      // text/background contrast bugs that kept surfacing per-screen.
      themeMode: ThemeMode.light,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
    );
  }
}
