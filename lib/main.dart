import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_theme.dart';
import 'core/app_environment.dart';
import 'firebase_options.dart';
import 'repositores/auth_repository.dart';
import 'repositores/branch_repository.dart';
import 'repositores/parcel_repository.dart';
import 'repositores/profile_photo_repository.dart';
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
    // Keep a local Firestore cache and queue writes while the device is offline.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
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
        profilePhotoRepository: ProfilePhotoRepository(),
        enableAnalytics: true,
        environment: AppEnvironment.fromEnvironment,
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
    this.parcelRepositoryFactory,
    this.branchRepositoryFactory,
    this.profilePhotoRepository,
    this.enableAnalytics = false,
    this.environment = AppEnvironment.production,
  });
  final AuthRepository authRepository;
  final SettingsRepository settingsRepository;
  final ParcelRepository Function(String userId)? parcelRepositoryFactory;
  final BranchRepository Function(String userId)? branchRepositoryFactory;
  final ProfilePhotoRepository? profilePhotoRepository;
  final bool enableAnalytics;
  final AppEnvironment environment;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider<AuthRepository>.value(value: authRepository),
      ChangeNotifierProvider(create: (_) => AuthModel(authRepository)),
      ChangeNotifierProvider(
        create: (_) => ProfileModel(
          authRepository,
          photoRepository: profilePhotoRepository,
        ),
      ),
      ChangeNotifierProvider(create: (_) => SettingsModel(settingsRepository)),
    ],
    child: Consumer<AuthModel>(
      builder: (context, auth, _) {
        // Changing accounts recreates the Navigator and all session data together.
        return MultiProvider(
          key: ValueKey(auth.user?.uid),
          providers: [
            ChangeNotifierProvider(
              create: (_) => ParcelModel(
                parcelRepositoryFactory?.call(auth.user!.uid) ??
                    ParcelRepository.firestore(userId: auth.user!.uid),
              )..load(),
            ),
            ChangeNotifierProvider(
              create: (_) => BranchModel(
                branchRepositoryFactory?.call(auth.user!.uid) ??
                    BranchRepository.firestore(userId: auth.user!.uid),
              )..load(),
            ),
          ],
          child: _Application(
            enableAnalytics: enableAnalytics,
            environment: environment,
          ),
        );
      },
    ),
  );
}

class _Application extends StatelessWidget {
  const _Application({
    required this.enableAnalytics,
    required this.environment,
  });
  final bool enableAnalytics;
  final AppEnvironment environment;
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final auth = context.watch<AuthModel>();
    return MaterialApp(
      title: environment.appTitle,
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: settings.isDark ? ThemeMode.dark : ThemeMode.light,
      navigatorObservers: enableAnalytics
          ? [FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance)]
          : [],
      home: environment.isDevelopment
          ? Column(
              children: [
                const SizedBox(width: double.infinity),
                Container(
                  width: double.infinity,
                  color: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: const Text(
                    'DEVELOPMENT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(child: _buildHome(auth)),
              ],
            )
          : _buildHome(auth),
    );
  }

  Widget _buildHome(AuthModel auth) {
    if (auth.isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (auth.sessionError != null) {
      return Scaffold(body: Center(child: Text(auth.sessionError!)));
    }
    if (auth.user == null) {
      return const LoginScreen();
    }
    return const MainShell();
  }
}
