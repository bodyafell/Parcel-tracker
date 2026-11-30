import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_theme.dart';
import 'firebase_options.dart';
import 'repositores/auth_repository.dart';
import 'repositores/branch_repository.dart';
import 'repositores/parcel_repository.dart';
import 'repositores/settings_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_shell.dart';
import 'state/auth_model.dart';
import 'state/branch_model.dart';
import 'state/parcel_model.dart';
import 'state/profile_model.dart';
import 'state/settings_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Запустіть застосунок на Android або у браузері.'),
          ),
        ),
      ),
    );
    return;
  }
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (!kIsWeb) {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        unawaited(
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
        );
        return true;
      };
    }
    final preferences = await SharedPreferences.getInstance();
    runApp(
      DePosylkaApp(
        authRepository: AuthRepository(),
        settingsRepository: SettingsRepository(preferences),
        enableAnalytics: true,
      ),
    );
  } catch (error) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Не вдалося запустити застосунок. Перевірте інтернет і спробуйте ще раз.\n'
                '${AuthRepository.userMessage(error)}',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Repositories are injected so widget tests do not need a live Firebase project.
class DePosylkaApp extends StatelessWidget {
  const DePosylkaApp({
    super.key,
    required this.authRepository,
    required this.settingsRepository,
    this.enableAnalytics = false,
  });
  final AuthRepository authRepository;
  final SettingsRepository settingsRepository;
  final bool enableAnalytics;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider<AuthRepository>.value(value: authRepository),
      ChangeNotifierProvider(create: (_) => AuthModel(authRepository)),
      ChangeNotifierProvider(create: (_) => ProfileModel(authRepository)),
      ChangeNotifierProvider(create: (_) => SettingsModel(settingsRepository)),
    ],
    child: Consumer<AuthModel>(
      builder: (context, auth, _) {
        // Changing accounts recreates the Navigator and all session data together.
        return MultiProvider(
          key: ValueKey(auth.user?.uid),
          providers: [
            ChangeNotifierProvider(
              create: (_) => ParcelModel(ParcelRepository())..load(),
            ),
            ChangeNotifierProvider(
              create: (_) => BranchModel(BranchRepository())..load(),
            ),
          ],
          child: _Application(enableAnalytics: enableAnalytics),
        );
      },
    ),
  );
}

class _Application extends StatelessWidget {
  const _Application({required this.enableAnalytics});
  final bool enableAnalytics;
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final auth = context.watch<AuthModel>();
    return MaterialApp(
      title: 'ДеПосилка',
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: settings.isDark ? ThemeMode.dark : ThemeMode.light,
      navigatorObservers: enableAnalytics
          ? [FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance)]
          : [],
      home: auth.isInitializing
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : auth.sessionError != null
          ? Scaffold(body: Center(child: Text(auth.sessionError!)))
          : auth.user == null
          ? const LoginScreen()
          : const MainShell(),
    );
  }
}
