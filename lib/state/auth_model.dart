import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../repositores/auth_repository.dart';
import 'operation_model.dart';

class AuthModel extends OperationModel {
  AuthModel(this._repository) {
    _subscription = _repository.userChanges.listen(
      (user) {
        // Publish sign-up only after the repository also updates the name.
        if (!_changingSession) {
          this.user = user;
          isInitializing = false;
          sessionError = null;
          changed();
        }
      },
      onError: (Object exception) {
        isInitializing = false;
        sessionError = AuthRepository.userMessage(exception);
        changed();
      },
    );
  }
  final AuthRepository _repository;
  late final StreamSubscription<User?> _subscription;
  User? user;
  bool isInitializing = true;
  String? sessionError;
  bool _changingSession = false;

  Future<bool> _authenticate(Future<void> Function() action) async {
    if (isBusy) return false;
    _changingSession = true;
    final success = await execute(action);
    user = _repository.currentUser;
    isInitializing = false;
    sessionError = null;
    _changingSession = false;
    changed();
    return success;
  }

  Future<bool> signIn(String email, String password) =>
      _authenticate(() => _repository.signIn(email: email, password: password));
  Future<bool> signUp(String name, String email, String password) =>
      _authenticate(
        () => _repository.signUp(
          email: email,
          password: password,
          displayName: name,
        ),
      );
  Future<bool> signOut() => _authenticate(_repository.signOut);
  Future<bool> resetPassword(String email) => execute(() async {
    if (_repository.passwordResetCooldownRemaining > Duration.zero) {
      throw const ValidationException('Зачекайте перед повторним надсиланням.');
    }
    await _repository.sendPasswordResetEmail(email: email);
  });
  Duration get resetCooldown => _repository.passwordResetCooldownRemaining;
  bool get hasSentResetEmail => _repository.hasSentPasswordResetEmail;
  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
