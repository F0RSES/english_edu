import 'package:flutter_tts/flutter_tts.dart';

/// Озвучивание текста.
///
/// Интерфейс нужен, чтобы экраны не зависели от плагина: в тестах
/// подставляется фейк, на устройстве — [FlutterTtsService].
abstract interface class TtsService {
  /// Произносит [text].
  ///
  /// [voice] — BCP-47 (`en-US`), [speed] — 0.1..1.0 (шкала приложения,
  /// 0.5 — нормальная речь), [pitch] — 0.5..2.0 (1.0 — обычный голос).
  /// При ошибке плагина исключение пробрасывается: решение о UI принимает
  /// вызывающий.
  Future<void> speak(
    String text, {
    String? voice,
    double? speed,
    double? pitch,
  });

  /// Останавливает текущее произношение.
  Future<void> stop();

  /// Имена доступных системных голосов (Android/iOS); пустой список,
  /// если платформа их не отдала.
  Future<List<String>> availableVoices();
}

/// Обёртка над `flutter_tts.FlutterTts` (Phase 65d, ADR-063).
///
/// Голос — BCP-47 (`en-US`). Скорость задаётся в шкале приложения
/// `0.1..1.0` (0.5 — нормальная речь) и пересчитывается под платформу:
/// Android ×2 (норма `TextToSpeech` — 1.0), iOS как есть (норма
/// `AVSpeechUtterance` — 0.5). Флаг `isAndroid` внедряется, чтобы
/// юнит-тесты не зависели от хостовой платформы. Высота голоса передаётся
/// напрямую с clamp до платформенного диапазона 0.5..2.0.
final class FlutterTtsService implements TtsService {
  /// Создаёт сервис поверх плагина.
  FlutterTtsService(this._tts, {required bool isAndroid})
    : _isAndroid = isAndroid;

  final FlutterTts _tts;
  final bool _isAndroid;

  /// Язык по умолчанию.
  static const String _defaultLang = 'en-US';

  /// Скорость по умолчанию в шкале приложения.
  static const double _defaultSpeed = 0.5;

  /// Высота по умолчанию: обычный голос.
  static const double _defaultPitch = 1;

  /// Множитель перевода скорости приложения в rate Android.
  static const double _androidRateScale = 2;

  /// Минимальный rate платформы.
  static const double _minRate = 0.1;

  /// Максимальный rate Android.
  static const double _maxAndroidRate = 4;

  /// Максимальный rate iOS.
  static const double _maxIosRate = 1;

  /// Минимальная высота голоса.
  static const double _minPitch = 0.5;

  /// Максимальная высота голоса.
  static const double _maxPitch = 2;

  @override
  Future<void> speak(
    String text, {
    String? voice,
    double? speed,
    double? pitch,
  }) async {
    await _tts.setLanguage(voice ?? _defaultLang);
    final appSpeed = speed ?? _defaultSpeed;
    final rate = _isAndroid
        ? (appSpeed * _androidRateScale).clamp(_minRate, _maxAndroidRate)
        : appSpeed.clamp(_minRate, _maxIosRate);
    await _tts.setSpeechRate(rate);
    await _tts.setPitch((pitch ?? _defaultPitch).clamp(_minPitch, _maxPitch));
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }

  @override
  Future<List<String>> availableVoices() async {
    final raw = await _tts.getVoices;
    if (raw is! List) {
      return const [];
    }
    final names = <String>[];
    for (final entry in raw) {
      if (entry is! Map) {
        continue;
      }
      final name = entry['name'];
      if (name is String && name.isNotEmpty) {
        names.add(name);
      }
    }
    return names;
  }
}
