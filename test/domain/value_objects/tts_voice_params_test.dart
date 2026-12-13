import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice_params.dart';
import 'package:test/test.dart';

void main() {
  test('should_parse_all_params_when_full_data', () {
    final params = TtsVoiceParams.parse('lang:en-GB,pitch:0.5,rate:1.0');

    expect(params.lang, 'en-GB');
    expect(params.pitch, 0.5);
    expect(params.rate, 1.0);
  });

  test('should_use_defaults_when_keys_missing', () {
    final params = TtsVoiceParams.parse('pitch:0.5');

    expect(params.lang, TtsVoiceParams.defaultLang);
    expect(params.pitch, 0.5);
    expect(params.rate, TtsVoiceParams.defaultRate);
  });

  test('should_return_defaults_when_data_empty', () {
    expect(TtsVoiceParams.parse(''), const TtsVoiceParams());
  });

  test('should_ignore_unknown_keys_when_parsing', () {
    final params = TtsVoiceParams.parse('lang:en-US,foo:bar,rate:0.3');

    expect(params.lang, 'en-US');
    expect(params.rate, 0.3);
    expect(params.pitch, TtsVoiceParams.defaultPitch);
  });

  test('should_trim_whitespace_when_parsing', () {
    final params = TtsVoiceParams.parse(' lang : en-GB , pitch : 0.5 ');

    expect(params.lang, 'en-GB');
    expect(params.pitch, 0.5);
  });

  test('should_throw_format_when_pair_malformed', () {
    expect(() => TtsVoiceParams.parse('pitch'), throwsFormatException);
    expect(() => TtsVoiceParams.parse(':0.5'), throwsFormatException);
    expect(() => TtsVoiceParams.parse('pitch:'), throwsFormatException);
  });

  test('should_throw_format_when_number_invalid_or_out_of_range', () {
    expect(() => TtsVoiceParams.parse('pitch:abc'), throwsFormatException);
    expect(() => TtsVoiceParams.parse('rate:0.05'), throwsFormatException);
    expect(() => TtsVoiceParams.parse('pitch:2.5'), throwsFormatException);
    expect(() => TtsVoiceParams.parse('rate:1.5'), throwsFormatException);
  });

  test('should_throw_assert_when_constructed_out_of_range', () {
    expect(() => TtsVoiceParams(pitch: 0.1), throwsA(isA<AssertionError>()));
    expect(() => TtsVoiceParams(rate: 1.5), throwsA(isA<AssertionError>()));
    expect(() => TtsVoiceParams(lang: ''), throwsA(isA<AssertionError>()));
  });

  test('should_be_equal_when_fields_match', () {
    const a = TtsVoiceParams(lang: 'en-GB', pitch: 0.5, rate: 0.3);
    const b = TtsVoiceParams(lang: 'en-GB', pitch: 0.5, rate: 0.3);

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(const TtsVoiceParams()));
  });

  test('should_parse_every_catalog_voice_when_catalog_read', () {
    // Контракт data голосов каталога (Phase 65d).
    final voices = ShopCatalog.items.where(
      (item) => item.type == ShopItemType.ttsVoice,
    );
    expect(voices, hasLength(5));
    for (final item in voices) {
      expect(
        () => TtsVoiceParams.parse(item.data),
        returnsNormally,
        reason: item.id,
      );
    }
  });
}
