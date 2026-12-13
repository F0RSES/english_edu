/// Озвучивание текста.
///
/// Интерфейс нужен, чтобы экраны не зависели от движка: в тестах
/// подставляется фейк, на устройстве — `KokoroTtsService` (Phase 66).
abstract interface class TtsService {
  /// Произносит [text].
  ///
  /// [voice] — идентификатор голоса Kokoro (`af_heart`), [speed] —
  /// 0.1..1.0 (шкала приложения, 0.5 — нормальная речь). При ошибке
  /// движка исключение пробрасывается: решение о UI принимает вызывающий.
  Future<void> speak(String text, {String? voice, double? speed});

  /// Останавливает текущее произношение.
  Future<void> stop();

  /// Идентификаторы доступных голосов Kokoro из локальных ассетов.
  Future<List<String>> availableVoices();
}
