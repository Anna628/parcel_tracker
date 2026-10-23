import 'package:flutter/material.dart';

import '../models/parcel.dart';
import '../models/user.dart';
import '../services/api_stubs.dart';

enum AppLanguage { en, uk }

class AppState extends ChangeNotifier {
  AppState({AuthApi? auth, ParcelsApi? parcels, PhoneApi? phone})
      : auth = auth ?? AuthApi(),
        parcelsApi = parcels ?? ParcelsApi(),
        phoneApi = phone ?? PhoneApi();

  final AuthApi auth;
  final ParcelsApi parcelsApi;
  final PhoneApi phoneApi;

  AppUser? user;
  List<Parcel> parcels = [];
  bool parcelsLoading = false;

  AppLanguage language = AppLanguage.en;
  bool darkTheme = false;
  bool statusNotifications = true;

  // ---- Auth ----
  Future<void> login(String email, String password) async {
    user = await auth.login(email, password);
    notifyListeners();
    await loadParcels();
  }

  Future<void> register(String name, String email, String password) async {
    user = await auth.register(name, email, password);
    notifyListeners();
    await loadParcels();
  }

  Future<void> loginWithGoogle() async {
    user = await auth.loginWithGoogle();
    notifyListeners();
    await loadParcels();
  }

  Future<void> logout() async {
    await auth.logout();
    user = null;
    parcels = [];
    notifyListeners();
  }

  void updatePhone(String phone) {
    user = user?.copyWith(phone: phone);
    notifyListeners();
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
