import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../repositores/auth_repository.dart';
import 'operation_model.dart';

class ProfileModel extends OperationModel {
  ProfileModel(this._repository) : user = _repository.currentUser {
    _subscription = _repository.userChanges.listen(
      (value) {
        user = value;
        isLoading = false;
        changed();
      },
      onError: (Object exception) {
        error = AuthRepository.userMessage(exception);
        isLoading = false;
        changed();
      },
    );
  }
  final AuthRepository _repository;
  late final StreamSubscription<User?> _subscription;
  User? user;
  bool isLoading = true;
  String get displayName => user?.displayName?.trim().isNotEmpty == true
      ? user!.displayName!
      : (user?.email?.split('@').first ?? 'Користувач');
  String get initials => displayName
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((part) => part.isEmpty ? '' : part[0])
      .join();
  Future<bool> update({required String name, required String photoUrl}) =>
      execute(() async {
        if (name.trim().isEmpty) {
          throw const ValidationException('Введіть ім’я та прізвище.');
        }
        await _repository.updateProfile(displayName: name, photoUrl: photoUrl);
        user = _repository.currentUser;
      });
  Future<bool> changePassword(String currentPassword, String newPassword) =>
      execute(
        () => _repository.updatePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        ),
      );
  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
