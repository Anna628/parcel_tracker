import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user.dart';
import 'auth_repository.dart';
import 'file_storage_repository.dart';
import 'profile_repository.dart';

/// Профіль користувача в документі users/{uid}.
/// Ім'я та фото дублюються у Firebase Auth, щоб їх бачили й інші сервіси Firebase.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({required this._auth, required this._files, FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final AuthRepository _auth;
  final FileStorageRepository _files;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  @override
  Future<AppUser> loadProfile(AppUser authUser) async {
    final snap = await _doc(authUser.uid).get();
    final d = snap.data();
    if (d == null) {
      // Перший вхід: створюємо документ профілю з даних Firebase Auth.
      await _doc(authUser.uid).set({
        ...authUser.toFirestore(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return authUser;
    }
    return authUser.copyWith(
      fullName: d['fullName'] as String?,
      phone: d['phone'] as String?,
      photoUrl: () => (d['photoUrl'] as String?) ?? authUser.photoUrl,
    );
  }

  Future<void> _patch(String uid, Map<String, dynamic> data) =>
      _doc(uid).set({...data, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));

  @override
  Future<AppUser> updateName(AppUser user, String fullName) async {
    await _auth.updateDisplayName(fullName);
    await _patch(user.uid, {'fullName': fullName});
    return user.copyWith(fullName: fullName);
  }

  @override
  Future<AppUser> updatePhone(AppUser user, String phone) async {
    await _patch(user.uid, {'phone': phone});
    return user.copyWith(phone: phone);
  }

  @override
  Future<AppUser> updatePhoto(AppUser user, String? photoUrl) async {
    await _auth.updatePhotoUrl(photoUrl);
    await _patch(user.uid, {'photoUrl': photoUrl});
    return user.copyWith(photoUrl: () => photoUrl);
  }

  /// Фото з галереї/камери: завантаження в Storage, потім збереження посилання.
  @override
  Future<AppUser> uploadAvatar(AppUser user, String localPath, {void Function(double)? onProgress}) async {
    final url = await _files.upload(
      localPath: localPath,
      remotePath: StoragePaths.avatar(user.uid),
      onProgress: onProgress,
    );
    // Параметр ?v= змушує Image.network перевантажити оновлене фото.
    return updatePhoto(user, '$url&v=${DateTime.now().millisecondsSinceEpoch}');
  }
}
