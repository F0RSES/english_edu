import 'package:kokoro_tts_flutter/kokoro_tts_flutter.dart';

/// Порт движка Kokoro (Phase 68, ADR-065).
///
/// Тяжёлая работа (загрузка 92-МБ модели, разбор голосов, фонемизация,
/// инференс) выполняется за границей порта — в engine-изоляте; main-изолят
/// не блокируется. Реализация по умолчанию — `IsolateKokoroEngine`;
/// в тестах подставляется фейк.
abstract interface class KokoroEnginePort {
  /// Инициализирует движок: модель, голоса, словари фонемизации.
  Future<void> initialize();

  /// Синтезирует речь голосом [voice] со скоростью [speed] и возвращает
  /// PCM-сэмплы (24 кГц).
  Future<TtsResult> synthesize(
    String text, {
    required String voice,
    required double speed,
  });

  /// Идентификаторы доступных голосов.
  Future<List<String>> availableVoices();

  /// Освобождает сессию ONNX и ресурсы движка.
  Future<void> dispose();
}
