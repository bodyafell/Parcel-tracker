enum AppEnvironment {
  development,
  production;

  static AppEnvironment get fromEnvironment {
    const environment = String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'production',
    );
    return environment == 'development'
        ? AppEnvironment.development
        : AppEnvironment.production;
  }

  bool get isDevelopment => this == AppEnvironment.development;

  String get label => isDevelopment ? 'Development' : 'Production';

  String get appTitle => isDevelopment ? 'DePosylka DEV' : 'DePosylka';

  String get shortTitle => isDevelopment ? 'DEV' : '';

  bool get enableLogging =>
      isDevelopment ||
      const bool.fromEnvironment('ENABLE_LOGGING', defaultValue: false);
}
