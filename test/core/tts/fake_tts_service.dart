import 'package:english_edu/core/tts/tts_service.dart';

/// Шпион TTS: запоминает последний вызов, умеет падать по требованию.
final class FakeTtsService implements TtsService {
  /// Текст последнего вызова `speak`.
  String? lastText;

  /// Голос последнего вызова `speak`.
  String? lastVoice;

  /// Скорость последнего вызова `speak`.
  double? lastSpeed;

  /// Голоса, которые возвращает `availableVoices`.
  List<String> voices = const ['af_heart'];

  /// Сколько раз вызывали `speak`.
  int speakCount = 0;

  /// Если true, `speak` бросает исключение.
  bool speakThrows = false;

  /// Если задано, `speak` бросает эту ошибку (диагностика этапов, 67).
  TtsException? ttsException;

  /// Сколько раз вызывали `stop`.
  int stopCalls = 0;

  @override
  Future<void> speak(String text, {String? voice, double? speed}) async {
    final stageError = ttsException;
    if (stageError != null) {
      throw stageError;
    }
    if (speakThrows) {
      throw Exception('TTS failure');
    }
    speakCount++;
    lastText = text;
    lastVoice = voice;
    lastSpeed = speed;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<List<String>> availableVoices() async => voices;
}
