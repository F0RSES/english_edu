import 'dart:async';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:english_edu/core/tts/kokoro_engine_port.dart';
import 'package:english_edu/core/tts/kokoro_tts_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:kokoro_tts_flutter/kokoro_tts_flutter.dart';

/// Команды воркеру изолята.
const String _cmdInit = 'init';
const String _cmdSpeak = 'speak';
const String _cmdVoices = 'voices';
const String _cmdDispose = 'dispose';
const String _cmdWhoAmI = 'whoami';

/// Engine-изолят Kokoro (Phase 68, ADR-065).
///
/// Долгоживущий изолят владеет движком: загрузка 92-МБ модели, разбор
/// 14-МБ voices.json, словари malsami, фонемизация и инференс выполняются
/// вне main-изолята — UI не блокируется. Внутри изолята инициализируются
/// [BackgroundIsolateBinaryMessenger] и минимальный ServicesBinding
/// ([initKokoroWorkerServices]), поэтому rootBundle, path_provider и
/// каналы плагинов работают там. PCM возвращается через
/// [TransferableTypedData] без копии; WAV и воспроизведение — на main.
///
/// Команды обрабатываются последовательно (очередь внутри воркера).
/// Ошибки воркера пробрасываются на main как Exception с текстом причины.
final class IsolateKokoroEngine implements KokoroEnginePort {
  /// Создаёт порт; [worker] внедряется тестами (top-level функция).
  IsolateKokoroEngine({void Function(Map<String, Object?> init)? worker})
    : _worker = worker ?? kokoroIsolateWorker;

  final void Function(Map<String, Object?> init) _worker;

  ReceivePort? _responses;
  StreamSubscription<dynamic>? _subscription;
  ReceivePort? _onExit;
  Isolate? _isolate;
  SendPort? _commands;
  Completer<void>? _spawned;
  int _nextId = 0;
  final Map<int, Completer<Map<String, Object?>>> _pending = {};

  Future<void> _ensureSpawned() {
    final existing = _spawned;
    if (existing != null) {
      return existing.future;
    }
    final spawned = Completer<void>();
    _spawned = spawned;
    unawaited(_spawn(spawned));
    return spawned.future;
  }

  Future<void> _spawn(Completer<void> spawned) async {
    try {
      final responses = ReceivePort();
      _responses = responses;
      _subscription = responses.listen(_onMessage);
      final token = ServicesBinding.rootIsolateToken;
      if (token == null) {
        throw StateError('root isolate token is unavailable');
      }
      final onExit = ReceivePort();
      _onExit = onExit;
      onExit.listen((_) => _failAllPending('engine isolate exited'));
      _isolate = await Isolate.spawn(
        _worker,
        {
          'handshake': responses.sendPort,
          'token': token,
          'model': kokoroModelAssetPath,
          'voices': kokoroVoicesAssetPath,
        },
        debugName: 'kokoro-engine',
        onExit: onExit.sendPort,
      );
      // Spawn завершится handshake-сообщением воркера (его SendPort).
    } on Object catch (error) {
      spawned.completeError(error);
      _spawned = null;
    }
  }

  void _onMessage(dynamic message) {
    if (message is SendPort) {
      _commands = message;
      final spawned = _spawned;
      if (spawned != null && !spawned.isCompleted) {
        spawned.complete();
      }
      return;
    }
    if (message is Map<String, Object?>) {
      final id = message['id'];
      if (id is int) {
        final pending = _pending.remove(id);
        if (pending != null && !pending.isCompleted) {
          pending.complete(message);
        }
      }
    }
  }

  void _failAllPending(String reason) {
    for (final pending in _pending.values) {
      if (!pending.isCompleted) {
        pending.completeError(StateError(reason));
      }
    }
    _pending.clear();
    _commands = null;
    _spawned = null;
  }

  Future<Map<String, Object?>> _send(
    String command, [
    Map<String, Object?> args = const {},
  ]) async {
    await _ensureSpawned();
    final commands = _commands;
    if (commands == null) {
      throw StateError('engine isolate is not running');
    }
    final id = _nextId++;
    final pending = Completer<Map<String, Object?>>();
    _pending[id] = pending;
    commands.send({'id': id, 'cmd': command, ...args});
    final reply = await pending.future;
    if (reply['ok'] != true) {
      throw Exception(reply['error'] ?? 'unknown engine error');
    }
    return reply;
  }

