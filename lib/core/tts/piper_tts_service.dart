import 'dart:async';

import 'package:english_edu/core/logger.dart';
import 'package:english_edu/core/tts/piper_engine_port.dart';
import 'package:english_edu/core/tts/tts_service.dart';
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
/// Скорость приложения 0.1..1.0 (0.5 — норма) ×2 → шкала 0.5..2.0 с clamp,
/// затем в `inference.length_scale` конфига Piper (обратная величина:
/// больше — медленнее). Воспроизведение внутри движка: этап playback
/// отдельно не диагностируется, его ошибки приходят как synthesis.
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

  /// Скорость по умолчанию в шкале приложения.
  static const double _defaultSpeed = 0.5;

  /// Множитель перевода скорости приложения в шкалу скорости речи.
  static const double _speedScale = 2;

  /// Минимальная скорость речи (clamp, как в Kokoro Phase 66).
  static const double _minRate = 0.5;

  /// Максимальная скорость речи.
  static const double _maxRate = 2;

  Future<void>? _speakInFlight;
  Timer? _idleTimer;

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
    final rate = ((speed ?? _defaultSpeed) * _speedScale).clamp(
      _minRate,
      _maxRate,
    );
    final lengthScale = 1 / rate;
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

  void _scheduleIdleDispose() {
    _idleTimer?.cancel();
    _idleTimer = Timer(_idleTimeout, () {
      unawaited(disposeNow());
    });
  }

  @override
  Future<void> stop() => _engine.stop();

  @override
  Future<void> disposeNow() async {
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
