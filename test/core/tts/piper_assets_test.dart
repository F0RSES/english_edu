import 'dart:convert';
import 'dart:io';

import 'package:english_edu/core/tts/piper_tts_service.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('should_find_all_piper_files_when_paths_read', () {
    for (final id in piperVoiceIds) {
      expect(File(piperModelAsset(id)).existsSync(), isTrue, reason: id);
      expect(File(piperConfigAsset(id)).existsSync(), isTrue, reason: id);
      // Модели medium ~63 МБ: пустой/битый файл не пройдёт.
      expect(
        File(piperModelAsset(id)).lengthSync(),
        greaterThan(60000000),
        reason: id,
      );
    }
  });

  test('should_parse_config_when_asset_registered', () async {
    // rootBundle доказывает регистрацию ассетов в pubspec (не только наличие
    // файлов на диске).
    for (final id in piperVoiceIds) {
      final config = jsonDecode(
        await rootBundle.loadString(piperConfigAsset(id)),
      ) as Map<String, dynamic>;
      final audio = config['audio'] as Map<String, dynamic>;
      expect(audio['sample_rate'], 22050, reason: id);
      expect(config['inference'], isA<Map<String, dynamic>>(), reason: id);
    }
  });

  test('should_cover_catalog_voices_when_models_bundled', () {
    final catalogIds = ShopCatalog.items
        .where((item) => item.type == ShopItemType.ttsVoice)
        .map((item) => TtsVoice.parse(item.data).id)
        .toSet();
    expect(piperVoiceIds, containsAll(catalogIds));
  });
}
