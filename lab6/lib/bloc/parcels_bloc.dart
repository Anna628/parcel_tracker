import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/parcel.dart';
import '../services/file_storage_repository.dart';
import '../services/parcels_repository.dart';

enum ParcelFilter { all, inTransit, delivered, archive }

enum ParcelSort { newest, oldest, name, status }

// ---------------- Події ----------------
sealed class ParcelsEvent {
  const ParcelsEvent();
}

/// Підписка на список посилок (після входу користувача).
final class ParcelsSubscriptionRequested extends ParcelsEvent {
  const ParcelsSubscriptionRequested();
}

/// Pull-to-refresh.
final class ParcelsRefreshed extends ParcelsEvent {
  const ParcelsRefreshed();
}

final class ParcelsCleared extends ParcelsEvent {
  const ParcelsCleared();
}

final class ParcelsFilterChanged extends ParcelsEvent {
  const ParcelsFilterChanged(this.filter);
  final ParcelFilter filter;
}

final class ParcelsQueryChanged extends ParcelsEvent {
  const ParcelsQueryChanged(this.query);
  final String query;
}

final class ParcelsSortChanged extends ParcelsEvent {
  const ParcelsSortChanged(this.sort);
  final ParcelSort sort;
}

final class ParcelArchiveToggled extends ParcelsEvent {
  const ParcelArchiveToggled(this.parcel);
  final Parcel parcel;
}

final class ParcelDeleted extends ParcelsEvent {
  const ParcelDeleted(this.id);
  final String id;
}

// ---------------- Стан ----------------
enum ParcelsStatus { initial, loading, success, failure }

class ParcelsState {
  const ParcelsState({
    this.status = ParcelsStatus.initial,
    this.items = const [],
    this.filter = ParcelFilter.all,
    this.sort = ParcelSort.newest,
    this.query = '',
    this.deletingId,
    this.error,
  });

  final ParcelsStatus status;
  final List<Parcel> items;
  final ParcelFilter filter;
  final ParcelSort sort;
  final String query;

  /// id посилки, яка саме видаляється (кнопка показує індикатор).
  final String? deletingId;
  final String? error;

  /// Посилки після пошуку, фільтра та сортування — саме їх показує список.
  List<Parcel> get visible {
    final q = query.replaceAll(' ', '').toLowerCase();
    final result = items.where((p) {
      final byFilter = switch (filter) {
        ParcelFilter.all => !p.archived,
        ParcelFilter.inTransit =>
          !p.archived && (p.status == ParcelStatus.inTransit || p.status == ParcelStatus.accepted),
        ParcelFilter.delivered =>
          !p.archived && (p.status == ParcelStatus.delivered || p.status == ParcelStatus.readyForPickup),
        ParcelFilter.archive => p.archived,
      };
      final byQuery =
          q.isEmpty ||
          p.trackingNumber.toLowerCase().contains(q) ||
          p.name.toLowerCase().replaceAll(' ', '').contains(q);
      return byFilter && byQuery;
    }).toList();
    result.sort(switch (sort) {
      ParcelSort.newest => (a, b) => b.updatedAt.compareTo(a.updatedAt),
      ParcelSort.oldest => (a, b) => a.updatedAt.compareTo(b.updatedAt),
      ParcelSort.name => (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      ParcelSort.status => (a, b) => a.status.index.compareTo(b.status.index),
    });
    return result;
  }

  Parcel? byId(String id) {
    for (final p in items) {
      if (p.id == id) return p;
    }
    return null;
  }

  ParcelsState copyWith({
    ParcelsStatus? status,
    List<Parcel>? items,
    ParcelFilter? filter,
    ParcelSort? sort,
    String? query,
    String? Function()? deletingId,
    String? error,
  }) => ParcelsState(
    status: status ?? this.status,
    items: items ?? this.items,
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    query: query ?? this.query,
    deletingId: deletingId != null ? deletingId() : this.deletingId,
    error: error,
  );
}

// ---------------- BLoC ----------------
class ParcelsBloc extends Bloc<ParcelsEvent, ParcelsState> {
  ParcelsBloc({required this._repository, required this._files}) : super(const ParcelsState()) {
    on<ParcelsSubscriptionRequested>(_onSubscription);
    on<ParcelsRefreshed>(_onRefresh);
    on<ParcelsCleared>((event, emit) => emit(const ParcelsState()));
    on<ParcelsFilterChanged>((event, emit) => emit(state.copyWith(filter: event.filter)));
    on<ParcelsQueryChanged>((event, emit) => emit(state.copyWith(query: event.query)));
    on<ParcelsSortChanged>((event, emit) => emit(state.copyWith(sort: event.sort)));
    on<ParcelArchiveToggled>(_onArchiveToggled);
    on<ParcelDeleted>(_onDeleted);
  }

  final ParcelsRepository _repository;
  final FileStorageRepository _files;

  /// Стан оновлюється щоразу, коли репозиторій повідомляє про зміни,
  /// тож створення / редагування в інших BLoC-ах одразу видно у списку.
  Future<void> _onSubscription(ParcelsSubscriptionRequested event, Emitter<ParcelsState> emit) async {
    emit(state.copyWith(status: ParcelsStatus.loading));
    await emit.forEach<List<Parcel>>(
      _repository.watchParcels(),
      onData: (items) => state.copyWith(status: ParcelsStatus.success, items: items),
      onError: (error, _) => state.copyWith(status: ParcelsStatus.failure, error: error.toString()),
    );
  }

  Future<void> _onRefresh(ParcelsRefreshed event, Emitter<ParcelsState> emit) async {
    try {
      emit(state.copyWith(status: ParcelsStatus.success, items: await _repository.getParcels()));
    } catch (e) {
      emit(state.copyWith(status: ParcelsStatus.failure, error: e.toString()));
    }
  }

  Future<void> _onArchiveToggled(ParcelArchiveToggled event, Emitter<ParcelsState> emit) async {
    final p = event.parcel;
    await _repository.updateParcel(p.copyWith(archived: !p.archived));
  }

  Future<void> _onDeleted(ParcelDeleted event, Emitter<ParcelsState> emit) async {
    final photo = state.byId(event.id)?.photoPath;
    emit(state.copyWith(deletingId: () => event.id));
    try {
      await _repository.deleteParcel(event.id);
      // Разом із посилкою видаляємо її фото з Firebase Storage.
      if (photo != null && photo.startsWith('http')) await _files.deleteByUrl(photo);
      emit(state.copyWith(deletingId: () => null));
    } catch (e) {
      emit(state.copyWith(deletingId: () => null, error: e.toString()));
    }
  }
}
