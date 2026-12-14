import 'dart:isolate';
import 'dart:typed_data';

import 'package:english_edu/core/tts/isolate_kokoro_engine.dart';
import 'package:flutter/services.dart';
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

/// Воркер регрессии Phase 69 (BL-159, ADR-066): проверяет именно упавшее
/// выражение — `ServicesBinding.instance` в background-изоляте (краш:
/// `BindingBase.checkInstance` → `instance!` при загрузке ассетов Kokoro).
///
/// Ограничение хоста: flutter_tester не маршрутизирует платформенные
/// сообщения в background-изоляты — ответы движка не приходят даже для
/// чистого `BackgroundIsolateBinaryMessenger.send('flutter/assets', …)`.
/// Поэтому `rootBundle.loadString` в воркере проверяется только на
/// устройстве (QA); здесь — доступность binding и мессенджер-обёртка,
/// синхронно, без обращения к каналам. `withServices: false` воспроизводит
/// исходное падение.
void _servicesProbeWorker(Map<String, Object?> init) {
  final reply = init['reply'];
  if (reply is! SendPort) {
    return;
  }
  final token = init['token'];
  if (token is! RootIsolateToken) {
    reply.send({'ok': false, 'error': 'no root isolate token'});
    return;
  }
  final withServices = init['withServices'] == true;
  try {
    BackgroundIsolateBinaryMessenger.ensureInitialized(token);
    if (withServices) {
      initKokoroWorkerServices(token);
    }
    // Упавшее выражение: rootBundle.loadString → ServicesBinding.instance.
    // Обёртка воркера: setMessageHandler — no-op (SDK-мессенджер бросил бы
    // UnsupportedError); тип проверяется в тесте по имени из toString.
    final messenger = ServicesBinding.instance.defaultBinaryMessenger
      ..setMessageHandler('phase69-probe', null);
    reply.send({'ok': true, 'messenger': '$messenger'});
  } on Object catch (error) {
    reply.send({'ok': false, 'error': '$error'});
  }
}

/// Спавнит воркер-зонд и ждёт ответ (timeout — защита от зависания).
Future<Map<String, Object?>> _spawnServicesProbe({
  required bool withServices,
}) async {
  final responses = ReceivePort();
  final isolate = await Isolate.spawn(_servicesProbeWorker, {
    'reply': responses.sendPort,
    'token': ServicesBinding.rootIsolateToken,
    'withServices': withServices,
  }, debugName: 'kokoro-services-regression');
  addTearDown(() {
    isolate.kill(priority: Isolate.immediate);
    responses.close();
  });
  final message = await responses.first.timeout(const Duration(seconds: 30));
  if (message is! Map<String, Object?>) {
    throw StateError('unexpected worker reply: $message');
  }
  return message;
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

  test(
    'should_initialize_services_binding_in_worker_isolate_when_init_called',
    () async {
      final reply = await _spawnServicesProbe(withServices: true);

      expect(reply['ok'], true, reason: '$reply');
      // createBinaryMessenger() вернул обёртку воркера, а не SDK-мессенджер.
      expect('${reply['messenger']}', contains('_IsolateMessenger'));
    },
  );

  test('should_fail_services_binding_access_when_init_not_called', () async {
    final reply = await _spawnServicesProbe(withServices: false);

    // В debug — FlutterError checkInstance; в release тот же путь —
    // голый `instance!` («Null check operator used on a null value»).
    expect(reply['ok'], false);
    expect(
      '${reply['error']}',
      contains('Binding has not yet been initialized'),
    );
  });
}
