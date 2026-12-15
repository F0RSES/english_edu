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
      // low-модели — 16 кГц, medium/high — 22.05 кГц (Phase 73).
      final expectedRate = id.endsWith('-low') ? 16000 : 22050;
      expect(audio['sample_rate'], expectedRate, reason: id);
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

  test('should_have_single_char_phoneme_keys_when_configs_read', () async {
    // Контракт Rust-ядра dart_piper_tts: phoneme_id_map — HashMap<char, ...>
    // (config.rs). Многобуквенные ключи (дифтонги aɪ/aʊ/ɔɪ/eɪ/oʊ) роняют
    // init на устройстве: serde «expected a character» (Phase 72).
    for (final id in piperVoiceIds) {
      final config = jsonDecode(
        await rootBundle.loadString(piperConfigAsset(id)),
      ) as Map<String, dynamic>;
      final phonemeIdMap = config['phoneme_id_map'] as Map<String, dynamic>;
      for (final key in phonemeIdMap.keys) {
        expect(key.runes.length, 1, reason: '$id: key "$key"');
      }
    }
  });

  test('should_match_dataset_when_config_read', () async {
    // Защита от конфига чужой модели: dataset == имя голоса из id.
    for (final id in piperVoiceIds) {
      final config = jsonDecode(
        await rootBundle.loadString(piperConfigAsset(id)),
      ) as Map<String, dynamic>;
      expect(config['dataset'], id.split('-')[1], reason: id);
    }
  });
}
