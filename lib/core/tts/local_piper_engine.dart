import 'dart:convert';
import 'dart:io';

import 'package:english_edu/core/tts/piper_engine_port.dart';
import 'package:flutter/services.dart';
import 'package:flutter_piper_tts/flutter_piper_tts.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Движок Piper из локальных ассетов (Phase 70, ADR-067).
///
/// Модель и конфиг копируются в application support directory один раз на
/// установку (атомарно: tmp + rename). Производный конфиг с нужным
/// `inference.length_scale` пишется на каждую скорость — нативный код
/// читает его при создании экземпляра. Экземпляры кэшируются по модели
/// (не больше одного на голос — память); смена скорости пересоздаёт
/// экземпляр. Синтез и воспроизведение — внутри пакета, в его собственном
/// background-изоляте; main-изолят не блокируется.
final class LocalPiperEngine implements PiperEnginePort {
  final Map<String, _CachedVoice> _cache = {};
  _CachedVoice? _current;

  @override
  Future<void> loadVoice({
    required String modelAsset,
    required String configAsset,
    required double lengthScale,
  }) async {
    final cached = _cache[modelAsset];
    if (cached != null && cached.lengthScale == lengthScale) {
      _current = cached;
      return;
    }
    final dir = Directory(
      p.join((await getApplicationSupportDirectory()).path, 'piper'),
    );
    await dir.create(recursive: true);
    final modelFile = File(p.join(dir.path, p.basename(modelAsset)));
    if (!modelFile.existsSync()) {
      await _copyAsset(modelAsset, modelFile);
    }
    final voiceId = p.basenameWithoutExtension(modelAsset);
    final configFile = File(
      p.join(dir.path, '$voiceId.ls$lengthScale.onnx.json'),
    );
    if (!configFile.existsSync()) {
      await _writeConfig(configAsset, configFile, lengthScale);
    }
    await cached?.tts.dispose();
    _cache.remove(modelAsset);
    final tts = await PiperTTS.create(
      modelPath: modelFile.path,
      configPath: configFile.path,
    );
    final entry = _CachedVoice(tts, lengthScale);
    _cache[modelAsset] = entry;
    _current = entry;
  }

  @override
  Future<void> speak(String text) async {
    final current = _current;
    if (current == null) {
      throw StateError('Piper voice is not loaded');
    }
    await current.tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _current?.tts.stop();
  }

  @override
  Future<void> disposeAll() async {
    _current = null;
    for (final entry in _cache.values) {
      await entry.tts.dispose();
    }
    _cache.clear();
  }

  /// Копия ассета в файл атомарно: процесс может умереть на середине
  /// записи, битый файл иначе остался бы навсегда (existsSync-проверка).
  Future<void> _copyAsset(String asset, File target) async {
    final data = await rootBundle.load(asset);
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    await tmp.rename(target.path);
  }

  /// Пишет производный конфиг: `inference.length_scale` — стандартный
  /// параметр скорости Piper (больше — медленнее), читается нативным кодом.
  Future<void> _writeConfig(
    String asset,
    File target,
    double lengthScale,
  ) async {
    final config = jsonDecode(await rootBundle.loadString(asset));
    if (config is! Map<String, dynamic>) {
      throw FormatException('unexpected Piper config format', asset);
    }
    final inference = config['inference'];
    if (inference is! Map<String, dynamic>) {
      throw FormatException('Piper config has no inference section', asset);
    }
    inference['length_scale'] = lengthScale;
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(jsonEncode(config), flush: true);
    await tmp.rename(target.path);
  }
}

final class _CachedVoice {
  _CachedVoice(this.tts, this.lengthScale);

  final PiperTTS tts;
  final double lengthScale;
}
