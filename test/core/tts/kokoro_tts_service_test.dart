import 'dart:async';
import 'dart:typed_data';

import 'package:english_edu/core/logger.dart';
import 'package:english_edu/core/tts/kokoro_engine_port.dart';
import 'package:english_edu/core/tts/kokoro_tts_service.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_tts_flutter/kokoro_tts_flutter.dart';

/// Логгер-шпион: запоминает сообщения и ошибки.
final class RecordingLogger implements Logger {
  final List<String> messages = [];
  final List<Object> errors = [];

  @override
  void debug(String message) => messages.add(message);

  @override
  void info(String message) => messages.add(message);

  @override
  void warn(String message, [Object? error, StackTrace? stackTrace]) =>
      messages.add(message);

  @override
  void error(String message, Object error, StackTrace stackTrace) {
    messages.add(message);
    errors.add(error);
  }
}

/// Фейк движка: порт без изолята и ONNX.
final class FakeEngine implements KokoroEnginePort {
  int initCalls = 0;
  int disposeCalls = 0;
  String? lastText;
  String? lastVoice;
  double? lastSpeed;
  bool initThrows = false;
  bool synthThrows = false;
  List<String> voiceIds = ['af_heart', 'am_adam'];
  Completer<void>? initGate;

  @override
  Future<void> initialize() async {
    initCalls++;
    final gate = initGate;
    if (gate != null) {
      await gate.future;
    }
    if (initThrows) {
      throw Exception('model load failure');
    }
  }

  @override
  Future<TtsResult> synthesize(
    String text, {
    required String voice,
    required double speed,
  }) async {
    if (synthThrows) {
      throw Exception('synthesis failure');
    }
    lastText = text;
    lastVoice = voice;
    lastSpeed = speed;
    return const TtsResult(
      audio: [0.0, 0.5, -0.5, 1.0],
      sampleRate: 24000,
      duration: 0.1,
      phonemes: 'hɛloʊ',
    );
  }

  @override
  Future<List<String>> availableVoices() async => voiceIds;

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

/// Фейк плеера: запоминает WAV-байты.
final class FakeWavPlayer implements AudioPlayerPort {
  Uint8List? lastWav;
  int playCalls = 0;
  int stopCalls = 0;
  bool playThrows = false;

