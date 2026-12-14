import 'dart:isolate';
import 'dart:typed_data';

import 'package:english_edu/core/tts/isolate_kokoro_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Тестовый воркер: повторяет протокол engine-изолята, не трогает ассеты
/// и ONNX Runtime (нативный движок на хосте недоступен).
void _testWorker(Map<String, Object?> init) {
  final handshake = init['handshake'];
  if (handshake is! SendPort) {
    return;
  }
  final commands = ReceivePort();
  handshake.send(commands.sendPort);
  var disposed = 0;
  commands.listen((dynamic message) {
    if (message is! Map<String, Object?>) {
      return;
    }
    final id = message['id'];
    switch (message['cmd']) {
      case 'whoami':
        handshake.send({
          'id': id,
          'ok': true,
          'name': Isolate.current.debugName,
        });
      case 'speak':
        if (message['text'] == 'fail') {
          handshake.send({'id': id, 'ok': false, 'error': 'worker failure'});
          return;
        }
        final pcm = Float32List.fromList([0.25, -0.5, 0.75]);
        handshake.send({
          'id': id,
          'ok': true,
          'pcm': TransferableTypedData.fromList([pcm]),
          'sampleRate': 24000,
          'duration': 0.5,
          'phonemes': 'test',
        });
      case 'dispose':
        disposed++;
        handshake.send({'id': id, 'ok': true, 'disposed': disposed});
      default:
        handshake.send({'id': id, 'ok': true});
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late IsolateKokoroEngine engine;

  setUp(() {
    engine = IsolateKokoroEngine(worker: _testWorker);
    addTearDown(engine.shutdown);
  });

  test('should_run_worker_in_separate_isolate', () async {
    final name = await engine.isolateDebugName();

    expect(name, 'kokoro-engine');
    expect(name, isNot(Isolate.current.debugName));
  });

  test('should_transfer_pcm_when_synthesize', () async {
    final result = await engine.synthesize(
      'hello',
      voice: 'af_heart',
      speed: 1,
    );

    expect(result.audio.length, 3);
    expect(result.audio[0], closeTo(0.25, 1e-6));
    expect(result.audio[1], closeTo(-0.5, 1e-6));
    expect(result.audio[2], closeTo(0.75, 1e-6));
    expect(result.sampleRate, 24000);
    expect(result.phonemes, 'test');
  });

  test('should_keep_isolate_alive_after_dispose', () async {
    await engine.initialize();
    await engine.dispose();

    // Изолят жив: повторная команда проходит (сессия пересоздастся).
    expect(await engine.isolateDebugName(), 'kokoro-engine');
  });

  test('should_propagate_worker_error_when_synthesize_fails', () async {
    await expectLater(
      engine.synthesize('fail', voice: 'af_heart', speed: 1),
      throwsException,
    );
  });
}
