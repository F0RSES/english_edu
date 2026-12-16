import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:english_edu/core/chat_images/image_data_url.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('image_data_url_test');
    addTearDown(() => dir.deleteSync(recursive: true));
  });

  test('encodes jpeg file as data-URL in isolate', () async {
    final file = File('${dir.path}/photo.jpg')
      ..writeAsBytesSync(Uint8List.fromList([1, 2, 3]));

    final url = await encodeImageAsDataUrl(file.path);

    expect(url, 'data:image/jpeg;base64,${base64Encode([1, 2, 3])}');
  });

  test('detects png mime by extension', () async {
    final file = File('${dir.path}/photo.png')
      ..writeAsBytesSync(Uint8List.fromList([1]));

    final url = await encodeImageAsDataUrl(file.path);

    expect(url, startsWith('data:image/png;base64,'));
  });

  test('throws ImageTooLargeException when file exceeds limit (77a)', () async {
    final file = File('${dir.path}/big.jpg')
      ..writeAsBytesSync(Uint8List(maxChatImageBytes + 1));

    await expectLater(
      encodeImageAsDataUrl(file.path),
      throwsA(isA<ImageTooLargeException>()),
    );
  });

  test('throws ImageEncodingException when file is missing (77a)', () async {
    await expectLater(
      encodeImageAsDataUrl('${dir.path}/missing.jpg'),
      throwsA(isA<ImageEncodingException>()),
    );
  });

  test('throws ImageEncodingException when isolate read fails (77a)', () async {
    // Каталог: length() успешен, readAsBytesSync в изоляте падает.
    await expectLater(
      encodeImageAsDataUrl(dir.path),
      throwsA(isA<ImageEncodingException>()),
    );
  });
}
