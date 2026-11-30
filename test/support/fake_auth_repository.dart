import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_1/repositores/auth_repository.dart';

class FakeUser implements User {
  FakeUser({
    this.uid = 'student',
    this.email = 'student@example.com',
    this.displayName = 'Богдан Федорів',
  });
  @override
  final String uid;
  @override
  final String? email;
  @override
  String? displayName;
  @override
  String? photoURL;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({User? user}) : currentUser = user;
  final _changes = StreamController<User?>.broadcast();
  @override
  User? currentUser;
  Completer<void>? signInGate;
  Completer<void>? signUpGate;
  bool failSignIn = false;
  bool failProfile = false;
  int resetCalls = 0;
  Duration cooldown = Duration.zero;
  @override
  Stream<User?> get userChanges async* {
    yield currentUser;
    yield* _changes.stream;
  }

  @override
  Stream<User?> get authStateChanges => userChanges;
  @override
  Duration get passwordResetCooldownRemaining => cooldown;
  @override
  bool get hasSentPasswordResetEmail => resetCalls > 0;

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (signInGate != null) await signInGate!.future;
    if (failSignIn) throw FirebaseAuthException(code: 'invalid-credential');
    currentUser = FakeUser(email: email.trim());
    _changes.add(currentUser);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    currentUser = FakeUser(email: email.trim(), displayName: null);
    _changes.add(currentUser);
    if (signUpGate != null) await signUpGate!.future;
    (currentUser as FakeUser).displayName = displayName.trim();
    _changes.add(currentUser);
  }

  @override
  Future<void> signOut() async {
    currentUser = null;
    _changes.add(null);
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    resetCalls++;
    cooldown = const Duration(seconds: 60);
  }

  @override
  Future<void> updateProfile({
    required String displayName,
    required String photoUrl,
  }) async {
    if (failProfile) {
      throw FirebaseAuthException(code: 'network-request-failed');
    }
    final user = currentUser as FakeUser;
    user.displayName = displayName.trim();
    user.photoURL = photoUrl.isEmpty ? null : photoUrl;
    _changes.add(user);
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword != 'password123') {
      throw FirebaseAuthException(code: 'invalid-current-password');
    }
  }

  Future<void> close() => _changes.close();
}
