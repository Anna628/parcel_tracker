import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user.dart';

/// Контракт для даних профілю користувача (ім'я, телефон, фото).
abstract interface class ProfileRepository {
  Future<UserProfile?> getProfile(String uid);
  Future<void> saveProfile(String uid, UserProfile profile);
}

/// Cloud Firestore: документ users/{uid}.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  @override
  Future<UserProfile?> getProfile(String uid) async {
    final snap = await _doc(uid).get();
    final data = snap.data();
    return data == null ? null : UserProfile.fromMap(data);
  }

  /// merge: true — інші поля документа (і підколекція parcels) не зачіпаються.
  @override
  Future<void> saveProfile(String uid, UserProfile profile) => _doc(uid).set(
        {...profile.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
}

class InMemoryProfileRepository implements ProfileRepository {
  final _profiles = <String, UserProfile>{};

  @override
  Future<UserProfile?> getProfile(String uid) async => _profiles[uid];

  @override
  Future<void> saveProfile(String uid, UserProfile profile) async => _profiles[uid] = profile;
}
