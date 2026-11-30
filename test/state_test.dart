import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/models/parcel.dart';
import 'package:flutter_application_1/repositores/parcel_repository.dart';
import 'package:flutter_application_1/repositores/settings_repository.dart';
import 'package:flutter_application_1/state/auth_model.dart';
import 'package:flutter_application_1/state/parcel_model.dart';
import 'package:flutter_application_1/state/profile_model.dart';
import 'package:flutter_application_1/state/settings_model.dart';

import 'support/fake_auth_repository.dart';

class RetryRepository extends ParcelRepository {
  bool fail = true;
  @override
  Future<List<Parcel>> load() async {
    if (fail) throw StateError('Offline');
    return super.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('CRUD keeps details, filters, search and counters consistent', () async {
    final model = ParcelModel(ParcelRepository());
    addTearDown(model.dispose);
    await model.load();
    expect(model.count(null), 3);
    expect(
      await model.save(
        title: 'Книга',
        trackingNumber: ' book12345 ',
        carrier: Carrier.meest,
        status: ParcelStatus.inTransit,
        destination: 'Львів',
      ),
      isTrue,
    );
    final created = model.items.singleWhere((p) => p.title == 'Книга');
    expect(created.trackingNumber, 'BOOK12345');
    expect(model.count(ParcelStatus.inTransit), 2);
    model.setQuery('book');
    expect(model.visible.single.id, created.id);
    model.setFilter(ParcelStatus.arrived);
    expect(model.visible, isEmpty);
    model.setFilter(null);
    model.setQuery('');
    model.setSort(ParcelSort.newest);
    expect(model.visible.first.id, created.id);
    expect(
      await model.save(
        id: created.id,
        title: 'Нова назва',
        trackingNumber: 'BOOK12345',
        carrier: Carrier.meest,
        status: ParcelStatus.delivered,
        destination: 'Київ',
      ),
      isTrue,
    );
    expect(model.byId(created.id)!.destination, 'Київ');
    expect(model.byId(created.id)!.createdAt, created.createdAt);
    expect(model.count(ParcelStatus.delivered), 2);
    expect(await model.delete(created.id), isTrue);
    expect(model.byId(created.id), isNull);
    expect(model.count(null), 3);
  });

  test(
    'duplicate and invalid tracking numbers do not change the list',
    () async {
      final model = ParcelModel(ParcelRepository());
      addTearDown(model.dispose);
      await model.load();
      for (final tracking in ['20450098342751', 'bad']) {
        expect(
          await model.save(
            title: 'Дублікат',
            trackingNumber: tracking,
            carrier: Carrier.novaPoshta,
            status: ParcelStatus.inTransit,
            destination: '',
          ),
          isFalse,
        );
        expect(model.error, isNotNull);
        expect(model.items.length, 3);
        expect(model.isBusy, isFalse);
      }
    },
  );

  test('loading error can be retried without replacing the model', () async {
    final repository = RetryRepository();
    final model = ParcelModel(repository);
    addTearDown(model.dispose);
    expect(await model.load(), isFalse);
    expect(model.error, isNotNull);
    repository.fail = false;
    expect(await model.load(), isTrue);
    expect(model.error, isNull);
    expect(model.items.length, 3);
  });

  test(
    'authentication publishes a completed registration and exposes failures',
    () async {
      final repository = FakeAuthRepository();
      final auth = AuthModel(repository);
      addTearDown(repository.close);
      addTearDown(auth.dispose);
      await Future<void>.delayed(Duration.zero);
      repository.signUpGate = Completer<void>();
      final pending = auth.signUp(
        'Нове ім’я',
        'new@example.com',
        'password123',
      );
      await Future<void>.delayed(Duration.zero);
      expect(auth.isBusy, isTrue);
      expect(auth.user, isNull);
      repository.signUpGate!.complete();
      expect(await pending, isTrue);
      expect(auth.user!.displayName, 'Нове ім’я');
      expect(await auth.signOut(), isTrue);
      repository.failSignIn = true;
      expect(await auth.signIn('new@example.com', 'bad'), isFalse);
      expect(auth.user, isNull);
      expect(auth.error, contains('Неправильна'));
      expect(auth.isBusy, isFalse);
    },
  );

  test(
    'profile updates shared user data and preserves it after a failure',
    () async {
      final repository = FakeAuthRepository(user: FakeUser());
      final profile = ProfileModel(repository);
      addTearDown(repository.close);
      addTearDown(profile.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(await profile.update(name: 'Олена Коваль', photoUrl: ''), isTrue);
      expect(profile.initials, 'ОК');
      repository.failProfile = true;
      expect(await profile.update(name: 'Не збережено', photoUrl: ''), isFalse);
      expect(profile.displayName, 'Олена Коваль');
      expect(profile.error, contains('мережею'));
    },
  );

  test('reset cooldown prevents another repository request', () async {
    final repository = FakeAuthRepository();
    final auth = AuthModel(repository);
    addTearDown(repository.close);
    addTearDown(auth.dispose);
    expect(await auth.resetPassword('user@example.com'), isTrue);
    expect(await auth.resetPassword('user@example.com'), isFalse);
    expect(repository.resetCalls, 1);
  });

  test('theme is restored from local storage by a new model', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final settings = SettingsModel(SettingsRepository(preferences));
    addTearDown(settings.dispose);
    expect(settings.isDark, isFalse);
    expect(await settings.setDark(true), isTrue);
    final restored = SettingsModel(
      SettingsRepository(await SharedPreferences.getInstance()),
    );
    addTearDown(restored.dispose);
    expect(restored.isDark, isTrue);
  });
}
