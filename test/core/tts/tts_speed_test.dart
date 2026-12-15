import 'package:english_edu/core/tts/tts_speed.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ttsLengthScale', () {
    test('should_return_1_when_default_speed', () {
      expect(ttsDefaultSpeed, 0.5);
      expect(ttsLengthScale(ttsDefaultSpeed), 1.0);
    });

    test('should_convert_speed_when_08', () {
      // Шкала приложения 0.8 → скорость речи 1.6 → length_scale 1/1.6.
      expect(ttsLengthScale(0.8), closeTo(0.625, 1e-9));
    });

    test('should_clamp_to_slow_when_speed_below_range', () {
      expect(ttsLengthScale(0.1), 2.0);
      expect(ttsLengthScale(0), 2.0);
    });

    test('should_clamp_to_fast_when_speed_above_range', () {
      expect(ttsLengthScale(1), 0.5);
      expect(ttsLengthScale(2), 0.5);
    });
  });
}
