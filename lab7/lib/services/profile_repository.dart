import '../models/user.dart';
import 'auth_repository.dart';
import 'local_storage.dart';

/// Контракт роботи з профілем користувача.
abstract interface class ProfileRepository {
  /// Доповнює дані з Firebase Auth тим, що зберігається окремо (телефон тощо).
  Future<AppUser> loadProfile(AppUser authUser);

  Future<AppUser> updateName(AppUser user, String fullName);

  Future<AppUser> updatePhone(AppUser user, String phone);

  Future<AppUser> updatePhoto(AppUser user, String? photoUrl);

  /// Завантажує фото з пристрою в хмарне сховище і робить його аватаром.
  Future<AppUser> uploadAvatar(AppUser user, String localPath, {void Function(double)? onProgress});
}

/// Локальна реалізація з лабораторної №5 (телефон — у SharedPreferences).
/// У лабораторній №6 застосунок використовує FirestoreProfileRepository; ця — для тестів.
class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository({required this._auth, required this._storage});

  final AuthRepository _auth;
  final LocalStorage _storage;

  @override
  Future<AppUser> loadProfile(AppUser authUser) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return authUser.copyWith(fullName: _storage.fullName(authUser.uid), phone: _storage.phone(authUser.uid));
  }

  @override
  Future<AppUser> updateName(AppUser user, String fullName) async {
    await _auth.updateDisplayName(fullName);
    await _storage.setFullName(user.uid, fullName);
    return user.copyWith(fullName: fullName);
  }

  @override
  Future<AppUser> updatePhone(AppUser user, String phone) async {
    await _storage.setPhone(user.uid, phone);
    return user.copyWith(phone: phone);
  }

  @override
  Future<AppUser> updatePhoto(AppUser user, String? photoUrl) async {
    await _auth.updatePhotoUrl(photoUrl);
    return user.copyWith(photoUrl: () => photoUrl);
  }

  @override
  Future<AppUser> uploadAvatar(AppUser user, String localPath, {void Function(double)? onProgress}) =>
      updatePhoto(user, localPath);
}
