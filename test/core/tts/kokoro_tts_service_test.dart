import 'dart:typed_data';

import 'package:english_edu/core/tts/kokoro_tts_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoro_tts_flutter/kokoro_tts_flutter.dart';

/// Фейк движка: наследует Kokoro, не трогает ассеты и ONNX Runtime.
final class FakeKokoro extends Kokoro {
  FakeKokoro() : super(const KokoroConfig(modelPath: 'm', voicesPath: 'v'));

  int initCalls = 0;
  String? lastText;
  String? lastVoice;
  double? lastSpeed;
  bool createThrows = false;
  List<String> voiceIds = ['af_heart', 'am_adam'];

  @override
  Future<void> initialize() async {
    initCalls++;
  }

  @override
  Future<TtsResult> createTTS({
    required String text,
    required dynamic voice,
    double speed = 1.0,
    String lang = 'en-us',
    bool isPhonemes = false,
    bool trim = true,
  }) async {
    if (createThrows) {
      throw Exception('synthesis failure');
    }
    lastText = text;
    lastVoice = '$voice';
    lastSpeed = speed;
    return const TtsResult(
      audio: [0.0, 0.5, -0.5, 1.0],
      sampleRate: 24000,
      duration: 0.1,
      phonemes: 'hɛloʊ',
    );
  }

  @override
  Map<String, Voice> get availableVoices => {
    for (final id in voiceIds)
      id: Voice(
        id: id,
        name: id,
        styleVectors: const [],
        languageCode: 'en-us',
      ),
  };
}

/// Фейк плеера: запоминает WAV-байты.
final class FakeWavPlayer implements AudioPlayerPort {
  Uint8List? lastWav;
  int playCalls = 0;
  int stopCalls = 0;

  @override
  Future<void> playWav(Uint8List bytes) async {
    playCalls++;
    lastWav = bytes;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}

void main() {
  late FakeKokoro engine;
  late FakeWavPlayer player;
  late KokoroTtsService service;

  setUp(() {
    engine = FakeKokoro();
    player = FakeWavPlayer();
    service = KokoroTtsService(engine: engine, player: player);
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

  test('should_propagate_error_when_engine_fails', () async {
    engine.createThrows = true;

    await expectLater(service.speak('hello'), throwsException);
    expect(player.playCalls, 0);
  });
}
