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
    expect(
      TtsVoice.parse(' voice:en_GB-southern_english_female-low ').id,
      'en_GB-southern_english_female-low',
    );
  });

  test('should_parse_voice_id_when_name_has_underscores', () {
    // Подчёркивания в имени голоса: southern_english_female (Phase 73).
    expect(
      TtsVoice.parse('voice:en_GB-southern_english_female-low').id,
      'en_GB-southern_english_female-low',
    );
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
      isNot(const TtsVoice('en_GB-southern_english_female-low')),
    );
  });

  test('should_parse_every_catalog_voice_when_catalog_read', () {
    // Контракт data голосов каталога (Phase 66; 70 — Piper-маппинг).
    final voices = ShopCatalog.items.where(
      (item) => item.type == ShopItemType.ttsVoice,
    );
    expect(voices, hasLength(7));
    for (final item in voices) {
      expect(() => TtsVoice.parse(item.data), returnsNormally, reason: item.id);
    }
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_standard')!.data).id,
      TtsVoice.defaultId,
    );
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_british')!.data).id,
      'en_GB-southern_english_female-low',
    );
    // Phase 71 (ADR-068): у каждого товара своя модель — 7 уникальных voice
    // (Phase 74: +bryce/danny).
    final ids = voices.map((item) => TtsVoice.parse(item.data).id).toSet();
    expect(ids, hasLength(7));
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_deep')!.data).id,
      'en_US-norman-medium',
    );
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_fast')!.data).id,
      'en_US-ljspeech-medium',
    );
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_slow')!.data).id,
      'en_US-kristin-medium',
    );
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_bryce')!.data).id,
      'en_US-bryce-medium',
    );
    expect(
      TtsVoice.parse(ShopCatalog.byId('voice_danny')!.data).id,
      'en_US-danny-low',
    );
  });
}
