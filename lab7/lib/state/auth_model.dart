import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../services/auth_repository.dart';
import '../services/monitoring.dart';

/// Стан авторизації (Provider): хто увійшов, реєстрація, вхід, вихід.
/// Екрани звертаються сюди через `context.read<AuthModel>()` / `context.watch<AuthModel>()`.
class AuthModel extends ChangeNotifier {
  AuthModel(this._auth);

  final AuthRepository _auth;
  static const _rememberKey = 'remember_me';

  /// false, доки Firebase не повідомив, чи є збережений сеанс (показуємо заставку).
  bool ready = false;

  /// Користувач із Firebase Auth; null — не авторизований.
  AppUser? user;

  StreamSubscription<AppUser?>? _sub;

  bool get isSignedIn => user != null;

  /// Відновлює сеанс і далі стежить за входом/виходом.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    // Без «Запам'ятати мене» сеанс живе лише до закриття застосунку.
    if (_auth.currentUser != null && !(prefs.getBool(_rememberKey) ?? true)) {
      await _auth.signOut();
    }
    _sub = _auth.userChanges.listen(_onUser);
  }

  void _onUser(AppUser? next) {
    user = next;
    ready = true;
    Analytics.setUser(next?.uid);
    CrashReporter.setUser(next?.uid);
    notifyListeners();
  }

  Future<void> _remember(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_rememberKey, value);

  Future<void> login(String email, String password, {bool remember = true}) async {
    await _auth.signIn(email: email, password: password);
    await _remember(remember);
    Analytics.login('password');
  }

  Future<void> register(String name, String email, String password, {bool remember = true}) async {
    await _auth.signUp(name: name, email: email, password: password);
    await _remember(remember);
    Analytics.signUp('password');
  }

  Future<void> loginWithGoogle() async {
    await _auth.signInWithGoogle();
    await _remember(true);
    Analytics.login('google');
  }

  Future<void> sendPasswordReset(String email) => _auth.sendPasswordReset(email);

  Future<void> changePassword(String current, String next) async {
    await _auth.changePassword(currentPassword: current, newPassword: next);
    Analytics.passwordChanged();
  }

  Future<void> logout() => _auth.signOut();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
