import 'dart:async';

import 'package:english_edu/core/logger.dart';
import 'package:english_edu/core/tts/piper_engine_port.dart';
import 'package:english_edu/core/tts/piper_tts_service.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:flutter_test/flutter_test.dart';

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

/// Фейк движка: порт без нативного Piper и ассетов.
final class FakePiperEngine implements PiperEnginePort {
  int loadCalls = 0;
  int speakCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;
  String? lastModelAsset;
  String? lastConfigAsset;
  double? lastLengthScale;
  String? lastText;
  bool loadThrows = false;
  bool speakThrows = false;
  Completer<void>? loadGate;

  /// Все произнесённые тексты по порядку (тесты speakText, 76b).
  final List<String> spokenTexts = [];

  /// Если задан, каждый `speak` ждёт его завершения (тесты отмены, 76b).
  Completer<void>? speakGate;

  @override
  Future<void> loadVoice({
    required String modelAsset,
    required String configAsset,
    required double lengthScale,
  }) async {
    loadCalls++;
    lastModelAsset = modelAsset;
    lastConfigAsset = configAsset;
    lastLengthScale = lengthScale;
    final gate = loadGate;
    if (gate != null) {
      await gate.future;
    }
    if (loadThrows) {
      throw Exception('model load failure');
    }
  }