  @override
  Future<void> initialize() => _send(_cmdInit);

  @override
  Future<TtsResult> synthesize(
    String text, {
    required String voice,
    required double speed,
  }) async {
    final reply = await _send(_cmdSpeak, {
      'text': text,
      'voice': voice,
      'speed': speed,
    });
    final transfer = reply['pcm'];
    if (transfer is! TransferableTypedData) {
      throw Exception('engine returned no PCM');
    }
    return TtsResult(
      audio: transfer.materialize().asFloat32List(),
      sampleRate: reply['sampleRate']! as int,
      duration: (reply['duration']! as num).toDouble(),
      phonemes: '${reply['phonemes']}',
    );
  }

  @override
  Future<List<String>> availableVoices() async {
    final reply = await _send(_cmdVoices);
    final names = reply['voices'];
    return names is List ? names.cast<String>() : const [];
  }

  @override
  Future<void> dispose() => _send(_cmdDispose);

  /// Имя изолята воркера — диагностика и тесты (Phase 68).
  Future<String> isolateDebugName() async {
    final reply = await _send(_cmdWhoAmI);
    return '${reply['name']}';
  }

  /// Останавливает воркер и закрывает порты (teardown приложения/тестов).
  void shutdown() {
    _failAllPending('engine shut down');
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    unawaited(_subscription?.cancel());
    _responses?.close();
    _onExit?.close();
    _commands = null;
  }
}

/// Инициализирует сервисы Flutter в background-изоляте воркера (Phase 69).
///
/// [BackgroundIsolateBinaryMessenger.ensureInitialized] регистрирует только
/// мессенджер: `rootBundle` обращается к `ServicesBinding.instance`, который
/// в background-изоляте не создан — `BindingBase.checkInstance` завершается
/// `instance!` (в release assert вырезан) и падает с «Null check operator
/// used on a null value». Создаёт минимальный binding, чей мессенджер
/// делегирует в [BackgroundIsolateBinaryMessenger]. Вызывать только внутри
/// воркера; идемпотентна (повторный вызов ничего не делает).
///
/// Ограничение хоста: flutter_tester не маршрутизирует ответы платформенных
/// каналов в background-изоляты, поэтому полная загрузка ассетов проверяется
/// только на устройстве (ADR-066).
void initKokoroWorkerServices(RootIsolateToken token) {
  if (_workerBinding != null) {
    return;
  }
  BackgroundIsolateBinaryMessenger.ensureInitialized(token);
  _workerBinding = _WorkerBinding();
}

/// Binding воркера — изолят-локальный синглтон (паттерн `_instance` SDK):
/// BindingBase допускает один binding на изолят, guard защищает от повторного
/// создания.
_WorkerBinding? _workerBinding;

/// Минимальный binding воркера: rootBundle и каналы без UI.
///
/// [SchedulerBinding] обязателен: `mixin ServicesBinding on BindingBase,
/// SchedulerBinding` (services/binding.dart); кадровые колбэки движок в
/// background-изоляте не вызывает, его initInstances безопасен.
final class _WorkerBinding extends BindingBase
    with SchedulerBinding, ServicesBinding {
  @override
  void initInstances() {
    try {
      super.initInstances();
      // UnsupportedError — документированный отказ SDK регистрировать
      // входящие хендлеры в background-изоляте, не баг приложения; ловим
      // узко вокруг initInstances, обоснование — ADR-066.
      // ignore: avoid_catching_errors
    } on UnsupportedError {
      // UnsupportedError здесь — документированный отказ SDK, не баг
      // приложения (обоснование подавления — ADR-066). В background-изоляте
      // каналы резолвятся в BackgroundIsolateBinaryMessenger
      // (_findBinaryMessenger, platform_channel.dart), который запрещает
      // setMessageHandler. initInstances обрывается на первой регистрации
      // системного хендлера (RestorationManager). К этому моменту
      // ServicesBinding._instance и defaultBinaryMessenger уже установлены —
      // rootBundle работает. Входящие хендлеры воркеру не нужны: сообщения
      // платформы всегда идут в root-изолят.
    }
  }

  @override
  BinaryMessenger createBinaryMessenger() => const _IsolateMessenger();

  @override
  void addTimingsCallback(TimingsCallback callback) {
    // Нативный SetNeedsReportTimings доступен только root-изоляту, а
    // SchedulerBinding.initInstances зовёт его в debug/profile. Воркер не
    // рендерит кадры — frame timings ему не нужны.
  }

  @override
  void readInitialLifecycleStateFromNativeWindow() {
    // Движок заполняет initialLifecycleState (late String) только в
    // root-изоляте: чтение здесь дало бы LateInitializationError.
  }
}

