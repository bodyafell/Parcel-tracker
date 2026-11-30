import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthRepository {
  static const passwordResetResendCooldown = Duration(seconds: 60);
  static DateTime? _lastPasswordResetEmailSentAt;

  AuthRepository({FirebaseAuth? auth, FirebaseAnalytics? analytics})
    : _auth = auth ?? FirebaseAuth.instance,
      _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAuth _auth;
  final FirebaseAnalytics _analytics;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Stream<User?> get userChanges => _auth.userChanges();

  Duration get passwordResetCooldownRemaining {
    final lastSent = _lastPasswordResetEmailSentAt;
    if (lastSent == null) return Duration.zero;
    final remaining =
        passwordResetResendCooldown - DateTime.now().difference(lastSent);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get hasSentPasswordResetEmail => _lastPasswordResetEmailSentAt != null;

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
    await _recordAnalytics(() => _analytics.logSignUp(signUpMethod: 'email'));
  }

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _recordAnalytics(() => _analytics.logLogin(loginMethod: 'email'));
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
    _lastPasswordResetEmailSentAt = DateTime.now();
    await _recordAnalytics(
      () => _analytics.logEvent(name: 'password_reset_email_sent'),
    );
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Увійдіть у свій акаунт, щоб змінити пароль.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    try {
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'wrong-password' ||
          error.code == 'invalid-credential') {
        throw FirebaseAuthException(
          code: 'invalid-current-password',
          message: 'Поточний пароль неправильний.',
        );
      }
      rethrow;
    }
    await user.updatePassword(newPassword);
    await _recordAnalytics(() => _analytics.logEvent(name: 'password_changed'));
  }

  Future<void> updateProfile({
    required String displayName,
    required String photoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Увійдіть у свій акаунт, щоб змінити профіль.',
      );
    }

    await user.updateDisplayName(displayName.trim());
    await user.updatePhotoURL(photoUrl.trim().isEmpty ? null : photoUrl.trim());
    await user.reload();
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _recordAnalytics(() => _analytics.logEvent(name: 'user_signed_out'));
  }

  Future<void> _recordAnalytics(Future<void> Function() record) async {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await record();
    } on FirebaseException catch (error, stackTrace) {
      debugPrint('Firebase Analytics event failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static String userMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'Ця електронна адреса вже зареєстрована.';
        case 'invalid-email':
          return 'Введіть коректну електронну адресу.';
        case 'weak-password':
          return 'Пароль має містити щонайменше 6 символів.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Неправильна електронна адреса або пароль.';
        case 'user-disabled':
          return 'Цей обліковий запис вимкнено.';
        case 'too-many-requests':
          return 'Забагато спроб. Спробуйте пізніше.';
        case 'network-request-failed':
          return 'Немає з’єднання з мережею. Перевірте інтернет.';
        case 'requires-recent-login':
          return 'Для зміни пароля потрібно вийти й увійти знову.';
        case 'invalid-current-password':
          return error.message ?? 'Поточний пароль неправильний.';
        case 'no-current-user':
          return error.message ?? 'Користувача не авторизовано.';
        case 'operation-not-allowed':
          return 'У Firebase Console не ввімкнено цей спосіб входу.';
      }
    }
    if (error is FirebaseException && error.plugin == 'firebase_analytics') {
      return 'Не вдалося надіслати аналітичну подію.';
    }
    debugPrint('Authentication operation failed: $error');
    return 'Не вдалося виконати операцію. Спробуйте ще раз.';
  }
}
