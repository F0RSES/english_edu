import 'dart:async';
import 'dart:typed_data';

import 'package:english_edu/core/logger.dart';
import 'package:english_edu/core/tts/kokoro_engine_port.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:kokoro_tts_flutter/kokoro_tts_flutter.dart';

/// Ассет модели Kokoro: int8-квантованная (Phase 66, ADR-064).
const kokoroModelAssetPath = 'assets/tts/kokoro/kokoro-v1.0.int8.onnx';

/// Ассет голосов Kokoro: JSON-подмножество voices-v1.0.bin.
const kokoroVoicesAssetPath = 'assets/tts/kokoro/voices.json';

/// Конфигурация движка Kokoro (Phase 67).
///
/// `isInt8` не включаем (дефолт false) при int8-модели — не ошибка: флаг
/// пакета управляет кастом ВЫХОДА, а не квантованием весов. Граф модели
/// проверен парсингом ONNX: выход `audio` имеет elem_type FLOAT (квантованы
/// только веса), а int8-путь пакета кастует сэмплы `as int` и падает на
/// синтезе.
const kokoroConfig = KokoroConfig(
  modelPath: kokoroModelAssetPath,
  voicesPath: kokoroVoicesAssetPath,
);

/// Порт плеера WAV: сервис не зависит от плагина воспроизведения.
abstract interface class AudioPlayerPort {
  /// Проигрывает WAV-байты до конца воспроизведения (или до [stop]).
  Future<void> playWav(Uint8List bytes);

  /// Останавливает воспроизведение.
  Future<void> stop();
}

/// Нейросетевой TTS Kokoro из локальных ассетов (Phase 66; 68 — изолят).
///
/// Тяжёлая работа движка (92-МБ модель, 14-МБ голоса, словари, инференс)
/// выполняется за [KokoroEnginePort] — в engine-изоляте, main-изолят не
/// блокируется. Движок инициализируется лениво при первом [speak] и
/// освобождается по idle-таймауту [_engineIdleTimeout], а также немедленно
/// через [disposeNow] (закрытие шторки, фон приложения). Повторный [speak]
/// в пределах таймаута переиспользует живую сессию.
///
/// Единый in-flight lock: параллельные [speak] игнорируются — повторный тап
/// не запускает вторую загрузку модели и не пишет во второй WAV.
/// Скорость приложения 0.1..1.0 (0.5 — норма) пересчитывается ×2 в шкалу
/// Kokoro 0.5..2.0 с clamp. Высота голоса Kokoro не управляется.
final class KokoroTtsService implements TtsService {
  /// Создаёт сервис; зависимости внедряются для тестируемости.
  ///
  /// [idleTimeout] — пауза без озвучки до автоматического dispose движка.
  KokoroTtsService({
    required KokoroEnginePort engine,
    required AudioPlayerPort player,
    required Logger logger,
    Duration idleTimeout = _engineIdleTimeout,
  }) : _engine = engine,
       _player = player,
       _logger = logger,
       _idleTimeout = idleTimeout;

  final KokoroEnginePort _engine;
  final AudioPlayerPort _player;
  final Logger _logger;
  final Duration _idleTimeout;

  /// Пауза без озвучки до автоматического освобождения движка (Phase 68).
  static const Duration _engineIdleTimeout = Duration(seconds: 60);

  /// Скорость по умолчанию в шкале приложения.
  static const double _defaultSpeed = 0.5;

  /// Множитель перевода скорости приложения в шкалу Kokoro.
  static const double _kokoroSpeedScale = 2;

  /// Минимальная скорость Kokoro (assert createTTS).
  static const double _minKokoroSpeed = 0.5;

  /// Максимальная скорость Kokoro (assert createTTS).
  static const double _maxKokoroSpeed = 2;

  bool _initialized = false;
  Future<void>? _initInFlight;
  Future<void>? _speakInFlight;
  Timer? _idleTimer;

  Future<void> _ensureInitialized() {
    if (_initialized) {
      return Future<void>.value();
    }
    // Единый in-flight init: параллельные вызовы ждут одну загрузку.
    return _initInFlight ??= _doInit();
  }

