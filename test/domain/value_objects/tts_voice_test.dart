import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:test/test.dart';

void main() {
  test('should_parse_voice_id_when_data_valid', () {
    expect(TtsVoice.parse('voice:am_adam').id, 'am_adam');
    expect(TtsVoice.parse(' voice:bf_emma ').id, 'bf_emma');
  });

  test('should_throw_format_when_prefix_missing', () {
    expect(() => TtsVoice.parse('am_adam'), throwsFormatException);
    expect(() => TtsVoice.parse('lang:en-US'), throwsFormatException);
  });

  test('should_throw_format_when_id_invalid', () {
    expect(() => TtsVoice.parse('voice:'), throwsFormatException);
    expect(() => TtsVoice.parse('voice:Heart'), throwsFormatException);
    expect(() => TtsVoice.parse('voice:af_heart!'), throwsFormatException);
  });

  test('should_be_equal_when_ids_match', () {
    expect(const TtsVoice('af_heart'), const TtsVoice('af_heart'));
    expect(
      const TtsVoice('af_heart').hashCode,
      const TtsVoice('af_heart').hashCode,
    );
    expect(const TtsVoice('af_heart'), isNot(const TtsVoice('am_adam')));
  });

  test('should_parse_every_catalog_voice_when_catalog_read', () {
    // Контракт data голосов каталога (Phase 66).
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
  });
}
