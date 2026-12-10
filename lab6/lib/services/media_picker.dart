import 'package:image_picker/image_picker.dart';

enum MediaSource { camera, gallery }

/// Вибір фото з камери або галереї (пакет image_picker).
/// Зображення одразу стискається, щоб не вантажити в Storage фото на 10 МБ.
class MediaPicker {
  MediaPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Шлях до тимчасового файлу або null, якщо користувач скасував вибір.
  Future<String?> pickImage(MediaSource source) async {
    final file = await _picker.pickImage(
      source: source == MediaSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    return file?.path;
  }
}
