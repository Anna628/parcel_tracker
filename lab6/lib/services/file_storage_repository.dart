import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

/// Контракт хмарного файлового сховища.
abstract interface class FileStorageRepository {
  /// Завантажує локальний файл і повертає публічне посилання (download URL).
  /// [onProgress] отримує частку 0…1 під час передавання.
  Future<String> upload({
    required String localPath,
    required String remotePath,
    void Function(double progress)? onProgress,
  });

  /// Видаляє файл за його download URL (якщо файла вже немає — нічого не робить).
  Future<void> deleteByUrl(String url);
}

/// Реалізація на Cloud Storage for Firebase.
///
/// Структура bucket-а:
///   users/{uid}/avatar.jpg
///   users/{uid}/parcels/{parcelId}/photo.jpg
class FirebaseFileStorageRepository implements FileStorageRepository {
  FirebaseFileStorageRepository({FirebaseStorage? storage}) : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  @override
  Future<String> upload({
    required String localPath,
    required String remotePath,
    void Function(double progress)? onProgress,
  }) async {
    final ref = _storage.ref(remotePath);
    final task = ref.putFile(File(localPath), SettableMetadata(contentType: 'image/jpeg'));
    final sub = task.snapshotEvents.listen((s) {
      if (s.totalBytes > 0) onProgress?.call(s.bytesTransferred / s.totalBytes);
    });
    try {
      await task;
    } finally {
      await sub.cancel();
    }
    return ref.getDownloadURL();
  }

  @override
  Future<void> deleteByUrl(String url) async {
    try {
      await _storage.refFromURL(url).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }
}

/// Шляхи до файлів у bucket-і — в одному місці.
class StoragePaths {
  static String avatar(String uid) => 'users/$uid/avatar.jpg';
  static String parcelPhoto(String uid, String parcelId) => 'users/$uid/parcels/$parcelId/photo.jpg';
}
