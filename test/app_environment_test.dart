import 'package:flutter_application_1/core/app_environment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('development and production expose distinct labels', () {
    expect(AppEnvironment.development.appTitle, 'DePosylka DEV');
    expect(AppEnvironment.development.enableLogging, isTrue);
    expect(AppEnvironment.production.appTitle, 'DePosylka');
  });
}
