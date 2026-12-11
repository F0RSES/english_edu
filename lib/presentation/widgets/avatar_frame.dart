import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Толщина рамки аватара.
const _frameWidth = 3.0;

/// Отступ рамки: аватар сохраняет свой размер.
const _framePadding = 3.0;

/// Прозрачность свечения рамки.
const _glowAlpha = 0.45;

/// Радиус размытия свечения.
const _glowBlur = 8.0;

/// Радиус распространения свечения.
const _glowSpread = 1.0;

/// Рамка аватара из экипированного предмета магазина (Phase 57c, ADR-052).
///
/// Цвет — из hex-данных предмета (`ShopItem.data`); без экипированной рамки
/// ребёнок возвращается как есть. Padding сохраняет размер аватара.
class AvatarFrame extends ConsumerWidget {
  /// Оборачивает [child] в рамку, если она экипирована.
  const AvatarFrame({required this.child, super.key});

  /// Аватар (или любой виджет), который обрамляется.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Временное превью рамки (59c) важнее экипированной.
    final preview = ref.watch(shopPreviewProvider);
    final frame =
        (preview != null && preview.type == ShopItemType.avatarFrame
            ? preview
            : null) ??
        ref.watch(equippedItemsProvider).value?[ShopItemType.avatarFrame];
    if (frame == null) {
      return child;
    }
    final color = AppColors.fromHex(frame.data);
    return Container(
      key: const Key('avatar-frame'),
      padding: const EdgeInsets.all(_framePadding),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: _frameWidth),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: _glowAlpha),
            blurRadius: _glowBlur,
            spreadRadius: _glowSpread,
          ),
        ],
      ),
      child: child,
    );
  }
}
