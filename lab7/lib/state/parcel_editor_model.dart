import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/parcel.dart';
import 'parcels_model.dart';

/// Стани форми створення / редагування посилки.
enum EditorStatus { idle, saving, success, error }

/// Менеджер стану однієї форми (Provider). Створюється разом з екраном
/// і зникає з ним, тож його стан не заважає іншим екранам.
class ParcelEditorModel extends ChangeNotifier {
  ParcelEditorModel(this._parcels, {this.initial});

  final ParcelsModel _parcels;

  /// null — створення нової посилки, інакше — редагування цієї.
  final Parcel? initial;

  bool get isEditing => initial != null;

  EditorStatus status = EditorStatus.idle;
  Object? error;

  /// Нове фото з галереї чи камери (ще не завантажене).
  File? photo;

  /// Чи є в посилки фото — нове або вже збережене.
  bool get hasPhoto => photo != null || initial?.photoUrl != null;

  void setPhoto(File file) {
    photo = file;
    notifyListeners();
  }

  Future<void> save({
    required String name,
    required String trackingNumber,
    required Carrier carrier,
    String? notes,
  }) async {
    if (status == EditorStatus.saving) return;
    status = EditorStatus.saving;
    error = null;
    notifyListeners();
    try {
      final current = initial;
      if (current == null) {
        await _parcels.create(
          name: name,
          trackingNumber: trackingNumber,
          carrier: carrier,
          notes: notes,
          photo: photo,
        );
      } else {
        await _parcels.update(
          current.copyWith(
            name: name,
            trackingNumber: trackingNumber,
            carrier: carrier,
            notes: notes,
            clearNotes: notes == null,
          ),
          photo: photo,
        );
      }
      status = EditorStatus.success;
    } catch (e) {
      error = e;
      status = EditorStatus.error;
    }
    notifyListeners();
  }
}
