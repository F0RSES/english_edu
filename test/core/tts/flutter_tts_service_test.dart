import 'package:english_edu/core/tts/tts_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter_tts');
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'getVoices') {
            return [
              {'name': 'en-us-x-sfg#female_1-local', 'locale': 'en-US'},
              {'name': 'en-gb-x-gbg#female_1-local', 'locale': 'en-GB'},
            ];
          }
          return 1;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  MethodCall callOf(String method) =>
      calls.firstWhere((c) => c.method == method);

  /// Текст speak: на Android плагин шлёт map, на остальных платформах —
  /// строку; тест не должен зависеть от хоста.
  String spokenText() {
    final args = callOf('speak').arguments;
    if (args is Map) {
      return '${args['text']}';
    }
    return '$args';
  }

  test('should_scale_speed_x2_and_set_pitch_when_android', () async {
    final service = FlutterTtsService(FlutterTts(), isAndroid: true);

    await service.speak('hello', voice: 'en-GB', speed: 0.5, pitch: 0.5);

    expect(callOf('setLanguage').arguments, 'en-GB');
    expect(callOf('setSpeechRate').arguments, 1.0);
    expect(callOf('setPitch').arguments, 0.5);
    expect(spokenText(), 'hello');
  });

  test('should_keep_app_speed_scale_when_ios', () async {
    final service = FlutterTtsService(FlutterTts(), isAndroid: false);

    await service.speak('hello', speed: 0.5);

    expect(callOf('setSpeechRate').arguments, 0.5);
  });

  test('should_use_defaults_when_params_omitted', () async {
    final service = FlutterTtsService(FlutterTts(), isAndroid: true);

    await service.speak('hello');

    expect(callOf('setLanguage').arguments, 'en-US');
    expect(callOf('setSpeechRate').arguments, 1.0);
    expect(callOf('setPitch').arguments, 1.0);
  });

  test('should_clamp_rate_and_pitch_when_out_of_range', () async {
    final service = FlutterTtsService(FlutterTts(), isAndroid: true);

    await service.speak('hello', speed: 1, pitch: 3);
    expect(callOf('setSpeechRate').arguments, 2.0);
    expect(callOf('setPitch').arguments, 2.0);

    calls.clear();
    await service.speak('hello', speed: 0, pitch: 0.1);
    expect(callOf('setSpeechRate').arguments, 0.1);
    expect(callOf('setPitch').arguments, 0.5);
  });

  test('should_configure_before_speak_when_called', () async {
    final service = FlutterTtsService(FlutterTts(), isAndroid: true);

    await service.speak('hello');

    final methods = calls.map((c) => c.method).toList();
    final speakAt = methods.indexOf('speak');
    expect(methods.indexOf('setLanguage'), lessThan(speakAt));
    expect(methods.indexOf('setSpeechRate'), lessThan(speakAt));
    expect(methods.indexOf('setPitch'), lessThan(speakAt));
  });

  test('should_stop_when_stop_called', () async {
    final service = FlutterTtsService(FlutterTts(), isAndroid: true);

    await service.stop();

    expect(calls.map((c) => c.method), contains('stop'));
  });

  test('should_return_voice_names_when_platform_lists_them', () async {
    final service = FlutterTtsService(FlutterTts(), isAndroid: true);

    expect(await service.availableVoices(), [
      'en-us-x-sfg#female_1-local',
      'en-gb-x-gbg#female_1-local',
    ]);
  });

  test('should_return_empty_when_platform_response_not_list', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
    final service = FlutterTtsService(FlutterTts(), isAndroid: true);

    expect(await service.availableVoices(), isEmpty);
  });
}
