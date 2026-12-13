import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/user.dart';
import '../services/auth_repository.dart';
import '../services/monitoring.dart';
import '../services/profile_repository.dart';

// ---------------- Події ----------------
sealed class ProfileEvent {
  const ProfileEvent();
}

/// Користувач увійшов — завантажуємо його профіль.
final class ProfileRequested extends ProfileEvent {
  const ProfileRequested(this.authUser);
  final AppUser authUser;
}

/// Користувач вийшов — очищаємо профіль.
final class ProfileCleared extends ProfileEvent {
  const ProfileCleared();
}

final class ProfileNameChanged extends ProfileEvent {
  const ProfileNameChanged(this.fullName);
  final String fullName;
}

final class ProfilePhoneChanged extends ProfileEvent {
  const ProfilePhoneChanged(this.phone);
  final String phone;
}

final class ProfilePhotoChanged extends ProfileEvent {
  const ProfilePhotoChanged(this.photoUrl, {required this.source});

  /// null — прибрати фото.
  final String? photoUrl;
  final String source;
}

/// Фото обрано з камери/галереї — завантажуємо в Firebase Storage.
final class ProfileAvatarPicked extends ProfileEvent {
  const ProfileAvatarPicked(this.localPath, {required this.source});
  final String localPath;
  final String source;
}

final class _ProfileUploadProgress extends ProfileEvent {
  const _ProfileUploadProgress(this.progress);
  final double progress;
}

// ---------------- Стан ----------------
enum ProfileStatus { initial, loading, ready, saving, saved, failure }

class ProfileState {
  const ProfileState({this.status = ProfileStatus.initial, this.user, this.error, this.uploadProgress});

  final ProfileStatus status;
  final AppUser? user;
  final AuthError? error;

  /// 0…1 під час завантаження аватара в Storage, інакше null.
  final double? uploadProgress;

  bool get isBusy => status == ProfileStatus.loading || status == ProfileStatus.saving;

  ProfileState copyWith({ProfileStatus? status, AppUser? user, AuthError? error, double? uploadProgress}) =>
      ProfileState(
        status: status ?? this.status,
        user: user ?? this.user,
        error: error,
        uploadProgress: uploadProgress,
      );
}

// ---------------- BLoC ----------------
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc(this._repository) : super(const ProfileState()) {
    on<ProfileRequested>(_onRequested);
    on<ProfileCleared>((event, emit) => emit(const ProfileState()));
    on<ProfileNameChanged>((event, emit) => _save(emit, (u) => _repository.updateName(u, event.fullName)));
    on<ProfilePhoneChanged>((event, emit) => _save(emit, (u) => _repository.updatePhone(u, event.phone)));
    on<ProfilePhotoChanged>((event, emit) async {
      await _save(emit, (u) => _repository.updatePhoto(u, event.photoUrl));
      Analytics.photoChanged(event.source);
    });
    on<ProfileAvatarPicked>((event, emit) async {
      await _save(
        emit,
        (u) => _repository.uploadAvatar(u, event.localPath, onProgress: (p) => add(_ProfileUploadProgress(p))),
      );
      Analytics.photoChanged(event.source);
    });
    on<_ProfileUploadProgress>((event, emit) {
      if (state.status == ProfileStatus.saving) {
        emit(state.copyWith(status: state.status, uploadProgress: event.progress));
      }
    });
  }

  final ProfileRepository _repository;

  Future<void> _onRequested(ProfileRequested event, Emitter<ProfileState> emit) async {
    // Поки профіль вантажиться, показуємо дані з Firebase Auth.
    emit(ProfileState(status: ProfileStatus.loading, user: event.authUser));
    final user = await _repository.loadProfile(event.authUser);
    emit(ProfileState(status: ProfileStatus.ready, user: user));
  }

  Future<void> _save(Emitter<ProfileState> emit, Future<AppUser> Function(AppUser) action) async {
    final user = state.user;
    if (user == null) return;
    emit(state.copyWith(status: ProfileStatus.saving));
    try {
      emit(ProfileState(status: ProfileStatus.saved, user: await action(user)));
    } on AuthFailure catch (e) {
      emit(state.copyWith(status: ProfileStatus.failure, error: e.error));
    } catch (_) {
      // Помилка Firestore / Storage (немає мережі, правила доступу тощо).
      emit(state.copyWith(status: ProfileStatus.failure, error: AuthError.unknown));
    }
  }
}
