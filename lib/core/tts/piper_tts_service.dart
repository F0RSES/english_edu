import 'dart:async';

import 'package:english_edu/core/logger.dart';
import 'package:english_edu/core/tts/piper_engine_port.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/core/tts/tts_speed.dart';
import 'package:english_edu/core/tts/tts_text.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';

/// Голоса Piper в ассетах (Phase 70–74, ADR-069): только конфиги с
/// односимвольными ключами phoneme_id_map (контракт Rust-ядра char).
const List<String> piperVoiceIds = [
  'en_US-lessac-medium',
  'en_US-norman-medium',
  'en_US-ljspeech-medium',
  'en_GB-southern_english_female-low',
  'en_US-kristin-medium',
  'en_US-bryce-medium',
  'en_US-danny-low',
];

/// Ассет модели голоса: `assets/tts/piper/<id>.onnx`.
String piperModelAsset(String voiceId) => 'assets/tts/piper/$voiceId.onnx';

/// Ассет конфига голоса: `assets/tts/piper/<id>.onnx.json`.
String piperConfigAsset(String voiceId) =>
    'assets/tts/piper/$voiceId.onnx.json';

/// Нейросетевой TTS Piper из локальных ассетов (Phase 70, ADR-067).
///
/// Синтез и воспроизведение — в нативном движке пакета (его собственный
/// background-изолят), main-изолят не блокируется. Архитектура Phase 68
/// сохранена: ленивая загрузка голоса при первом [speak], единый in-flight
/// lock (повторный тап игнорируется), idle-dispose через [_engineIdleTimeout]
/// и немедленный [disposeNow] (фон приложения; закрытие шторки только
/// останавливает воспроизведение — Phase 74).
///
/// Скорость приложения 0.1..1.0 (0.5 — норма) переводится в
/// `inference.length_scale` конфига Piper через `ttsLengthScale` (обратная
/// величина: больше — медленнее). Воспроизведение внутри движка: этап
/// playback отдельно не диагностируется, его ошибки приходят как synthesis.
///
/// [speakText] (Phase 76b, ADR-073) — для длинных ответов: Markdown
/// очищается, текст делится на предложения и синтезируется последовательно;
/// новый вызов или [stop] отменяет предыдущую генерацию (generation-stop).
final class PiperTtsService implements TtsService {
  /// Создаёт сервис; зависимости внедряются для тестируемости.
  ///
  /// [idleTimeout] — пауза без озвучки до автоматического dispose движка.
  PiperTtsService({
    required PiperEnginePort engine,
    required Logger logger,
    Duration idleTimeout = _engineIdleTimeout,
  }) : _engine = engine,
       _logger = logger,
       _idleTimeout = idleTimeout;

  final PiperEnginePort _engine;
  final Logger _logger;
  final Duration _idleTimeout;

  /// Пауза без озвучки до автоматического освобождения движка (Phase 68).
  static const Duration _engineIdleTimeout = Duration(seconds: 60);

  Future<void>? _speakInFlight;
  Timer? _idleTimer;

  /// Поколение озвучки (Phase 76b): stop/disposeNow/новый speakText
  /// увеличивают счётчик, и цикл предложений предыдущего вызова завершается.
  int _generation = 0;

  @override
  Future<void> speak(String text, {String? voice, double? speed}) async {
    // Повторный тап во время работы игнорируется (Phase 68).
    if (_speakInFlight != null) {
      return;
    }
    _idleTimer?.cancel();
    final run = _doSpeak(text, voice: voice, speed: speed);
    _speakInFlight = run;
    try {
      await run;
    } finally {
      _speakInFlight = null;
      _scheduleIdleDispose();
    }
  }

