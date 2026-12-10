import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/parcel.dart';
import '../services/monitoring.dart';
import '../services/parcels_repository.dart';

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
  const ParcelCreating();
}

final class ParcelCreateSuccess extends CreateParcelState {
  const ParcelCreateSuccess(this.parcel);
  final Parcel parcel;
}

final class ParcelCreateError extends CreateParcelState {
  const ParcelCreateError(this.message);
  final String message;
}

class CreateParcelBloc extends Bloc<CreateParcelEvent, CreateParcelState> {
  CreateParcelBloc(this._repository) : super(const CreateParcelInitial()) {
    on<CreateParcelSubmitted>(_onSubmitted);
  }

  final ParcelsRepository _repository;

  Future<void> _onSubmitted(CreateParcelSubmitted event, Emitter<CreateParcelState> emit) async {
    if (state is ParcelCreating) return;
    emit(const ParcelCreating());
    try {
      final parcel = await _repository.addParcel(event.draft);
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
  const ParcelUpdating();
}

final class ParcelUpdateSuccess extends UpdateParcelState {
  const ParcelUpdateSuccess(this.parcel);
  final Parcel parcel;
}

final class ParcelUpdateError extends UpdateParcelState {
  const ParcelUpdateError(this.message);
  final String message;
}

class UpdateParcelBloc extends Bloc<UpdateParcelEvent, UpdateParcelState> {
  UpdateParcelBloc(this._repository) : super(const UpdateParcelInitial()) {
    on<UpdateParcelSubmitted>(_onSubmitted);
  }

  final ParcelsRepository _repository;

  Future<void> _onSubmitted(UpdateParcelSubmitted event, Emitter<UpdateParcelState> emit) async {
    if (state is ParcelUpdating) return;
    emit(const ParcelUpdating());
    try {
      final updated = await _repository.updateParcel(event.draft.applyTo(event.original));
      emit(ParcelUpdateSuccess(updated));
    } catch (e) {
      emit(ParcelUpdateError(e.toString()));
    }
  }
}
