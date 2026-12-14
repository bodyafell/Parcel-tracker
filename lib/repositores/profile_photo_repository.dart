import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

/// Keeps a small, compressed avatar in the user's Firestore document.
class ProfilePhotoRepository {
  ProfilePhotoRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  static const maxPhotoBytes = 400 * 1024;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _profile(String userId) =>
      _firestore.collection('users').doc(userId);

  Future<Uint8List?> load(String userId) async {
    final snapshot = await _profile(userId).get();
    final bytes = snapshot.data()?['photoBytes'];
    return bytes is Blob ? bytes.bytes : null;
  }

  Future<Uint8List> save({required String userId, required XFile photo}) async {
    final bytes = await photo.readAsBytes();
    if (bytes.lengthInBytes > maxPhotoBytes) {
      throw const PhotoTooLargeException();
    }
    await _profile(userId).set({
      'photoBytes': Blob(bytes),
      'photoUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return bytes;
  }
}

class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();

  String get message => 'Фото після стиснення має бути меншим за 400 КБ.';

  @override
  String toString() => message;
}
