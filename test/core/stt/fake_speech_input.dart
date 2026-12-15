import 'package:english_edu/core/stt/speech_input_port.dart';

/// Фейк голосового ввода: скриптуемые результаты и ошибки (Phase 75a).
final class FakeSpeechInput implements SpeechInputPort {
  /// Результат prepare (false — отказ/недоступно).
  bool prepareResult = true;

  /// Разрешение микрофона (различает SnackBar отказа и недоступности).
  bool permission = true;

  /// Если задано — start сразу вызывает onError.
  String? startError;

  int prepareCalls = 0;
  int startCalls = 0;
  int stopCalls = 0;

  /// Лимиты последнего `start` (Phase 76c): голосовой режим передаёт оба.
  Duration? lastListenFor;
  Duration? lastPauseFor;

  void Function(SpeechInputResult result)? _onResult;
  void Function()? _onDone;
  void Function(String message)? _onError;
  bool _listening = false;

  @override
  Future<bool> prepare() async {
    prepareCalls++;
    return prepareResult;
  }

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start({
    required void Function(SpeechInputResult result) onResult,
    required void Function() onDone,
    required void Function(String message) onError,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {
    startCalls++;
    lastListenFor = listenFor;
    lastPauseFor = pauseFor;
    _onResult = onResult;
    _onDone = onDone;
    _onError = onError;
    final error = startError;
    if (error != null) {
      onError(error);
      return;
    }
    _listening = true;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _listening = false;
    _onDone?.call();
  }

  @override
  bool get isListening => _listening;

  /// Промежуточный результат (partial от распознавателя).
  void emitPartial(String text) =>
      _onResult?.call((text: text, isFinal: false));

  /// Финальный результат + завершение сессии.
  void emitFinal(String text) {
    _onResult?.call((text: text, isFinal: true));
    _listening = false;
    _onDone?.call();
  }

  /// Ошибка в процессе распознавания.
  void emitError(String message) {
    _listening = false;
    _onError?.call(message);
  }
}