  Future<void> _doSpeak(String text, {String? voice, double? speed}) async {
    final voiceId = voice ?? TtsVoice.defaultId;
    if (!piperVoiceIds.contains(voiceId)) {
      throw TtsException(
        TtsStage.init,
        ArgumentError.value(voiceId, 'voice', 'unknown Piper voice'),
      );
    }
    final lengthScale = ttsLengthScale(speed ?? ttsDefaultSpeed);
    // Текст не логируется: содержимое учебных данных не уходит в логи.
    _logger.info(
      'Piper speak start: voice=$voiceId, lengthScale=$lengthScale, '
      'textLength=${text.length}',
    );
    final watch = Stopwatch()..start();
    try {
      await _engine.loadVoice(
        modelAsset: piperModelAsset(voiceId),
        configAsset: piperConfigAsset(voiceId),
        lengthScale: lengthScale,
      );
    } on Object catch (error, stack) {
      _logger.error('Piper init failed', error, stack);
      throw TtsException(TtsStage.init, error);
    }
    try {
      await _engine.speak(text);
    } on Object catch (error, stack) {
      _logger.error('Piper synthesis failed', error, stack);
      throw TtsException(TtsStage.synthesis, error);
    }
    _logger.info('Piper speak done in ${watch.elapsedMilliseconds}ms');
  }

  @override
  Future<void> speakText(String text, {String? voiceId, double? speed}) async {
    // Новый вызов отменяет предыдущую генерацию (generation-stop, 76b):
    // stop прерывает текущий синтез/воспроизведение, цикл предложений
    // прошлого вызова завершается на ближайшей проверке поколения.
    _generation++;
    final generation = _generation;
    await _engine.stop();
    final previous = _speakInFlight;
    if (previous != null) {
      await previous.catchError((Object _) {});
    }
    if (generation != _generation) {
      // Более новый вызов или stop уже перехватил управление.
      return;
    }
    _idleTimer?.cancel();
    final run = _doSpeakText(
      text,
      voiceId: voiceId,
      speed: speed,
      generation: generation,
    );
    _speakInFlight = run;
    try {
      await run;
    } finally {
      if (identical(_speakInFlight, run)) {
        _speakInFlight = null;
        _scheduleIdleDispose();
      }
    }
  }

  Future<void> _doSpeakText(
    String text, {
    required String? voiceId,
    required double? speed,
    required int generation,
  }) async {
    final voice = voiceId ?? TtsVoice.defaultId;
    if (!piperVoiceIds.contains(voice)) {
      throw TtsException(
        TtsStage.init,
        ArgumentError.value(voice, 'voice', 'unknown Piper voice'),
      );
    }
    final sentences = splitTtsSentences(stripMarkdownForTts(text));
    if (sentences.isEmpty) {
      return;
    }
    final lengthScale = ttsLengthScale(speed ?? ttsDefaultSpeed);
    // Текст не логируется: содержимое учебных данных не уходит в логи.
    _logger.info(
      'Piper speakText start: voice=$voice, lengthScale=$lengthScale, '
      'sentences=${sentences.length}',
    );
    final watch = Stopwatch()..start();
    try {
      await _engine.loadVoice(
        modelAsset: piperModelAsset(voice),
        configAsset: piperConfigAsset(voice),
        lengthScale: lengthScale,
      );
    } on Object catch (error, stack) {
      _logger.error('Piper init failed', error, stack);
      throw TtsException(TtsStage.init, error);
    }
    for (final sentence in sentences) {
      if (generation != _generation) {
        // Отменено stop() или более новым вызовом: остаток не произносим.
        return;
      }
      try {
        await _engine.speak(sentence);
      } on Object catch (error, stack) {
        _logger.error('Piper synthesis failed', error, stack);
        throw TtsException(TtsStage.synthesis, error);
      }
    }
    _logger.info('Piper speakText done in ${watch.elapsedMilliseconds}ms');
  }

  void _scheduleIdleDispose() {
    _idleTimer?.cancel();
    _idleTimer = Timer(_idleTimeout, () {
      unawaited(disposeNow());
    });
  }

  @override
  Future<void> stop() {
    // Инвалидация поколения: цикл speakText не продолжает следующие
    // предложения после остановки (76b).
    _generation++;
    return _engine.stop();
  }

  @override
  Future<void> disposeNow() async {
    _generation++;
    _idleTimer?.cancel();
    _idleTimer = null;
    await _engine.stop();
    final inFlight = _speakInFlight;
    if (inFlight != null) {
      // Экземпляр нельзя освобождать во время синтеза: ждём завершения.
      await inFlight.catchError((Object _) {});
    }
    try {
      await _engine.disposeAll();
      _logger.info('Piper engine disposed');
    } on Object catch (error, stack) {
      _logger.warn('Piper dispose failed', error, stack);
    }
  }

  @override
  Future<List<String>> availableVoices() async => piperVoiceIds;
}
