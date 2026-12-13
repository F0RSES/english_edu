import 'package:meta/meta.dart';

/// Выбранный голос Kokoro (Phase 66, ADR-064).
///
/// Data предмета магазина — строка `voice:<id>` (например `voice:af_heart`).
/// Идентификатор голоса Kokoro: `<язык><пол>_<имя>` (`af_heart`, `am_adam`,
/// `bf_emma`).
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
    if (!RegExp(r'^[a-z]{2}_[a-z0-9]+$').hasMatch(id)) {
      throw FormatException('invalid kokoro voice id', pair);
    }
    return TtsVoice(id);
  }

  /// Голос по умолчанию: бесплатный Standard (af_heart).
  static const String defaultId = 'af_heart';

  /// Идентификатор голоса Kokoro.
  final String id;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is TtsVoice && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'TtsVoice($id)';
}
