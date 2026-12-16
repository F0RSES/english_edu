import 'package:image_picker/image_picker.dart';

/// Порт выбора изображения для чата (Phase 76a, ADR-072).
///
/// Возвращает путь к временному файлу пикера или null (отмена).
/// Плагиновые типы наружу не протекают: тесты подменяют фейк.
abstract interface class ChatImagePickerPort {
  /// Снимок камерой ([fromCamera]) или выбор из галереи.
  Future<String?> pick({required bool fromCamera});
}

/// Пикер на image_picker: качество 70, ширина ≤800 (Phase 77a).
///
/// Ограничение размера — чтобы vision-запрос укладывался в таймаут
/// и лимит base64 на Worker, а пик памяти при декодировании был ниже.
final class PluginChatImagePicker implements ChatImagePickerPort {
  /// Создаёт пикер; [picker] внедряется для тестов.
  PluginChatImagePicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const int _imageQuality = 70;
  static const double _maxWidth = 800;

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
