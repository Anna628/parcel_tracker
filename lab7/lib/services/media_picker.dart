import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Вибір фото з галереї чи камери (image_picker) і копія у тимчасову
/// папку застосунку (path_provider), звідки файл завантажується в Storage.
class MediaPicker {
  MediaPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// null — користувач скасував вибір.
  Future<File?> pickImage({bool camera = false, double maxSize = 1024}) async {
    final picked = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: maxSize,
      maxHeight: maxSize,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final dir = await getTemporaryDirectory();
    final copy = File('${dir.path}/upload_${DateTime.now().millisecondsSinceEpoch}.jpg');
    return File(picked.path).copy(copy.path);
  }
}