  Future<void> _doInit() async {
    _logger.info('Kokoro init start: model=$kokoroModelAssetPath');
    final watch = Stopwatch()..start();
    try {
      await _engine.initialize();
      _initialized = true;
      _logger.info('Kokoro init done in ${watch.elapsedMilliseconds}ms');
    } on Object catch (error, stack) {
      _logger.error('Kokoro init failed', error, stack);
      throw TtsException(TtsStage.init, error);
    } finally {
      _initInFlight = null;
    }
  }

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
    await _ensureInitialized();
    final kokoroSpeed = ((speed ?? _defaultSpeed) * _kokoroSpeedScale).clamp(
      _minKokoroSpeed,
      _maxKokoroSpeed,
    );
    final voiceId = voice ?? TtsVoice.defaultId;
    // Текст не логируется: содержимое учебных данных не уходит в логи.
    _logger.info(
      'Kokoro synthesis start: voice=$voiceId, speed=$kokoroSpeed, '
      'textLength=${text.length}',
    );
    final watch = Stopwatch()..start();
    final TtsResult result;
    try {
      result = await _engine.synthesize(
        text,
        voice: voiceId,
        speed: kokoroSpeed,
      );
    } on Object catch (error, stack) {
      _logger.error('Kokoro synthesis failed', error, stack);
      throw TtsException(TtsStage.synthesis, error);
    }
    _logger.info(
      'Kokoro synthesis done in ${watch.elapsedMilliseconds}ms: '
      'samples=${result.audio.length}',
    );
    final wav = encodeWav(result.toInt16PCM(), result.sampleRate);
    _logger.info('Kokoro playback start: wavBytes=${wav.length}');
    try {
      await _player.playWav(wav);
      _logger.info('Kokoro playback done');
    } on Object catch (error, stack) {
      _logger.error('Kokoro playback failed', error, stack);
      throw TtsException(TtsStage.playback, error);
    }
  }

  void _scheduleIdleDispose() {
    _idleTimer?.cancel();
    if (!_initialized) {
      return;
    }
    _idleTimer = Timer(_idleTimeout, () {
      unawaited(disposeNow());
    });
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> disposeNow() async {
    _idleTimer?.cancel();
    _idleTimer = null;
    await _player.stop();
    final inFlight = _speakInFlight;
    if (inFlight != null) {
      // Сессию нельзя закрывать во время инференса: ждём завершения.
      // Нативный инференс не отменяется (ограничение плагина).
      await inFlight.catchError((Object _) {});
    }
    if (!_initialized) {
      return;
    }
    _initialized = false;
    try {
      await _engine.dispose();
      _logger.info('Kokoro engine disposed');
    } on Object catch (error, stack) {
      _logger.warn('Kokoro dispose failed', error, stack);
    }
  }

  @override
  Future<List<String>> availableVoices() async {
    await _ensureInitialized();
    final voices = await _engine.availableVoices();
    _scheduleIdleDispose();
    return voices;
  }

  /// Кодирует PCM16 mono в WAV: 44-байтный заголовок RIFF + данные.
  static Uint8List encodeWav(Int16List samples, int sampleRate) {
    final dataSize = samples.length * 2;
    final bytes = Uint8List(44 + dataSize);
    final header = ByteData.sublistView(bytes, 0, 44);
    bytes
      ..setAll(0, 'RIFF'.codeUnits)
      ..setAll(8, 'WAVE'.codeUnits)
      ..setAll(12, 'fmt '.codeUnits)
      ..setAll(36, 'data'.codeUnits);
    header
      ..setUint32(4, 36 + dataSize, Endian.little)
      // Размер fmt-чанка для PCM.
      ..setUint32(16, 16, Endian.little)
      // Формат PCM (без сжатия).
      ..setUint16(20, 1, Endian.little)
      // Моно.
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, sampleRate, Endian.little)
      // Байт/с: sampleRate × каналы × байт на сэмпл.
      ..setUint32(28, sampleRate * 2, Endian.little)
      // Выравнивание блока: каналы × байт на сэмпл.
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(40, dataSize, Endian.little);
    final data = ByteData.sublistView(bytes, 44);
    for (var i = 0; i < samples.length; i++) {
      data.setInt16(i * 2, samples[i], Endian.little);
    }
    return bytes;
  }
}
