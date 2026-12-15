import 'dart:io';

import 'package:english_edu/core/chat_images/chat_image_storage.dart';

/// Фейк хранилища: без файлового IO (FakeAsync-зона testWidgets).
///
/// Возвращает путь самого файла пикера — он существует в тесте, поэтому
/// превью и base64-кодирование читают реальные байты.
final class FakeChatImageStorage implements ChatImageStoragePort {
  final List<String> saved = [];
  final List<String> deleted = [];

  @override
  Future<String> saveImage(File image) async {
    saved.add(image.path);
    return image.path;
  }

  @override
  Future<void> deleteImage(String path) async {
    deleted.add(path);
  }
}