  @override
  Future<void> speak(String text) async {
    speakCalls++;
    lastText = text;
    spokenTexts.add(text);
    if (speakThrows) {
      throw Exception('synthesis failure');
    }
    final gate = speakGate;
    if (gate != null) {
      await gate.future;
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> disposeAll() async {
    disposeCalls++;
  }
}

void main() {
  late FakePiperEngine engine;
  late RecordingLogger logger;
  late PiperTtsService service;

  setUp(() {
    engine = FakePiperEngine();
    logger = RecordingLogger();
    // Короткий idle-таймаут: тесты не ждут 60 с и не оставляют pending Timer.
    service = PiperTtsService(
      engine: engine,
      logger: logger,
      idleTimeout: const Duration(milliseconds: 20),
    );
    addTearDown(() => service.disposeNow());
  });

  test('should_pass_model_assets_when_voice_given', () async {
    await service.speak('hello', voice: 'en_GB-southern_english_female-low');

    expect(engine.lastText, 'hello');
    expect(
      engine.lastModelAsset,
      'assets/tts/piper/en_GB-southern_english_female-low.onnx',
    );
    expect(
      engine.lastConfigAsset,
      'assets/tts/piper/en_GB-southern_english_female-low.onnx.json',
    );
  });

  test('should_pass_correct_model_when_equipped_voice_changes', () async {
    await service.speak('one', voice: 'en_US-lessac-medium');
    expect(engine.lastModelAsset, 'assets/tts/piper/en_US-lessac-medium.onnx');

    await service.speak('two', voice: 'en_GB-southern_english_female-low');
    expect(
      engine.lastModelAsset,
      'assets/tts/piper/en_GB-southern_english_female-low.onnx',
    );

    await service.speak('three', voice: 'en_US-lessac-medium');
    expect(engine.lastModelAsset, 'assets/tts/piper/en_US-lessac-medium.onnx');
  });

  test('should_use_default_voice_and_length_scale_1_when_omitted', () async {
    await service.speak('hello');

    expect(engine.lastModelAsset, 'assets/tts/piper/en_US-lessac-medium.onnx');
    expect(engine.lastLengthScale, 1.0);
  });

  test('should_convert_speed_to_length_scale_when_speak', () async {
    await service.speak('hello', speed: 0.8);

    // Шкала приложения 0.8 → скорость речи 1.6 → length_scale 1/1.6.
    expect(engine.lastLengthScale, closeTo(0.625, 1e-9));
  });

  test('should_clamp_length_scale_when_speed_extreme', () async {
    await service.speak('hello', speed: 0.1);
    expect(engine.lastLengthScale, 2.0);

    await service.speak('hello', speed: 1);
    expect(engine.lastLengthScale, 0.5);
  });

  test('should_ignore_parallel_speak_when_one_in_flight', () async {
    final gate = Completer<void>();
    engine.loadGate = gate;

    final first = service.speak('one');
    final second = service.speak('two');
    gate.complete();
    await Future.wait([first, second]);

    // Единый in-flight lock: второй вызов проигнорирован.
    expect(engine.loadCalls, 1);
    expect(engine.lastText, 'one');
    expect(engine.speakCalls, 1);
  });

  test('should_dispose_engine_after_idle_timeout', () async {
    await service.speak('hello');
    expect(engine.disposeCalls, 0);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(engine.disposeCalls, 1);

    // Повторный speak после idle-dispose загружает голос заново.
    await service.speak('again');
    expect(engine.loadCalls, 2);
  });

  test('should_keep_engine_when_speak_within_idle', () async {
    await service.speak('one');
    await service.speak('two');

    expect(engine.disposeCalls, 0);
  });

  test('should_dispose_immediately_when_dispose_now', () async {
    await service.speak('hello');

    await service.disposeNow();

    expect(engine.disposeCalls, 1);
    expect(engine.stopCalls, greaterThanOrEqualTo(1));
  });

  test('should_stop_engine_when_stop', () async {
    await service.stop();

    expect(engine.stopCalls, 1);
  });

  test('should_not_dispose_engine_when_stop_within_idle (74)', () async {
    await service.speak('hello');

    await service.stop();

    // Stop (закрытие шторки) не уничтожает движок: повторный speak в
    // пределах idle-таймаута не требует повторной инициализации.
    expect(engine.disposeCalls, 0);
    await service.speak('again');
    expect(engine.speakCalls, 2);
    expect(engine.disposeCalls, 0);
  });

  test('should_list_bundled_voices_when_available_voices', () async {
    expect(await service.availableVoices(), piperVoiceIds);
    expect(engine.loadCalls, 0);
  });

  test('should_propagate_init_stage_when_load_fails', () async {
    engine.loadThrows = true;

    await expectLater(
      service.speak('hello'),
      throwsA(
        isA<TtsException>().having((e) => e.stage, 'stage', TtsStage.init),
      ),
    );
    expect(engine.speakCalls, 0);
    expect(logger.messages, contains('Piper init failed'));
  });

  test('should_propagate_synthesis_stage_when_speak_fails', () async {
    engine.speakThrows = true;

    await expectLater(
      service.speak('hello'),
      throwsA(
        isA<TtsException>().having((e) => e.stage, 'stage', TtsStage.synthesis),
      ),
    );
    expect(logger.errors, isNotEmpty);
  });

  test('should_reject_unknown_voice_when_speak', () async {
    await expectLater(
      service.speak('hello', voice: 'af_heart'),
      throwsA(
        isA<TtsException>().having((e) => e.stage, 'stage', TtsStage.init),
      ),
    );
    expect(engine.loadCalls, 0);
  });

  test('should_log_stages_without_text_content_when_speak', () async {
    await service.speak(
      'secret lesson text',
      voice: 'en_GB-southern_english_female-low',
    );

    expect(
      logger.messages.where((m) => m.startsWith('Piper speak start')),
      isNotEmpty,
    );
    expect(
      logger.messages.where((m) => m.startsWith('Piper speak done')),
      isNotEmpty,
    );
    // Содержимое учебных данных в логи не попадает.
    expect(
      logger.messages.any((m) => m.contains('secret lesson text')),
      isFalse,
    );
  });

  test('should_pass_own_model_when_each_catalog_voice_equipped', () async {
    final voiceItems = ShopCatalog.items.where(
      (item) => item.type == ShopItemType.ttsVoice,
    );
    final seen = <String>{};
    for (final item in voiceItems) {
      final voiceId = TtsVoice.parse(item.data).id;
      await service.speak('hello', voice: voiceId);
      expect(engine.lastModelAsset, piperModelAsset(voiceId), reason: item.id);
      expect(
        engine.lastConfigAsset,
        piperConfigAsset(voiceId),
        reason: item.id,
      );
      seen.add(voiceId);
    }
    // Каждый из 7 товаров говорит своей моделью (Phase 71/74, ADR-068).
    expect(seen, hasLength(7));
  });

  group('speakText (76b)', () {
    test('should_strip_markdown_before_synthesis_when_speak_text', () async {
      await service.speakText('**Hello** world. See [docs](https://x.dev).');

      // Очистка — единая точка внутри сервиса (ADR-073): движок получает
      // текст без разметки.
      expect(engine.spokenTexts, ['Hello world.', 'See docs.']);
    });

    test('should_synthesize_sequentially_when_long_text', () async {
      await service.speakText('One. Two! Three?');

      expect(engine.spokenTexts, ['One.', 'Two!', 'Three?']);
      expect(engine.speakCalls, 3);
      expect(engine.loadCalls, 1);
    });

    test('should_pass_voice_and_speed_when_speak_text', () async {
      await service.speakText(
        'Hello.',
        voiceId: 'en_GB-southern_english_female-low',
        speed: 0.8,
      );

      expect(
        engine.lastModelAsset,
        'assets/tts/piper/en_GB-southern_english_female-low.onnx',
      );
      expect(engine.lastLengthScale, closeTo(0.625, 1e-9));
    });

    test('should_use_defaults_when_speak_text_omitted', () async {
      await service.speakText('Hello.');

      expect(
        engine.lastModelAsset,
        'assets/tts/piper/en_US-lessac-medium.onnx',
      );
      expect(engine.lastLengthScale, 1.0);
    });

    test('should_not_load_engine_when_text_only_markdown', () async {
      await service.speakText('```\n```');

      expect(engine.loadCalls, 0);
      expect(engine.speakCalls, 0);
    });

    test('should_stop_remaining_sentences_when_stop_called', () async {
      final gate = Completer<void>();
      engine.speakGate = gate;

      final run = service.speakText('One. Two. Three.');
      // Первое предложение стартовало и ждёт gate.
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(engine.spokenTexts, ['One.']);

      await service.stop();
      gate.complete();
      await run;

      // Остаток не произносится: поколение инвалидировано stop().
      expect(engine.spokenTexts, ['One.']);
    });

    test('should_cancel_previous_when_new_speak_text', () async {
      final gate = Completer<void>();
      engine.speakGate = gate;

      final first = service.speakText('Old one. Old two.');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(engine.spokenTexts, ['Old one.']);

      engine.speakGate = null;
      final second = service.speakText('New one. New two.');
      gate.complete();
      await Future.wait([first, second]);

      // Старая генерация отменена после первого предложения; новая говорит
      // оба своих предложения.
      expect(engine.spokenTexts, ['Old one.', 'New one.', 'New two.']);
      expect(engine.loadCalls, 2);
    });

    test('should_reject_unknown_voice_when_speak_text', () async {
      await expectLater(
        service.speakText('Hello.', voiceId: 'af_heart'),
        throwsA(
          isA<TtsException>().having((e) => e.stage, 'stage', TtsStage.init),
        ),
      );
      expect(engine.loadCalls, 0);
    });

    test('should_propagate_synthesis_stage_when_speak_text_fails', () async {
      engine.speakThrows = true;

      await expectLater(
        service.speakText('Hello.'),
        throwsA(
          isA<TtsException>().having(
            (e) => e.stage,
            'stage',
            TtsStage.synthesis,
          ),
        ),
      );
    });

    test('should_dispose_engine_after_idle_when_speak_text', () async {
      await service.speakText('Hello.');
      expect(engine.disposeCalls, 0);

      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(engine.disposeCalls, 1);
    });

    test('should_log_stages_without_text_content_when_speak_text', () async {
      await service.speakText('secret lesson text');

      expect(
        logger.messages.where((m) => m.startsWith('Piper speakText start')),
        isNotEmpty,
      );
      // Содержимое учебных данных в логи не попадает.
      expect(
        logger.messages.any((m) => m.contains('secret lesson text')),
        isFalse,
      );
    });
  });
}
