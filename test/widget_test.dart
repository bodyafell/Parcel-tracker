import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/repositores/parcel_repository.dart';
import 'package:flutter_application_1/repositores/branch_repository.dart';
import 'package:flutter_application_1/repositores/settings_repository.dart';
import 'package:flutter_application_1/screens/home/add_parcel_sheet.dart';

import 'support/fake_auth_repository.dart';

Future<void> startApp(
  WidgetTester tester,
  FakeAuthRepository repository, {
  bool dark = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(repository.close);
  SharedPreferences.setMockInitialValues({'dark_theme': dark});
  final settings = SettingsRepository(await SharedPreferences.getInstance());
  await tester.pumpWidget(
    DePosylkaApp(
      authRepository: repository,
      settingsRepository: settings,
      parcelRepositoryFactory: (_) => ParcelRepository(),
      branchRepositoryFactory: (_) => BranchRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'login validates fields, shows loading and recovers from an error',
    (tester) async {
      final repository = FakeAuthRepository()..failSignIn = true;
      await startApp(tester, repository);
      expect(find.text('ДеПосилка'), findsOneWidget);
      await press(tester, find.text('Увійти'));
      expect(find.text('Введіть електронну адресу.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'student@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      repository.signInGate = Completer<void>();
      await tester.tap(find.text('Увійти'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      repository.signInGate!.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Неправильна електронна'), findsOneWidget);
      repository.failSignIn = false;
      await press(tester, find.text('Увійти'));
      expect(find.text('Мої відправлення'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'registration finishes the profile and removes the registration route',
    (tester) async {
      await startApp(tester, FakeAuthRepository());
      await press(tester, find.text('Створити акаунт'));
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Олена Коваль');
      await tester.enterText(fields.at(1), 'olena@example.com');
      await tester.enterText(fields.at(2), 'password123');
      await tester.enterText(fields.at(3), 'password123');
      await press(tester, find.byType(CheckboxListTile));
      await press(tester, find.text('Зареєструватися'));
      expect(find.text('Мої відправлення'), findsOneWidget);
      expect(find.text('Реєстрація'), findsNothing);
      await press(tester, find.text('Профіль'));
      expect(find.text('Олена Коваль'), findsOneWidget);
      await press(tester, find.text('Вийти з акаунта'));
      expect(find.text('ДеПосилка'), findsOneWidget);
      expect(find.text('Мої відправлення'), findsNothing);
    },
  );

  testWidgets('parcel creation, edit, search and delete work across routes', (
    tester,
  ) async {
    await startApp(tester, FakeAuthRepository(user: FakeUser()));
    await press(tester, find.byTooltip('Додати відправлення'));
    final fields = find.descendant(
      of: find.byType(AddParcelSheet),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), 'BOOK12345');
    await tester.enterText(fields.at(1), 'Моя книга');
    await tester.enterText(fields.at(2), 'Львів, відділення №1');
    await press(tester, find.text('Зберегти відправлення'));
    expect(find.text('Усі (4)'), findsOneWidget);
    await press(tester, find.text('Моя книга'));
    expect(find.text('Львів, відділення №1'), findsOneWidget);
    await press(tester, find.text('Редагувати'));
    await tester.enterText(fields.at(1), 'Книга з Flutter');
    await press(tester, find.text('Зберегти відправлення'));
    expect(find.text('Книга з Flutter'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 700));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'BOOK12345');
    await tester.pumpAndSettle();
    expect(find.text('Книга з Flutter'), findsOneWidget);
    expect(find.text('Подарунок для мами'), findsNothing);
    await press(tester, find.text('Книга з Flutter'));
    await press(tester, find.text('Видалити'));
    await press(tester, find.widgetWithText(TextButton, 'Скасувати'));
    expect(find.text('Книга з Flutter'), findsOneWidget);
    await press(tester, find.text('Видалити'));
    await press(tester, find.widgetWithText(TextButton, 'Видалити'));
    expect(find.text('Усі (3)'), findsOneWidget);
    expect(find.text('За цим запитом відправлень немає'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('branches, profile updates and theme share application state', (
    tester,
  ) async {
    await startApp(tester, FakeAuthRepository(user: FakeUser()));
    await press(tester, find.text('Відділення'));
    await tester.enterText(find.byType(TextField).first, 'Львів');
    await tester.pumpAndSettle();
    expect(find.text('Львів, Відділення 79000'), findsOneWidget);
    expect(find.text('Київ, Відділення №12'), findsNothing);
    await press(tester, find.text('Львів, Відділення 79000'));
    expect(find.text('Графік роботи'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await press(tester, find.text('Профіль'));
    await press(tester, find.text('Редагувати профіль'));
    await tester.enterText(find.byType(TextFormField).at(0), 'Нове Ім’я');
    await press(tester, find.widgetWithText(TextButton, 'Зберегти'));
    expect(find.text('Нове Ім’я'), findsOneWidget);
    await press(tester, find.byType(SwitchListTile));
    final context = tester.element(find.byType(SwitchListTile));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(
      (await SharedPreferences.getInstance()).getBool('dark_theme'),
      isTrue,
    );
    await press(tester, find.text('Посилки'));
    expect(find.text('НІ'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Мої відправлення'))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reset screen keeps its resend cooldown when reopened', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await startApp(tester, repository);
    await press(tester, find.text('Забули пароль?'));
    await tester.enterText(
      find.byType(TextFormField).first,
      'student@example.com',
    );
    await press(tester, find.text('Надіслати лист'));
    expect(find.textContaining('Повторно надіслати через'), findsOneWidget);
    expect(repository.resetCalls, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await press(tester, find.text('Забули пароль?'));
    expect(find.textContaining('Повторно надіслати через'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
