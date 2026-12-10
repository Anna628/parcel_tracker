import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/auth_repository.dart';
import '../services/local_storage.dart';
import '../services/monitoring.dart';

// ---------------- Події ----------------
sealed class LoginEvent {
  const LoginEvent();
}

final class LoginSubmitted extends LoginEvent {
  const LoginSubmitted({required this.email, required this.password, required this.remember});

  final String email;
  final String password;
  final bool remember;
}

final class LoginWithGoogleRequested extends LoginEvent {
  const LoginWithGoogleRequested();
}

final class PasswordResetRequested extends LoginEvent {
  const PasswordResetRequested(this.email);
  final String email;
}

// ---------------- Стани ----------------
sealed class LoginState {
  const LoginState();
}

final class LoginInitial extends LoginState {
  const LoginInitial();
}

final class LoginLoading extends LoginState {
  const LoginLoading({this.google = false});

  /// true — вхід через Google (крутиться друга кнопка).
  final bool google;
}

final class LoginSuccess extends LoginState {
  const LoginSuccess();
}

final class LoginError extends LoginState {
  const LoginError(this.error);
  final AuthError error;
}

final class PasswordResetSent extends LoginState {
  const PasswordResetSent();
}

// ---------------- BLoC ----------------
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc({required this._auth, required this._storage})
      : super(const LoginInitial()) {
    on<LoginSubmitted>(_onSubmitted);
    on<LoginWithGoogleRequested>(_onGoogle);
    on<PasswordResetRequested>(_onReset);
  }

  final AuthRepository _auth;
  final LocalStorage _storage;

  Future<void> _onSubmitted(LoginSubmitted event, Emitter<LoginState> emit) async {
    if (state is LoginLoading) return;
    emit(const LoginLoading());
    try {
      await _auth.signIn(email: event.email, password: event.password);
      await _storage.setRememberMe(event.remember);
      Analytics.login('password');
      emit(const LoginSuccess());
    } on AuthFailure catch (e) {
      emit(LoginError(e.error));
    }
  }

  Future<void> _onGoogle(LoginWithGoogleRequested event, Emitter<LoginState> emit) async {
    if (state is LoginLoading) return;
    emit(const LoginLoading(google: true));
    try {
      await _auth.signInWithGoogle();
      await _storage.setRememberMe(true);
      Analytics.login('google');
      emit(const LoginSuccess());
    } on AuthFailure catch (e) {
      emit(LoginError(e.error));
    }
  }

  Future<void> _onReset(PasswordResetRequested event, Emitter<LoginState> emit) async {
    try {
      await _auth.sendPasswordReset(event.email);
      emit(const PasswordResetSent());
    } on AuthFailure catch (e) {
      emit(LoginError(e.error));
    }
  }
}
