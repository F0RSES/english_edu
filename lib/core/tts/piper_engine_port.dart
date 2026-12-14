/// Порт движка Piper (Phase 70, ADR-067).
///
/// Нативный синтез и воспроизведение выполняет flutter_piper_tts в своём
/// background-изоляте; реализация порта копирует модели из ассетов в файлы
/// и кэширует нативные экземпляры. В тестах подставляется фейк.
abstract interface class PiperEnginePort {
  /// Готовит голос [modelAsset] к синтезу: копирует модель и конфиг из
  /// ассетов в файлы, создаёт нативный экземпляр с [lengthScale].
  ///
  /// Повторный вызов с теми же параметрами переиспользует экземпляр;
  /// смена [lengthScale] пересоздаёт его (скорость зашита в конфиг Piper).
  Future<void> loadVoice({
    required String modelAsset,
    required String configAsset,
    required double lengthScale,
  });

  /// Синтезирует и проигрывает [text] загруженным голосом до конца
  /// воспроизведения (или до [stop]).
  Future<void> speak(String text);

  /// Останавливает текущее воспроизведение и синтез.
  Future<void> stop();

  /// Освобождает все нативные экземпляры (idle-dispose, фон, закрытие).
  Future<void> disposeAll();
}
