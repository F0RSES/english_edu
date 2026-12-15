import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

/// Максимальный размер изображения для vision-запроса (Phase 76a).
const int maxChatImageBytes = 5 * 1024 * 1024;

/// Изображение больше лимита vision-запроса (Phase 76a).
final class ImageTooLargeException implements Exception {
  /// Создаёт ошибку с размером файла [sizeBytes].
  const ImageTooLargeException(this.sizeBytes);

  /// Размер файла в байтах.
  final int sizeBytes;

  @override
  String toString() => 'ImageTooLargeException($sizeBytes bytes)';
}

/// Кодирует файл изображения в data-URL в отдельном изоляте.
///
/// base64 от 2–5 МБ фризит UI на main-изоляте — кодирование уходит в
/// [Isolate.run]. MIME — по расширению (jpg/png/webp). Бросает
/// [ImageTooLargeException], если файл больше [maxChatImageBytes];
/// отсутствующий файл — [FileSystemException] из чтения.
Future<String> encodeImageAsDataUrl(String path) async {
  final size = await File(path).length();
  if (size > maxChatImageBytes) {
    throw ImageTooLargeException(size);
  }
  return await Isolate.run(() => _encode(path));
}

String _encode(String path) {
  final bytes = File(path).readAsBytesSync();
  return 'data:${_mimeOf(path)};base64,${base64Encode(bytes)}';
}

String _mimeOf(String path) {
  final dot = path.lastIndexOf('.');
  final ext = dot < 0 ? '' : path.substring(dot + 1).toLowerCase();
  return switch (ext) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}
