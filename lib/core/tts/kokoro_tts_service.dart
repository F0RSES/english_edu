import 'dart:typed_data';

import 'package:english_edu/core/logger.dart';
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

/// Нейросетевой TTS Kokoro из локальных ассетов (Phase 66, ADR-064).
///
/// Движок инициализируется лениво при первом [speak]: модель int8 (~92 МБ)
/// копируется из ассетов во временный файл (требование flutter_onnxruntime),
/// голоса и словари фонемизации читаются из ассетов — сеть не нужна.
/// Синтез асинхронный: инференс ONNX выполняется на нативной стороне,
/// UI не блокируется. Скорость приложения 0.1..1.0 (0.5 — норма)
/// пересчитывается ×2 в шкалу Kokoro 0.5..2.0 (1.0 — норма) с clamp.
/// Высота голоса Kokoro не управляется — параметра pitch нет.
final class KokoroTtsService implements TtsService {
  /// Создаёт сервис; [engine], [player] и [logger] внедряются.
  KokoroTtsService({
    required Kokoro engine,
    required AudioPlayerPort player,
    required Logger logger,
  }) : _engine = engine,
       _player = player,
       _logger = logger;

  final Kokoro _engine;
  final AudioPlayerPort _player;
  final Logger _logger;

  /// Скорость по умолчанию в шкале приложения.
  static const double _defaultSpeed = 0.5;

  /// Множитель перевода скорости приложения в шкалу Kokoro.
  static const double _kokoroSpeedScale = 2;

  /// Минимальная скорость Kokoro (assert createTTS).
  static const double _minKokoroSpeed = 0.5;

  /// Максимальная скорость Kokoro (assert createTTS).
  static const double _maxKokoroSpeed = 2;

  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) {
      return;
    }
    _logger.info('Kokoro init start: model=$kokoroModelAssetPath');
    final watch = Stopwatch()..start();
    try {
      await _engine.initialize();
      _initialized = true;
      _logger.info('Kokoro init done in ${watch.elapsedMilliseconds}ms');
    } on Object catch (error, stack) {
      _logger.error('Kokoro init failed', error, stack);
      throw TtsException(TtsStage.init, error);
    }
  }

  @override
  Future<void> speak(String text, {String? voice, double? speed}) async {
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
      result = await _engine.createTTS(
        text: text,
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

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<List<String>> availableVoices() async {
    await _ensureInitialized();
    return _engine.availableVoices.keys.toList();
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
