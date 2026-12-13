import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/parcel.dart';
import '../services/file_storage_repository.dart';
import '../services/monitoring.dart';
import '../services/parcels_repository.dart';

/// Якщо у формі обрано нове фото з пристрою — завантажує його в Storage
/// і повертає чернетку з download URL замість локального шляху.
Future<ParcelDraft> _uploadPhotoIfNeeded({
  required ParcelDraft draft,
  required String parcelId,
  required String uid,
  required FileStorageRepository files,
  required void Function(double) onProgress,
}) async {
  if (!draft.hasLocalPhoto) return draft;
  final url = await files.upload(
    localPath: draft.photoPath!,
    remotePath: StoragePaths.parcelPhoto(uid, parcelId),
    onProgress: onProgress,
  );
  return draft.withPhoto(url);
}

// ======================= Створення посилки =======================

sealed class CreateParcelEvent {
  const CreateParcelEvent();
}

final class CreateParcelSubmitted extends CreateParcelEvent {
  const CreateParcelSubmitted(this.draft);
  final ParcelDraft draft;
}

sealed class CreateParcelState {
  const CreateParcelState();
}

final class CreateParcelInitial extends CreateParcelState {
  const CreateParcelInitial();
}

final class ParcelCreating extends CreateParcelState {
  const ParcelCreating({this.uploadProgress});

  /// 0…1 — завантаження фото в Storage; null — запис у Firestore.
  final double? uploadProgress;
}

final class ParcelCreateSuccess extends CreateParcelState {
  const ParcelCreateSuccess(this.parcel);
  final Parcel parcel;
}

final class ParcelCreateError extends CreateParcelState {
  const ParcelCreateError(this.message);
  final String message;
}

final class _CreateUploadProgress extends CreateParcelEvent {
  const _CreateUploadProgress(this.progress);
  final double progress;
}

class CreateParcelBloc extends Bloc<CreateParcelEvent, CreateParcelState> {
  CreateParcelBloc({required this._repository, required this._files, required this._uid})
    : super(const CreateParcelInitial()) {
    on<CreateParcelSubmitted>(_onSubmitted);
    on<_CreateUploadProgress>((event, emit) {
      if (state is ParcelCreating) emit(ParcelCreating(uploadProgress: event.progress));
    });
  }

  final ParcelsRepository _repository;
  final FileStorageRepository _files;
  final String _uid;

  Future<void> _onSubmitted(CreateParcelSubmitted event, Emitter<CreateParcelState> emit) async {
    if (state is ParcelCreating) return;
    emit(ParcelCreating(uploadProgress: event.draft.hasLocalPhoto ? 0 : null));
    try {
      // id генерується заздалегідь, щоб фото лягло в теку цієї посилки.
      final id = _repository.newId();
      final draft = await _uploadPhotoIfNeeded(
        draft: event.draft,
        parcelId: id,
        uid: _uid,
        files: _files,
        onProgress: (p) => add(_CreateUploadProgress(p)),
      );
      emit(const ParcelCreating());
      final parcel = await _repository.addParcel(draft, id: id);
      Analytics.parcelAdded(parcel.carrier.name);
      emit(ParcelCreateSuccess(parcel));
    } catch (e) {
      emit(ParcelCreateError(e.toString()));
    }
  }
}

// ======================= Редагування посилки =======================

sealed class UpdateParcelEvent {
  const UpdateParcelEvent();
}

final class UpdateParcelSubmitted extends UpdateParcelEvent {
  const UpdateParcelSubmitted({required this.original, required this.draft});

  final Parcel original;
  final ParcelDraft draft;
}

sealed class UpdateParcelState {
  const UpdateParcelState();
}

final class UpdateParcelInitial extends UpdateParcelState {
  const UpdateParcelInitial();
}

final class ParcelUpdating extends UpdateParcelState {
  const ParcelUpdating({this.uploadProgress});
  final double? uploadProgress;
}

final class ParcelUpdateSuccess extends UpdateParcelState {
  const ParcelUpdateSuccess(this.parcel);
  final Parcel parcel;
}

final class ParcelUpdateError extends UpdateParcelState {
  const ParcelUpdateError(this.message);
  final String message;
}

final class _UpdateUploadProgress extends UpdateParcelEvent {
  const _UpdateUploadProgress(this.progress);
  final double progress;
}

class UpdateParcelBloc extends Bloc<UpdateParcelEvent, UpdateParcelState> {
  UpdateParcelBloc({required this._repository, required this._files, required this._uid})
    : super(const UpdateParcelInitial()) {
    on<UpdateParcelSubmitted>(_onSubmitted);
    on<_UpdateUploadProgress>((event, emit) {
      if (state is ParcelUpdating) emit(ParcelUpdating(uploadProgress: event.progress));
    });
  }

  final ParcelsRepository _repository;
  final FileStorageRepository _files;
  final String _uid;

  Future<void> _onSubmitted(UpdateParcelSubmitted event, Emitter<UpdateParcelState> emit) async {
    if (state is ParcelUpdating) return;
    final original = event.original;
    emit(ParcelUpdating(uploadProgress: event.draft.hasLocalPhoto ? 0 : null));
    try {
      final draft = await _uploadPhotoIfNeeded(
        draft: event.draft,
        parcelId: original.id,
        uid: _uid,
        files: _files,
        onProgress: (p) => add(_UpdateUploadProgress(p)),
      );
      emit(const ParcelUpdating());
      final updated = await _repository.updateParcel(draft.applyTo(original));
      // Фото прибрали у формі — видаляємо старий файл зі Storage.
      final oldPhoto = original.photoPath;
      if (oldPhoto != null && oldPhoto.startsWith('http') && draft.photoPath == null) {
        await _files.deleteByUrl(oldPhoto);
      }
      emit(ParcelUpdateSuccess(updated));
    } catch (e) {
      emit(ParcelUpdateError(e.toString()));
    }
  }
}
