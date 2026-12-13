import 'package:meta/meta.dart';

/// Параметры голоса озвучки (Phase 65d, ADR-063).
///
/// [rate] — шкала приложения 0.1..1.0 (0.5 — нормальная речь, как в
/// `UserSettings.ttsSpeed`), [pitch] — 0.5..2.0 (1.0 — обычный голос).
/// Строка каталога магазина `lang:en-US,pitch:0.5,rate:0.5` разбирается
/// через [TtsVoiceParams.parse].
@immutable
final class TtsVoiceParams {
  /// Создаёт параметры; границы проверяются assert'ами.
  const TtsVoiceParams({
    this.lang = defaultLang,
    this.pitch = defaultPitch,
    this.rate = defaultRate,
  }) : assert(lang != '', 'lang must not be empty'),
       assert(
         pitch >= minPitch && pitch <= maxPitch,
         'pitch must be within $minPitch..$maxPitch',
       ),
       assert(
         rate >= minRate && rate <= maxRate,
         'rate must be within $minRate..$maxRate',
       );

  /// Разбирает строку data предмета магазина: пары `key:value` через
  /// запятую (`lang`, `pitch`, `rate`).
  ///
  /// Пропущенные ключи получают значения по умолчанию, неизвестные ключи
  /// игнорируются (формат расширяем). Битая пара, пустое значение или
  /// число вне границ — [FormatException]: данные каталога валидируются
  /// на границе, а не молча подменяются.
  factory TtsVoiceParams.parse(String data) {
    var lang = defaultLang;
    var pitch = defaultPitch;
    var rate = defaultRate;
    for (final part in data.split(',')) {
      final pair = part.trim();
      if (pair.isEmpty) {
        continue;
      }
      final separator = pair.indexOf(':');
      if (separator <= 0 || separator == pair.length - 1) {
        throw FormatException('voice pair must be key:value', pair);
      }
      final key = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1).trim();
      if (value.isEmpty) {
        throw FormatException('voice value must not be empty', pair);
      }
      switch (key) {
        case 'lang':
          lang = value;
        case 'pitch':
          pitch = _number(value, pair, minPitch, maxPitch);
        case 'rate':
          rate = _number(value, pair, minRate, maxRate);
        default:
          break;
      }
    }
    return TtsVoiceParams(lang: lang, pitch: pitch, rate: rate);
  }

  /// Язык по умолчанию (BCP-47).
  static const String defaultLang = 'en-US';

  /// Высота по умолчанию: обычный голос.
  static const double defaultPitch = 1;

  /// Скорость по умолчанию: нормальная речь в шкале приложения.
  static const double defaultRate = 0.5;

  /// Минимальная высота голоса.
  static const double minPitch = 0.5;

  /// Максимальная высота голоса.
  static const double maxPitch = 2;

  /// Минимальная скорость (шкала приложения).
  static const double minRate = 0.1;

  /// Максимальная скорость (шкала приложения).
  static const double maxRate = 1;

  /// Язык озвучки, BCP-47 (`en-US`, `en-GB`).
  final String lang;

  /// Высота голоса: 0.5 — низкий, 1.0 — обычный, 2.0 — высокий.
  final double pitch;

  /// Скорость речи в шкале приложения: 0.5 — нормальная.
  final double rate;

  static double _number(String value, String pair, double min, double max) {
    final parsed = double.tryParse(value);
    if (parsed == null || parsed < min || parsed > max) {
      throw FormatException('voice number out of range $min..$max', pair);
    }
    return parsed;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TtsVoiceParams &&
          lang == other.lang &&
          pitch == other.pitch &&
          rate == other.rate;

  @override
  int get hashCode => Object.hash(lang, pitch, rate);

  @override
  String toString() => 'TtsVoiceParams($lang, pitch: $pitch, rate: $rate)';
}
