import 'package:image_picker/image_picker.dart';

/// Порт выбора изображения для чата (Phase 76a, ADR-072).
///
/// Возвращает путь к временному файлу пикера или null (отмена).
/// Плагиновые типы наружу не протекают: тесты подменяют фейк.
abstract interface class ChatImagePickerPort {
  /// Снимок камерой ([fromCamera]) или выбор из галереи.
  Future<String?> pick({required bool fromCamera});
}

/// Пикер на image_picker: качество 80, ширина ≤1024 (Phase 76a).
///
/// Ограничение размера — чтобы vision-запрос укладывался в таймаут
/// и лимит base64 на Worker.
final class PluginChatImagePicker implements ChatImagePickerPort {
  /// Создаёт пикер; [picker] внедряется для тестов.
  PluginChatImagePicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const int _imageQuality = 80;
  static const double _maxWidth = 1024;

  @override
  Future<String?> pick({required bool fromCamera}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: _imageQuality,
      maxWidth: _maxWidth,
    );
    return file?.path;
  }
}