/// Мессенджер воркера: send — в [BackgroundIsolateBinaryMessenger],
/// регистрация входящих хендлеров — no-op.
///
/// ServicesBinding.initInstances регистрирует системные хендлеры
/// (SystemChannels, TextInput, RestorationManager), а SDK запрещает
/// setMessageHandler в background-изоляте (UnsupportedError) — глушим.
final class _IsolateMessenger extends BinaryMessenger {
  const _IsolateMessenger();

  @override
  Future<ByteData?>? send(String channel, ByteData? message) =>
      BackgroundIsolateBinaryMessenger.instance.send(channel, message);

  @override
  void setMessageHandler(String channel, MessageHandler? handler) {
    // Входящие сообщения платформенных каналов всегда идут в root-изолят.
  }

  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    ui.PlatformMessageResponseCallback? callback,
  ) {
    throw UnimplementedError('handlePlatformMessage is deprecated.');
  }
}

/// Воркер engine-изолята: владеет Kokoro, команды выполняет последовательно.
///
/// Top-level функция: замыкания через `Isolate.spawn` не передаются.
/// Первым сообщением отправляет свой SendPort (handshake), затем отвечает
/// на команды через порт main-изолята. После dispose ссылка на движок
/// обнуляется: словари malsami и голоса тоже освобождаются GC.
void kokoroIsolateWorker(Map<String, Object?> init) {
  final handshake = init['handshake'];
  if (handshake is! SendPort) {
    return;
  }
  final token = init['token'];
  if (token is RootIsolateToken) {
    BackgroundIsolateBinaryMessenger.ensureInitialized(token);
    initKokoroWorkerServices(token);
  }
  final commands = ReceivePort();
  handshake.send(commands.sendPort);

  Kokoro? kokoro;
  var queue = Future<void>.value();

  Future<void> handle(Map<String, Object?> message) async {
    final id = message['id'];
    try {
      switch (message['cmd']) {
        case _cmdInit:
          kokoro ??= Kokoro(
            KokoroConfig(
              modelPath: '${init['model']}',
              voicesPath: '${init['voices']}',
            ),
          );
          await kokoro!.initialize();
          handshake.send({'id': id, 'ok': true});
        case _cmdSpeak:
          final engine = kokoro;
          if (engine == null) {
            throw StateError('engine not initialized');
          }
          final result = await engine.createTTS(
            text: '${message['text']}',
            voice: '${message['voice']}',
            speed: (message['speed']! as num).toDouble(),
          );
          final pcm = Float32List.fromList(
            result.audio.map((sample) => sample.toDouble()).toList(),
          );
          handshake.send({
            'id': id,
            'ok': true,
            'pcm': TransferableTypedData.fromList([pcm]),
            'sampleRate': result.sampleRate,
            'duration': result.duration,
            'phonemes': result.phonemes,
          });
        case _cmdVoices:
          handshake.send({
            'id': id,
            'ok': true,
            'voices': kokoro?.availableVoices.keys.toList() ?? <String>[],
          });
        case _cmdDispose:
          await kokoro?.dispose();
          kokoro = null;
          handshake.send({'id': id, 'ok': true});
        case _cmdWhoAmI:
          handshake.send({
            'id': id,
            'ok': true,
            'name': Isolate.current.debugName,
          });
        default:
          handshake.send({'id': id, 'ok': false, 'error': 'unknown command'});
      }
    } on Object catch (error, stack) {
      handshake.send({
        'id': id,
        'ok': false,
        'error': '$error',
        'stack': '$stack',
      });
    }
  }

  commands.listen((dynamic message) {
    if (message is! Map<String, Object?>) {
      return;
    }
    queue = queue.then((_) => handle(message));
  });
}
