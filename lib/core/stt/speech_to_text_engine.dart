import 'package:english_edu/core/stt/speech_input_port.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Системный STT через speech_to_text (Phase 75a, ADR-071).
///
/// Разрешение запрашивается в [prepare] (initialize плагина). Режим
/// dictation, промежуточные результаты, cancelOnError. Язык — локаль
/// устройства (диктовка вопросов Маффину).
final class SpeechToTextEngine implements SpeechInputPort {
  final SpeechToText _speech = SpeechToText();
  bool _prepared = false;
  void Function()? _onDone;
  void Function(String message)? _onError;

  @override
  Future<bool> prepare() async {
    if (_prepared) {
      return true;
    }
    return _prepared = await _speech.initialize(
      onError: (error) => _onError?.call(error.errorMsg),
      onStatus: (status) {
        if (status == SpeechToText.doneStatus ||
            status == SpeechToText.notListeningStatus) {
          _onDone?.call();
        }
      },
    );
  }

  @override
  Future<bool> hasPermission() => _speech.hasPermission;

  @override
  Future<void> start({
    required void Function(SpeechInputResult result) onResult,
    required void Function() onDone,
    required void Function(String message) onError,
    Duration? listenFor,
    Duration? pauseFor,
  }) async {
    _onDone = onDone;
    _onError = onError;
    await _speech.listen(
      onResult: (result) =>
          onResult((text: result.recognizedWords, isFinal: result.finalResult)),
      listenOptions: SpeechListenOptions(
        cancelOnError: true,
        listenMode: ListenMode.dictation,
        listenFor: listenFor,
        pauseFor: pauseFor,
      ),
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  bool get isListening => _speech.isListening;
}
