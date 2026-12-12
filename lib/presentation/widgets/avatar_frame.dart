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
/// Цвет — из hex-данных предмета (`ShopItem.data`). Padding и DecoratedBox
/// всегда присутствуют в дереве (63a): включение/выключение рамки не меняет
/// глубину поддерева и не пересоздаёт ребёнка — аватар не мерцает.
class AvatarFrame extends ConsumerWidget {
  /// Оборачивает [child] в рамку, если она экипирована и [enabled].
  const AvatarFrame({required this.child, this.enabled = true, super.key});

  /// Аватар (или любой виджет), который обрамляется.
  final Widget child;

  /// false — рамка не рисуется: превью магазина рисует свою (60a).
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final frame = enabled
        ? (ref.watch(equippedItemsProvider).value?[ShopItemType.avatarFrame])
        : null;
    final color = frame == null ? null : AppColors.fromHex(frame.data);
    return Padding(
      padding: EdgeInsets.all(color == null ? 0 : _framePadding),
      child: DecoratedBox(
        key: const Key('avatar-frame'),
        decoration: color == null
            ? const BoxDecoration()
            : BoxDecoration(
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
      ),
    );
  }
}