  @override
  Future<void> playWav(Uint8List bytes) async {
    playCalls++;
    lastWav = bytes;
    if (playThrows) {
      throw Exception('playback failure');
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}

void main() {
  late FakeEngine engine;
  late FakeWavPlayer player;
  late RecordingLogger logger;
  late KokoroTtsService service;

  setUp(() {
    engine = FakeEngine();
    player = FakeWavPlayer();
    logger = RecordingLogger();
    // Короткий idle-таймаут: тесты не ждут 60 с и не оставляют pending Timer.
    service = KokoroTtsService(
      engine: engine,
      player: player,
      logger: logger,
      idleTimeout: const Duration(milliseconds: 20),
    );
    addTearDown(() => service.disposeNow());
  });

  test('should_pass_voice_and_scaled_speed_when_speak', () async {
    await service.speak('hello', voice: 'am_adam', speed: 0.6);

    expect(engine.lastText, 'hello');
    expect(engine.lastVoice, 'am_adam');
    // Шкала приложения 0.6 → шкала Kokoro 1.2.
    expect(engine.lastSpeed, 1.2);
    expect(player.playCalls, 1);
  });

  test('should_use_default_voice_and_normal_speed_when_omitted', () async {
    await service.speak('hello');

    expect(engine.lastVoice, 'af_heart');
    expect(engine.lastSpeed, 1.0);
  });

  test('should_clamp_speed_when_out_of_kokoro_range', () async {
    await service.speak('hello', speed: 0.1);
    expect(engine.lastSpeed, 0.5);

    await service.speak('hello', speed: 1);
    expect(engine.lastSpeed, 2.0);
  });

  test('should_initialize_once_when_speak_repeated', () async {
    await service.speak('one');
    await service.speak('two');

    expect(engine.initCalls, 1);
  });

  test('should_ignore_parallel_speak_when_one_in_flight', () async {
    final gate = Completer<void>();
    engine.initGate = gate;

    final first = service.speak('one');
    final second = service.speak('two');
    gate.complete();
    await Future.wait([first, second]);

    // Единый in-flight lock: одна инициализация, второй вызов проигнорирован.
    expect(engine.initCalls, 1);
    expect(engine.lastText, 'one');
    expect(player.playCalls, 1);
  });

  test('should_dispose_engine_after_idle_timeout', () async {
    await service.speak('hello');
    expect(engine.disposeCalls, 0);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(engine.disposeCalls, 1);

    // Повторный speak после idle-dispose реинициализирует движок.
    await service.speak('again');
    expect(engine.initCalls, 2);
  });

  test('should_reuse_session_within_idle_timeout', () async {
    await service.speak('one');
    await service.speak('two');

    expect(engine.initCalls, 1);
    expect(engine.disposeCalls, 0);
  });

  test('should_dispose_immediately_when_dispose_now', () async {
    await service.speak('hello');

    await service.disposeNow();

    expect(engine.disposeCalls, 1);
    expect(player.stopCalls, greaterThanOrEqualTo(1));
  });

  test('should_encode_wav_header_when_speak', () async {
    await service.speak('hello');

    final wav = player.lastWav!;
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    final header = ByteData.sublistView(wav, 0, 44);
    expect(header.getUint32(24, Endian.little), 24000);
    expect(header.getUint16(22, Endian.little), 1);
    expect(header.getUint16(34, Endian.little), 16);
    expect(header.getUint32(40, Endian.little), 8);
    expect(wav.length, 44 + 8);
    final data = ByteData.sublistView(wav, 44);
    expect(data.getInt16(0, Endian.little), 0);
    expect(data.getInt16(2, Endian.little), 16384);
  });

  test('should_stop_player_when_stop', () async {
    await service.stop();

    expect(player.stopCalls, 1);
  });

  test('should_list_voices_when_initialized', () async {
    expect(await service.availableVoices(), ['af_heart', 'am_adam']);
    expect(engine.initCalls, 1);
  });

  test('should_propagate_synthesis_stage_when_engine_fails', () async {
    engine.synthThrows = true;

    await expectLater(
      service.speak('hello'),
      throwsA(
        isA<TtsException>().having((e) => e.stage, 'stage', TtsStage.synthesis),
      ),
    );
    expect(player.playCalls, 0);
    expect(logger.errors, isNotEmpty);
  });

  test('should_propagate_init_stage_when_model_load_fails', () async {
    engine.initThrows = true;

    await expectLater(
      service.speak('hello'),
      throwsA(
        isA<TtsException>().having((e) => e.stage, 'stage', TtsStage.init),
      ),
    );
    expect(logger.messages, contains('Kokoro init failed'));
  });

  test('should_propagate_playback_stage_when_player_fails', () async {
    player.playThrows = true;

    await expectLater(
      service.speak('hello'),
      throwsA(
        isA<TtsException>().having((e) => e.stage, 'stage', TtsStage.playback),
      ),
    );
    expect(logger.messages, contains('Kokoro playback failed'));
  });

  test('should_log_stages_without_text_content_when_speak', () async {
    await service.speak('secret lesson text', voice: 'am_adam');

    expect(
      logger.messages.where((m) => m.startsWith('Kokoro init start')),
      isNotEmpty,
    );
    expect(
      logger.messages.where((m) => m.startsWith('Kokoro synthesis start')),
      isNotEmpty,
    );
    expect(
      logger.messages.where((m) => m.startsWith('Kokoro playback start')),
      isNotEmpty,
    );
    // Содержимое учебных данных в логи не попадает.
    expect(
      logger.messages.any((m) => m.contains('secret lesson text')),
      isFalse,
    );
  });
}
