import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/parcel.dart';
import '../models/user.dart';
import '../services/api_stubs.dart';
import '../services/auth_repository.dart';
import '../services/monitoring.dart';

enum AppLanguage { en, uk }

class AppState extends ChangeNotifier {
  AppState({required this.auth, ParcelsApi? parcels, PhoneApi? phone})
      : parcelsApi = parcels ?? ParcelsApi(),
        phoneApi = phone ?? PhoneApi();

  final AuthRepository auth;
  final ParcelsApi parcelsApi;
  final PhoneApi phoneApi;

  static const _rememberKey = 'remember_me';

  /// false, доки не відомо, чи є збережений сеанс (показуємо заставку).
  bool authReady = false;
  AppUser? _authUser;
  String? _phone; // TODO(backend): номер зберігатиметься у Firestore.
  StreamSubscription<AppUser?>? _authSub;

  AppUser? get user => _authUser?.copyWith(phone: _phone);
  List<Parcel> parcels = [];
  bool parcelsLoading = false;

  AppLanguage language = AppLanguage.en;
  bool darkTheme = false;
  bool statusNotifications = true;

  // ---- Auth ----

  /// Відновлює сеанс і далі стежить за входом/виходом через Firebase Auth.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    // Без «Запам'ятати мене» сеанс живе лише до закриття застосунку.
    if (auth.currentUser != null && !(prefs.getBool(_rememberKey) ?? true)) {
      await auth.signOut();
    }
    _authSub = auth.userChanges.listen(_onUser);
  }

  void _onUser(AppUser? next) {
    final wasSignedIn = _authUser != null;
    _authUser = next;
    authReady = true;
    Analytics.setUser(next?.uid);
    CrashReporter.setUser(next?.uid);
    if (next == null) {
      parcels = [];
      _phone = null;
    } else if (!wasSignedIn) {
      _phone ??= '+380 67 123 45 67';
      loadParcels();
    }
    notifyListeners();
  }

  Future<void> _remember(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_rememberKey, value);

  Future<void> login(String email, String password, {bool remember = true}) async {
    await auth.signIn(email: email, password: password);
    await _remember(remember);
    Analytics.login('password');
  }

  Future<void> register(String name, String email, String password, {bool remember = true}) async {
    await auth.signUp(name: name, email: email, password: password);
    await _remember(remember);
    Analytics.signUp('password');
  }

  Future<void> loginWithGoogle() async {
    await auth.signInWithGoogle();
    await _remember(true);
    Analytics.login('google');
  }

  Future<void> sendPasswordReset(String email) => auth.sendPasswordReset(email);

  Future<void> changePassword(String current, String next) async {
    await auth.changePassword(currentPassword: current, newPassword: next);
    Analytics.passwordChanged();
  }

  Future<void> updatePhoto(String? url, {required String source}) async {
    await auth.updatePhotoUrl(url);
    Analytics.photoChanged(source);
  }

  Future<void> logout() => auth.signOut();

  void updatePhone(String phone) {
    _phone = phone;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  // ---- Parcels ----
  Future<void> loadParcels() async {
    parcelsLoading = true;
    notifyListeners();
    parcels = await parcelsApi.fetchAll();
    parcelsLoading = false;
    notifyListeners();
  }

  Future<Parcel> addParcel({
    required String name,
    required String trackingNumber,
    required Carrier carrier,
    String? notes,
    String? photoPath,
  }) async {
    final parcel = await parcelsApi.create(
      name: name,
      trackingNumber: trackingNumber,
      carrier: carrier,
      notes: notes,
      photoPath: photoPath,
    );
    parcels = [parcel, ...parcels];
    notifyListeners();
    Analytics.parcelAdded(carrier.name);
    return parcel;
  }

  Future<void> deleteParcel(String id) async {
    await parcelsApi.delete(id);
    parcels = parcels.where((p) => p.id != id).toList();
    notifyListeners();
  }

  Future<void> setArchived(String id, bool archived) async {
    final updated = await parcelsApi.setArchived(id, archived);
    parcels = [for (final p in parcels) p.id == id ? updated : p];
    notifyListeners();
  }

  Parcel? parcelById(String id) {
    for (final p in parcels) {
      if (p.id == id) return p;
    }
    return null;
  }

  // ---- Settings ----
  void setLanguage(AppLanguage value) {
    language = value;
    notifyListeners();
  }

  void setDarkTheme(bool value) {
    darkTheme = value;
    notifyListeners();
  }

  void setStatusNotifications(bool value) {
    // TODO(backend): PATCH /me/settings + реєстрація FCM-токена.
    statusNotifications = value;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Без підписки на зміни — для викликів у обробниках подій.
  static AppState read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<AppScope>()!.widget as AppScope)
          .notifier!;
}
