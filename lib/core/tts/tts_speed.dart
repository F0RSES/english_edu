/// Пересчёт скорости речи для Piper (Phase 76b, ADR-073; логика Phase 70).
///
/// Публичная чистая функция: переиспользуется сервисом и голосовым режимом
/// Phase 76c.
library;

/// Скорость по умолчанию в шкале приложения (0.5 — нормальная речь).
const double ttsDefaultSpeed = 0.5;

/// Множитель перевода скорости приложения в шкалу скорости речи.
const double _speedScale = 2;

/// Минимальная скорость речи (clamp, как в Kokoro Phase 66).
const double _minRate = 0.5;

/// Максимальная скорость речи.
const double _maxRate = 2;

/// Переводит скорость приложения [speed] (0.1..1.0, 0.5 — норма) в
/// `inference.length_scale` конфига Piper.
///
/// Скорость ×2 → шкала 0.5..2.0 с clamp, затем обратная величина:
/// больше length_scale — медленнее речь.
double ttsLengthScale(double speed) {
  final rate = (speed * _speedScale).clamp(_minRate, _maxRate);
  return 1 / rate;
}
