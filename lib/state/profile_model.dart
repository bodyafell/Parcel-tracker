import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../repositores/auth_repository.dart';
import '../repositores/profile_photo_repository.dart';
import 'operation_model.dart';

class ProfileModel extends OperationModel {
  ProfileModel(this._repository, {ProfilePhotoRepository? photoRepository})
    : _photoRepository = photoRepository,
      user = _repository.currentUser {
    if (user != null && _photoRepository != null) {
      unawaited(_loadPhoto(user));
    }
    _subscription = _repository.userChanges.listen(
      (value) {
        user = value;
        photoBytes = null;
        if (_photoRepository != null) unawaited(_loadPhoto(value));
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
  final ProfilePhotoRepository? _photoRepository;
  late final StreamSubscription<User?> _subscription;
  User? user;
  Uint8List? photoBytes;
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
          throw const ValidationException("Введіть ім'я та прізвище.");
        }
        await _repository.updateProfile(displayName: name, photoUrl: photoUrl);
        user = _repository.currentUser;
      });

  Future<bool> updateWithPhoto({required String name, XFile? photo}) =>
      execute(() async {
        if (name.trim().isEmpty) {
          throw const ValidationException("Введіть ім'я та прізвище.");
        }
        final currentUser = _repository.currentUser;
        if (currentUser == null) {
          throw StateError('Спочатку увійдіть у свій акаунт.');
        }
        if (photo != null) {
          final photoRepository = _photoRepository;
          if (photoRepository == null) {
            throw StateError('Сховище фото профілю не налаштоване.');
          }
          try {
            photoBytes = await photoRepository.save(
              userId: currentUser.uid,
              photo: photo,
            );
          } on PhotoTooLargeException catch (exception) {
            throw ValidationException(exception.message);
          }
        }
        await _repository.updateProfile(
          displayName: name,
          photoUrl: user?.photoURL ?? '',
        );
        user = _repository.currentUser;
      });

  Future<void> _loadPhoto(User? account) async {
    if (account == null) {
      photoBytes = null;
      return;
    }
    try {
      final bytes = await _photoRepository!.load(account.uid);
      if (user?.uid == account.uid) {
        photoBytes = bytes;
        changed();
      }
    } catch (exception) {
      error = AuthRepository.userMessage(exception);
      changed();
    }
  }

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
