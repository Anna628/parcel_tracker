import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

/// Контракт хмарного файлового сховища: завантажити файл і отримати посилання.
abstract interface class FileStorageRepository {
  /// [path] — шлях усередині bucket, напр. users/{uid}/avatar.jpg.
  /// Повертає публічне посилання (download URL) на файл.
  Future<String> uploadImage(String path, File file);

  Future<void> deleteFile(String path);
}

/// Firebase Cloud Storage (bucket parceltrack-5e5a9.firebasestorage.app).
class FirebaseFileStorageRepository implements FileStorageRepository {
  FirebaseFileStorageRepository({FirebaseStorage? storage}) : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  @override
  Future<String> uploadImage(String path, File file) async {
    final ref = _storage.ref().child(path);
    await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));
    return ref.getDownloadURL();
  }

  @override
  Future<void> deleteFile(String path) async {
    try {
      await _storage.ref().child(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow; // файлу вже немає — це не помилка
    }
  }
}

/// Для тестів: «завантажує» файл, повертаючи локальний шлях.
class FakeFileStorageRepository implements FileStorageRepository {
  final uploaded = <String, String>{};

  @override
  Future<String> uploadImage(String path, File file) async => uploaded[path] = file.path;

  @override
  Future<void> deleteFile(String path) async => uploaded.remove(path);
}

/// Шляхи до файлів у bucket — в одному місці, щоб збігалися з правилами доступу.
abstract final class StoragePaths {
  static String avatar(String uid) => 'users/$uid/avatar.jpg';
  static String parcelPhoto(String uid, String parcelId) => 'users/$uid/parcels/$parcelId.jpg';
}
