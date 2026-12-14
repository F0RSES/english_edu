import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:test/test.dart';

void main() {
  test('should_parse_voice_id_when_data_valid', () {
    expect(
      TtsVoice.parse('voice:en_US-lessac-medium').id,
      'en_US-lessac-medium',
    );
    expect(TtsVoice.parse(' voice:en_GB-alba-medium ').id, 'en_GB-alba-medium');
  });

  test('should_throw_format_when_prefix_missing', () {
    expect(() => TtsVoice.parse('en_US-lessac-medium'), throwsFormatException);
    expect(() => TtsVoice.parse('lang:en-US'), throwsFormatException);
  });

  test('should_throw_format_when_id_invalid', () {
    expect(() => TtsVoice.parse('voice:'), throwsFormatException);
    expect(() => TtsVoice.parse('voice:Heart'), throwsFormatException);
    // Kokoro-формат (Phase 66) больше не валиден (Phase 70).
    expect(() => TtsVoice.parse('voice:af_heart'), throwsFormatException);
    expect(
      () => TtsVoice.parse('voice:en_US-lessac-medium!'),
      throwsFormatException,
    );
  });

  test('should_be_equal_when_ids_match', () {
    expect(
      const TtsVoice('en_US-lessac-medium'),
      const TtsVoice('en_US-lessac-medium'),
    );
    expect(
      const TtsVoice('en_US-lessac-medium').hashCode,
      const TtsVoice('en_US-lessac-medium').hashCode,
    );
    expect(
      const TtsVoice('en_US-lessac-medium'),
      isNot(const TtsVoice('en_GB-alba-medium')),
    );
  });

  test('should_parse_every_catalog_voice_when_catalog_read', () {
    // Контракт data голосов каталога (Phase 66; 70 — Piper-маппинг).
    final voices = ShopCatalog.items.where(
      (item) => item.type == ShopItemType.ttsVoice,
    );
    expect(voices, hasLength(5));
    for (final item in voices) {
      expect(() => TtsVoice.parse(item.data), returnsNormally, reason: item.id);
    }
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_standard')!.data).id,
      TtsVoice.defaultId,
    );
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_british')!.data).id,
      'en_GB-alba-medium',
    );
    // Deep/Fast/Slow — алиасы lessac (две физические модели, ADR-067).
    for (final id in ['voice_deep', 'voice_fast', 'voice_slow']) {
      expect(
        TtsVoice.parse(ShopCatalog.byId(id)!.data).id,
        TtsVoice.defaultId,
        reason: id,
      );
    }
  });
}
