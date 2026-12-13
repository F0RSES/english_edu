import 'dart:io';
import 'dart:typed_data';

import 'package:english_edu/core/tts/kokoro_tts_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

/// Плеер WAV поверх just_audio (Phase 66, ADR-064).
///
/// Байты пишутся во временный файл и проигрываются до конца: у just_audio
/// нет надёжного источника из байтов, файл — поддерживаемый путь на всех
/// платформах. Плеер создаётся лениво при первом воспроизведении, чтобы
/// создание провайдера не требовало платформенного канала (тесты).
final class JustAudioWavPlayer implements AudioPlayerPort {
  AudioPlayer? _player;

  /// Имя временного WAV-файла (перезаписывается на каждый speak).
  static const String _fileName = 'kokoro_tts.wav';

  AudioPlayer get _audio => _player ??= AudioPlayer();

  @override
  Future<void> playWav(Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$_fileName');
    await file.writeAsBytes(bytes, flush: true);
    await _audio.setFilePath(file.path);
    await _audio.play();
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
  }
}
