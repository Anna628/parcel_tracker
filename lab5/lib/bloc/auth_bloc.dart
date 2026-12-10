import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/user.dart';
import '../services/auth_repository.dart';
import '../services/local_storage.dart';
import '../services/monitoring.dart';

// ---------------- Події ----------------
sealed class AuthEvent {
  const AuthEvent();
}

/// Запуск застосунку: відновлення сеансу та підписка на зміни користувача.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

// ---------------- Стани ----------------
sealed class AuthState {
  const AuthState();

  AppUser? get user => null;
}

/// Ще невідомо, чи є збережений сеанс (показуємо заставку).
final class AuthUnknown extends AuthState {
  const AuthUnknown();
}

final class Authenticated extends AuthState {
  const Authenticated(this.user);

  @override
  final AppUser user;
}

final class Unauthenticated extends AuthState {
  const Unauthenticated();
}

// ---------------- BLoC ----------------
/// Глобальний стан сеансу. Екрани входу/реєстрації не змінюють його напряму:
/// Firebase Auth сам повідомляє про нового користувача через userChanges.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._auth, required this._storage})
      : super(const AuthUnknown()) {
    on<AuthStarted>(_onStarted);
    on<AuthLogoutRequested>((event, emit) => _auth.signOut());
  }

  final AuthRepository _auth;
  final LocalStorage _storage;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    // Без «Запам'ятати мене» сеанс живе лише до закриття застосунку.
    if (_auth.currentUser != null && !_storage.rememberMe) {
      await _auth.signOut();
    }
    await emit.forEach<AppUser?>(
      _auth.userChanges,
      onData: (user) {
        Analytics.setUser(user?.uid);
        CrashReporter.setUser(user?.uid);
        return user == null ? const Unauthenticated() : Authenticated(user);
      },
    );
  }
}
