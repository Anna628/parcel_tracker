import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/auth_repository.dart';
import '../services/monitoring.dart';

enum ChangePasswordStatus { idle, saving, success, failure }

class ChangePasswordState {
  const ChangePasswordState({this.status = ChangePasswordStatus.idle, this.error});

  final ChangePasswordStatus status;
  final AuthError? error;
}

/// Cubit — спрощений BLoC без подій: екран викликає метод, Cubit емітить стани.
class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit(this._auth) : super(const ChangePasswordState());

  final AuthRepository _auth;

  Future<void> submit({required String current, required String next}) async {
    if (state.status == ChangePasswordStatus.saving) return;
    emit(const ChangePasswordState(status: ChangePasswordStatus.saving));
    try {
      await _auth.changePassword(currentPassword: current, newPassword: next);
      Analytics.passwordChanged();
      emit(const ChangePasswordState(status: ChangePasswordStatus.success));
    } on AuthFailure catch (e) {
      emit(ChangePasswordState(status: ChangePasswordStatus.failure, error: e.error));
    }
  }
}
