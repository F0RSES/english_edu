import 'package:meta/meta.dart';

/// Выбранный голос Piper (Phase 70, ADR-067).
///
/// Data предмета магазина — строка `voice:<id>` (например
/// `voice:en_US-lessac-medium`). Идентификатор — имя модели Piper:
/// `<язык>_<РЕГИОН>-<имя>-<качество>`; имя может содержать подчёркивания
/// (`en_US-lessac-medium`, `en_GB-southern_english_female-low`).
@immutable
final class TtsVoice {
  /// Создаёт выбор голоса; [id] непустой.
  const TtsVoice(this.id) : assert(id != '', 'id must not be empty');

  /// Разбирает data предмета магазина: `voice:<id>`.
  ///
  /// Бросает [FormatException] на битом префиксе или идентификаторе —
  /// данные каталога валидируются на границе, а не молча подменяются.
  factory TtsVoice.parse(String data) {
    final pair = data.trim();
    const prefix = 'voice:';
    if (!pair.startsWith(prefix)) {
      throw FormatException('voice data must start with voice:', pair);
    }
    final id = pair.substring(prefix.length).trim();
    if (!RegExp(r'^[a-z]{2}_[A-Z]{2}-[a-z]+(?:_[a-z]+)*-(low|medium|high)$')
        .hasMatch(id)) {
      throw FormatException('invalid piper voice id', pair);
    }
    return TtsVoice(id);
  }

  /// Голос по умолчанию: бесплатный Standard (en_US-lessac-medium).
  static const String defaultId = 'en_US-lessac-medium';

  /// Идентификатор голоса Piper (имя модели).
  final String id;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TtsVoice && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TtsVoice($id)';
}
