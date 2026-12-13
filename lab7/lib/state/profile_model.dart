import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../repositories/file_storage_repository.dart';
import '../repositories/profile_repository.dart';
import '../services/media_picker.dart';
import '../services/monitoring.dart';
import 'auth_model.dart';

/// Профіль користувача (Provider): завантаження з Firestore, зміна імені,
/// телефону й фото. Фото зберігається у Firebase Storage.
class ProfileModel extends ChangeNotifier {
  ProfileModel({
    required this._auth,
    required this._repository,
    required this._storage,
    MediaPicker? picker,
  }) : _picker = picker ?? MediaPicker() {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthModel _auth;
  final ProfileRepository _repository;
  final FileStorageRepository _storage;
  final MediaPicker _picker;

  String? _uid;
  UserProfile _profile = const UserProfile();

  bool loading = false;
  bool photoUploading = false;
  String? error;

  /// Дані з Firebase Auth, доповнені профілем із Firestore.
  AppUser? get user {
    final base = _auth.user;
    if (base == null) return null;
    return base.copyWith(
      fullName: _profile.fullName,
      phone: _profile.phone,
      photoUrl: _profile.photoUrl,
      clearPhoto: _profile.photoRemoved && _profile.photoUrl == null,
    );
  }

  void _onAuthChanged() {
    final uid = _auth.user?.uid;
    if (uid == _uid) {
      notifyListeners(); // напр., оновилося ім'я в Firebase Auth
      return;
    }
    _uid = uid;
    _profile = const UserProfile();
    error = null;
    if (uid != null) load();
    notifyListeners();
  }

  Future<void> load() async {
    final uid = _uid;
    if (uid == null) return;
    loading = true;
    notifyListeners();
    try {
      _profile = await _repository.getProfile(uid) ?? const UserProfile();
      error = null;
    } catch (e) {
      error = '$e';
    } finally {
      if (uid == _uid) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _save(UserProfile next) async {
    final uid = _uid;
    if (uid == null) return;
    final previous = _profile;
    _profile = next; // оптимістично: інтерфейс оновлюється одразу
    notifyListeners();
    try {
      await _repository.saveProfile(uid, next);
    } catch (_) {
      _profile = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateName(String name) => _save(UserProfile(
        fullName: name.trim(),
        phone: _profile.phone,
        photoUrl: _profile.photoUrl,
        photoRemoved: _profile.photoRemoved,
      ));

  Future<void> updatePhone(String phone) => _save(UserProfile(
        fullName: _profile.fullName,
        phone: phone,
        photoUrl: _profile.photoUrl,
        photoRemoved: _profile.photoRemoved,
      ));

  /// Вибір фото й завантаження у Storage. true — фото оновлено.
  Future<bool> changePhoto({bool camera = false}) async {
    final uid = _uid;
    if (uid == null) return false;
    final file = await _picker.pickImage(camera: camera, maxSize: 512);
    if (file == null) return false;

    photoUploading = true;
    notifyListeners();
    try {
      final url = await _storage.uploadImage(StoragePaths.avatar(uid), file);
      await _save(UserProfile(fullName: _profile.fullName, phone: _profile.phone, photoUrl: url));
      Analytics.photoChanged(camera ? 'camera' : 'gallery');
      return true;
    } finally {
      photoUploading = false;
      notifyListeners();
    }
  }

  Future<void> removePhoto() async {
    final uid = _uid;
    if (uid == null) return;
    await _storage.deleteFile(StoragePaths.avatar(uid));
    await _save(UserProfile(fullName: _profile.fullName, phone: _profile.phone, photoRemoved: true));
    Analytics.photoChanged('removed');
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
