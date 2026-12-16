import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

/// Максимальный размер изображения для vision-запроса (Phase 77a):
/// ≈1,8 МБ бинарника → ≈2,4 МБ base64, под лимитом клиента 2,5 МБ.
const int maxChatImageBytes = 18 * 1024 * 1024 ~/ 10;

/// Изображение больше лимита vision-запроса (Phase 76a).
final class ImageTooLargeException implements Exception {
  /// Создаёт ошибку с размером файла [sizeBytes].
  const ImageTooLargeException(this.sizeBytes);

  /// Размер файла в байтах.
  final int sizeBytes;

  @override
  String toString() => 'ImageTooLargeException($sizeBytes bytes)';
}

/// Ошибка чтения/кодирования изображения (Phase 77a).
///
/// Оборачивает сбой `Isolate.run` или чтения файла, чтобы UI показал
/// понятное сообщение вместо сырой ошибки изолята.
final class ImageEncodingException implements Exception {
  /// Создаёт ошибку с исходной причиной [cause].
  const ImageEncodingException(this.cause);

  /// Исходная ошибка чтения/кодирования.
  final Object cause;

  @override
  String toString() => 'ImageEncodingException($cause)';
}

/// Кодирует файл изображения в data-URL в отдельном изоляте.
///
/// base64 от 2–5 МБ фризит UI на main-изоляте — кодирование уходит в
/// [Isolate.run]. MIME — по расширению (jpg/png/webp). Бросает
/// [ImageTooLargeException], если файл больше [maxChatImageBytes];
/// сбой чтения/кодирования (в т.ч. отсутствующий файл) —
/// [ImageEncodingException] (Phase 77a).
Future<String> encodeImageAsDataUrl(String path) async {
  final int size;
  try {
    size = await File(path).length();
  } on Object catch (error) {
    throw ImageEncodingException(error);
  }
  if (size > maxChatImageBytes) {
    throw ImageTooLargeException(size);
  }
  try {
    return await Isolate.run(() => _encode(path));
  } on Object catch (error) {
    throw ImageEncodingException(error);
  }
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
