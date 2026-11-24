import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/design_system/theme.dart';
import 'app/localization/app_localizations.dart';
import 'app/navigation/app_router.dart';
import 'app/state/app_preferences.dart';
import 'core/auth/auth_providers.dart';

Future<void> main() async {
  final container = ProviderContainer();
  // Checked once, before the first frame, so a returning signed-in user
  // never flashes through onboarding on cold start (§4.1: sessions persist).
  final signedIn = await container.read(authRepositoryProvider).isSignedIn();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: MaishaYanguApp(initialLocation: signedIn ? '/home' : '/onboarding/language'),
    ),
  );
}

class MaishaYanguApp extends ConsumerStatefulWidget {
  const MaishaYanguApp({super.key, this.initialLocation = '/onboarding/language'});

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
      darkTheme: AppTheme.dark(),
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
