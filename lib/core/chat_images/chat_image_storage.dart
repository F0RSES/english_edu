import 'dart:io';
import 'dart:math';

import 'package:path_provider/path_provider.dart';

/// Порт локального хранилища изображений чата (Phase 76a, ADR-072).
///
/// В тестах подставляется фейк: реальный файловый IO не завершается в
/// FakeAsync-зоне testWidgets.
abstract interface class ChatImageStoragePort {
  /// Сохраняет копию [image] и возвращает новый постоянный путь.
  Future<String> saveImage(File image);

  /// Удаляет файл изображения; отсутствующий файл — не ошибка.
  Future<void> deleteImage(String path);
}

/// Локальное хранилище изображений чата (Phase 76a, ADR-072).
///
/// Файлы живут в `applicationSupport/chat_images`, в БД — только путь
/// (паттерн AvatarStorage): изображения не раздувают базу и не попадают
/// в export-снимок. Кэш пикера временный — копия переживает его очистку.
final class ChatImageStorage implements ChatImageStoragePort {
  /// Создаёт хранилище; каталог, часы и random внедряются для тестов.
  ChatImageStorage({
    Future<Directory> Function()? supportDirectory,
    DateTime Function()? clock,
    Random? random,
  }) : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory,
       _clock = clock ?? DateTime.now,
       _random = random ?? Random();

  final Future<Directory> Function() _supportDirectory;
  final DateTime Function() _clock;
  final Random _random;

  /// Копирует [image] в `chat_images/<timestamp>_<random>.<ext>` и
  /// возвращает новый путь.
  ///
  /// Исходное расширение сохраняется: MIME для data-URL определяется по
  /// нему. Имя уникально (часы + random), повторный выбор не затирает
  /// предыдущее изображение до успешной отправки.
  @override
  Future<String> saveImage(File image) async {
    final support = await _supportDirectory();
    final dir = Directory('${support.path}/chat_images');
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    final name =
        '${_clock().millisecondsSinceEpoch}_${_random.nextInt(1 << 32)}';
    final path = '${dir.path}/$name${_extensionOf(image.path)}';
    try {
      await image.copy(path);
    } on Object {
      // Недокопированный файл не должен оставаться в хранилище (77a);
      // cleanup — best effort, исходная ошибка важнее.
      try {
        final partial = File(path);
        if (partial.existsSync()) {
          await partial.delete();
        }
      } on Object {
        // Игнорируем: ошибка копирования пробрасывается ниже.
      }
      rethrow;
    }
    return path;
  }

  /// Удаляет файл изображения; отсутствующий файл — не ошибка.
  @override
  Future<void> deleteImage(String path) async {
    final file = File(path);
    if (file.existsSync()) {
      await file.delete();
    }
  }

  static String _extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) {
      return '.jpg';
    }
    final ext = path.substring(dot).toLowerCase();
    return switch (ext) {
      '.jpg' || '.jpeg' || '.png' || '.webp' => ext,
      _ => '.jpg',
    };
  }
}
