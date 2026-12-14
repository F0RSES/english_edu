import 'dart:convert';
import 'dart:io';

import 'package:english_edu/core/tts/kokoro_tts_service.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_tts_flutter/kokoro_tts_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('should_use_float_output_flag_when_model_is_int8', () {
    // Выход графа ONNX — FLOAT (проверено парсингом модели): int8-каст
    // вывода в пакете падал на синтезе (Phase 67).
    expect(kokoroConfig.isInt8, isFalse);
    expect(kokoroConfig.modelPath, kokoroModelAssetPath);
    expect(kokoroConfig.voicesPath, kokoroVoicesAssetPath);
  });

  test('should_find_all_tts_files_when_paths_read', () {
    expect(File(kokoroModelAssetPath).existsSync(), isTrue);
    expect(File(kokoroVoicesAssetPath).existsSync(), isTrue);
    expect(File('assets/tokenizer_vocab.json').existsSync(), isTrue);
    expect(File('assets/lexicon.json').existsSync(), isTrue);
    // malsami грузит словари по голым путям assets/ (Phase 67).
    expect(File('assets/us_gold.json').existsSync(), isTrue);
    expect(File('assets/us_silver.json').existsSync(), isTrue);
  });

  test('should_contain_catalog_voices_when_voices_asset_read', () async {
    final voices = jsonDecode(
      await rootBundle.loadString(kokoroVoicesAssetPath),
    ) as Map<String, Object?>;
    final catalogIds = ShopCatalog.items
        .where((item) => item.type == ShopItemType.ttsVoice)
        .map((item) => TtsVoice.parse(item.data).id);
    expect(voices.keys, containsAll(catalogIds));
  });

  test('should_phonemize_sample_when_real_assets_loaded', () async {
    // Регрессия Phase 67: без копий us_gold/us_silver в ассетах приложения
    // phonemize падал с «Unable to load asset: assets/us_gold.json».
    final tokenizer = Tokenizer();
    await tokenizer.ensureInitialized();
    final phonemes = await tokenizer.phonemize('Hello! This is how I sound.');
    expect(phonemes, isNotEmpty);
  });
}
