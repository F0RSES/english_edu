import 'package:flutter/material.dart';

/// Уникальная аватарка голоса магазина (Phase 74).
///
/// Иконка и цвет вычисляются по id товара в UI: domain-VO не зависит от
/// Flutter. Белая иконка на насыщенном фоне контрастна в тёмной и светлой
/// темах; неизвестный id — нейтральный fallback.
final class VoiceAvatar extends StatelessWidget {
  /// Создаёт аватарку голоса [itemId] диаметра [size].
  const VoiceAvatar({required this.itemId, required this.size, super.key});

  /// Id товара магазина (`voice_standard`, `voice_deep`, ...).
  final String itemId;

  /// Диаметр аватарки.
  final double size;

  static const Map<String, (IconData, Color)> _specs = {
    'voice_standard': (Icons.record_voice_over, Color(0xFF00897B)),
    'voice_deep': (Icons.face_3, Color(0xFF3949AB)),
    'voice_fast': (Icons.face_2, Color(0xFFD81B60)),
    'voice_british': (Icons.face, Color(0xFF8E24AA)),
    'voice_slow': (Icons.face_4, Color(0xFFEF6C00)),
    'voice_bryce': (Icons.face_5, Color(0xFF546E7A)),
    'voice_danny': (Icons.face_6, Color(0xFF6D4C41)),
  };

  @override
  Widget build(BuildContext context) {
    final spec = _specs[itemId] ?? (Icons.person, const Color(0xFF757575));
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: spec.$2,
      child: Icon(spec.$1, color: Colors.white, size: size * 0.55),
    );
  }
}
