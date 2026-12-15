import 'dart:async';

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
  List<String> voices = const ['en_US-lessac-medium'];

  /// Сколько раз вызывали `speak`.
  int speakCount = 0;

  /// Если true, `speak` бросает исключение.
  bool speakThrows = false;

  /// Если задано, `speak` бросает эту ошибку (диагностика этапов, 67).
  TtsException? ttsException;

  /// Сколько раз вызывали `stop`.
  int stopCalls = 0;

  /// Сколько раз вызывали `disposeNow` (Phase 68).
  int disposeNowCalls = 0;

  /// Если задан, `speak` ждёт его завершения (тесты busy-состояния, 68).
  Completer<void>? speakCompleter;

  /// Текст последнего вызова `speakText` (Phase 76b).
  String? lastSpokenText;

  /// Голос последнего вызова `speakText`.
  String? lastSpokenVoiceId;

  /// Скорость последнего вызова `speakText`.
  double? lastSpokenSpeed;

  /// Сколько раз вызывали `speakText`.
  int speakTextCount = 0;

  /// Если true, `speakText` бросает исключение.
  bool speakTextThrows = false;

  /// Если задан, `speakText` ждёт его завершения (тесты busy-состояния).
  Completer<void>? speakTextCompleter;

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
    final gate = speakCompleter;
    if (gate != null) {
      await gate.future;
    }
  }

  @override
  Future<void> speakText(String text, {String? voiceId, double? speed}) async {
    speakTextCount++;
    lastSpokenText = text;
    lastSpokenVoiceId = voiceId;
    lastSpokenSpeed = speed;
    if (speakTextThrows) {
      throw Exception('TTS failure');
    }
    final gate = speakTextCompleter;
    if (gate != null) {
      await gate.future;
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> disposeNow() async {
    disposeNowCalls++;
  }

  @override
  Future<List<String>> availableVoices() async => voices;
}
