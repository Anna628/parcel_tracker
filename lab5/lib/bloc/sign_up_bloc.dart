import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/auth_repository.dart';
import '../services/local_storage.dart';
import '../services/monitoring.dart';

// ---------------- Події ----------------
sealed class SignUpEvent {
  const SignUpEvent();
}

final class SignUpSubmitted extends SignUpEvent {
  const SignUpSubmitted({
    required this.name,
    required this.email,
    required this.password,
    required this.remember,
  });

  final String name;
  final String email;
  final String password;
  final bool remember;
}

final class SignUpWithGoogleRequested extends SignUpEvent {
  const SignUpWithGoogleRequested();
}

// ---------------- Стани ----------------
sealed class SignUpState {
  const SignUpState();
}

final class SignUpInitial extends SignUpState {
  const SignUpInitial();
}

final class SignUpLoading extends SignUpState {
  const SignUpLoading({this.google = false});
  final bool google;
}

final class SignUpSuccess extends SignUpState {
  const SignUpSuccess({this.google = false});
  final bool google;
}

final class SignUpError extends SignUpState {
  const SignUpError(this.error);
  final AuthError error;
}

// ---------------- BLoC ----------------
class SignUpBloc extends Bloc<SignUpEvent, SignUpState> {
  SignUpBloc({required this._auth, required this._storage})
      : super(const SignUpInitial()) {
    on<SignUpSubmitted>(_onSubmitted);
    on<SignUpWithGoogleRequested>(_onGoogle);
  }

  final AuthRepository _auth;
  final LocalStorage _storage;

  Future<void> _onSubmitted(SignUpSubmitted event, Emitter<SignUpState> emit) async {
    if (state is SignUpLoading) return;
    emit(const SignUpLoading());
    try {
      await _auth.signUp(name: event.name, email: event.email, password: event.password);
      await _storage.setRememberMe(event.remember);
      Analytics.signUp('password');
      emit(const SignUpSuccess());
    } on AuthFailure catch (e) {
      emit(SignUpError(e.error));
    }
  }

  Future<void> _onGoogle(SignUpWithGoogleRequested event, Emitter<SignUpState> emit) async {
    if (state is SignUpLoading) return;
    emit(const SignUpLoading(google: true));
    try {
      await _auth.signInWithGoogle();
      await _storage.setRememberMe(true);
      Analytics.login('google');
      emit(const SignUpSuccess(google: true));
    } on AuthFailure catch (e) {
      emit(SignUpError(e.error));
    }
  }
}
