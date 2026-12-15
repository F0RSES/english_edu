import 'package:english_edu/core/chat_images/chat_image_picker.dart';

/// Фейк пикера: скриптуемые путь/отмена/ошибка (Phase 76a).
final class FakeChatImagePicker implements ChatImagePickerPort {
  /// Путь, который вернёт pick; null — отмена пользователем.
  String? resultPath;

  /// Если задано — pick бросает это исключение.
  Exception? error;

  int pickCalls = 0;
  bool? lastFromCamera;

  @override
  Future<String?> pick({required bool fromCamera}) async {
    pickCalls++;
    lastFromCamera = fromCamera;
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    return resultPath;
  }
}
