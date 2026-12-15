/// Распознанный текст: промежуточный или финальный (Phase 75a).
typedef SpeechInputResult = ({String text, bool isFinal});

/// Порт голосового ввода (Phase 75a, ADR-071).
///
/// Системный распознаватель Android/iOS — за границей порта; в тестах
/// подставляется фейк. Системный сервис может использовать сеть: чат —
/// онлайн-фича (AI-прокси), учебный цикл остаётся офлайн.
abstract interface class SpeechInputPort {
  /// Готовит распознаватель и запрашивает разрешение микрофона.
  ///
  /// false — сервис недоступен или разрешение не дано; различить можно
  /// через [hasPermission].
  Future<bool> prepare();

  /// Разрешение микрофона дано (без запроса).
  Future<bool> hasPermission();

  /// Начинает распознавание: [onResult] приносит промежуточные и финальный
  /// текст, [onDone] — завершение сессии, [onError] — сообщение об ошибке.
  Future<void> start({
    required void Function(SpeechInputResult result) onResult,
    required void Function() onDone,
    required void Function(String message) onError,
  });

  /// Останавливает сессию с финальным результатом; вне сессии — no-op.
  Future<void> stop();

  /// Идёт ли распознавание сейчас.
  bool get isListening;
}
