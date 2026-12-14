/// Озвучивание текста.
///
/// Интерфейс нужен, чтобы экраны не зависели от движка: в тестах
/// подставляется фейк, на устройстве — `PiperTtsService` (Phase 70).
abstract interface class TtsService {
  /// Произносит [text].
  ///
  /// [voice] — идентификатор голоса Piper (`en_US-lessac-medium`), [speed] —
  /// 0.1..1.0 (шкала приложения, 0.5 — нормальная речь). При ошибке
  /// движка исключение пробрасывается: решение о UI принимает вызывающий.
  Future<void> speak(String text, {String? voice, double? speed});

  /// Останавливает текущее произношение.
  Future<void> stop();

  /// Идентификаторы доступных голосов Piper из локальных ассетов.
  Future<List<String>> availableVoices();

  /// Немедленно освобождает ресурсы движка (Phase 68).
  ///
  /// Вызывается при закрытии шторки предпросмотра и уходе приложения в
  /// фон/закрытие: модели Piper (~63 МБ на голос) не должны оставаться
  /// в памяти без нужды.
  Future<void> disposeNow();
}

/// Этап озвучки, на котором произошла ошибка (Phase 67).
enum TtsStage {
  /// Инициализация движка и загрузка модели.
  init,

  /// Синтез речи.
  synthesis,

  /// Воспроизведение аудио. Piper проигрывает внутри движка: ошибки этого
  /// этапа приходят как [synthesis] (Phase 70).
  playback,
}

/// Ошибка озвучки с этапом и причиной (Phase 67).
///
/// Причина сохраняется как есть: UI показывает её в SnackBar для
/// диагностики («Ошибка загрузки модели: ...»), логгер пишет со стеком.
final class TtsException implements Exception {
  /// Создаёт ошибку этапа [stage] с причиной [cause].
  const TtsException(this.stage, this.cause);

  /// Этап, на котором произошла ошибка.
  final TtsStage stage;

  /// Исходная ошибка движка/плеера.
  final Object cause;

  @override
  String toString() => 'TtsException($stage): $cause';
}
