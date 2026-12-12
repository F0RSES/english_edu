import 'dart:async';

import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/purchase_result.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:english_edu/presentation/widgets/shop_chat_preview_dialog.dart';
import 'package:english_edu/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Образец шрифта/цвета в шторке и на карточках витрины (Phase 60b).
const _sampleText = 'Aa';

/// Размер образца шрифта/цвета в шторке.
const _sheetSampleFontSize = 48.0;

/// Размер аватара в превью рамки.
const _previewAvatarSize = 96.0;

/// Скругление мини-макета темы (Phase 60a).
const _mockupRadius = 12.0;

/// Высота имитации AppBar в мини-макете темы.
const _mockupAppBarHeight = 24.0;

/// Текст-образец в мини-макете темы.
const _themeSampleText = 'Aa Bb Cc';

/// Шторка осмотра предмета магазина (Phase 59c, ADR-056; 60a, ADR-057;
/// 60b, ADR-058).
///
/// Показывает, как предмет выглядит: рамка — аватар пользователя в рамке,
/// тема — мини-макет главного экрана, шрифт/цвет — образец «Aa».
/// «Попробовать» для рамки/темы переключает превью локально внутри шторки
/// («Сбросить» возвращает экипированное), для шрифта/цвета открывает макет
/// чата поверх экрана. Без записи в БД и без изменения глобальной темы;
/// закрытие шторки ничего не меняет в UI.
class ShopItemPreviewSheet extends ConsumerStatefulWidget {
  /// Создаёт шторку осмотра [item].
  const ShopItemPreviewSheet({
    required this.item,
    required this.lang,
    super.key,
  });

  /// Осматриваемый предмет.
  final ShopItem item;

  /// Язык интерфейса.
  final AppLanguage lang;

  @override
  ConsumerState<ShopItemPreviewSheet> createState() =>
      _ShopItemPreviewSheetState();
}

class _ShopItemPreviewSheetState extends ConsumerState<ShopItemPreviewSheet> {
  /// Локальное превью (60a): true — выбранный предмет, false — текущий
  /// экипированный. Состояние живёт только внутри шторки.
  bool _isTrying = false;

  ShopItem get item => widget.item;

  AppLanguage get lang => widget.lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final owned = (ref.watch(inventoryProvider).value ?? const <String>[])
        .contains(item.id);
    final equipped =
        ref.watch(equippedItemsProvider).value?[item.type]?.id == item.id;
    final balance = ref.watch(userWalletProvider).value ?? 0;
    final affordable = balance >= item.price;
    return Column(
      key: const Key('shop-preview-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          item.name,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _preview(theme),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.monetization_on, size: 18, color: Colors.amber),
            const SizedBox(width: 6),
            Text('${item.price}', style: theme.textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 16),
        _buttons(
          context,
          ref,
          owned: owned,
          equipped: equipped,
          affordable: affordable,
        ),
        if (!owned && !affordable) ...[
          const SizedBox(height: 8),
          Text(
            S.shopNotEnough(item.price - balance, lang),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  /// Превью по типу предмета: «Попробовать» показывает выбранный предмет,
  /// иначе — текущий экипированный (60a).
  Widget _preview(ThemeData theme) {
    switch (item.type) {
      case ShopItemType.avatarFrame:
        return _framePreview();
      case ShopItemType.appTheme:
        return _themePreview(theme);
      case ShopItemType.font:
        return Text(
          _sampleText,
          key: const Key('shop-preview-font'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: item.data,
            fontSize: _sheetSampleFontSize,
          ),
        );
      case ShopItemType.textColor:
        return Text(
          _sampleText,
          key: const Key('shop-preview-color'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.fromHex(item.data),
            fontSize: _sheetSampleFontSize,
          ),
        );
    }
  }

  /// Рамка: при «Попробовать» аватар только в выбранной рамке —
  /// экипированная игнорируется, иначе рамки накладываются (60a).
  Widget _framePreview() {
    if (!_isTrying) {
      return const Center(
        key: Key('shop-preview-frame'),
        child: UserAvatar(size: _previewAvatarSize),
      );
    }
    final color = AppColors.fromHex(item.data);
    return Center(
      child: Container(
        key: const Key('shop-preview-frame'),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 3),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: const UserAvatar(size: _previewAvatarSize, showFrame: false),
      ),
    );
  }

  /// Мини-макет главного экрана (60a): фон scaffold, полоска AppBar
  /// (primary), карточка (primaryContainer) и текст (onSurface). Цвета
  /// применяются только к макету через локальный Theme.
  Widget _themePreview(ThemeData ambient) {
    final theme = _isTrying
        ? buildLightTheme(equipped: {ShopItemType.appTheme: item})
        : ambient;
    final scheme = theme.colorScheme;
    return Theme(
      data: theme,
      child: Container(
        key: const Key('shop-preview-theme'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(_mockupRadius),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: const Key('shop-preview-theme-appbar'),
              height: _mockupAppBarHeight,
              color: scheme.primary,
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    key: const Key('shop-preview-theme-card'),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(_mockupRadius),
                    ),
                    child: Text(
                      item.name,
                      style: TextStyle(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _themeSampleText,
                    key: const Key('shop-preview-theme-text'),
                    style: TextStyle(color: scheme.onSurface, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Кнопки: купить/применить/активно + «Попробовать» для некупленного.
  Widget _buttons(
    BuildContext context,
    WidgetRef ref, {
    required bool owned,
    required bool equipped,
    required bool affordable,
  }) {
    if (owned) {
      if (equipped) {
        return OutlinedButton.icon(
          key: const Key('shop-preview-active'),
          onPressed: null,
          icon: const Icon(Icons.check, size: 18),
          label: Text(S.shopActive(lang)),
        );
      }
      return FilledButton(
        key: const Key('shop-preview-apply'),
        onPressed: () => _equip(context, ref),
        child: Text(S.shopApply(lang)),
      );
    }
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            key: const Key('shop-preview-try'),
            onPressed: () => _onTry(context),
            child: Text(_isTrying ? S.shopReset(lang) : S.shopTry(lang)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            key: const Key('shop-preview-buy'),
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            onPressed: affordable ? () => _buy(context, ref) : null,
            child: Text(S.shopBuy(lang)),
          ),
        ),
      ],
    );
  }

  /// «Попробовать»: шрифт/цвет — макет чата поверх экрана (60b),
  /// рамка/тема — локальный toggle превью (60a).
  void _onTry(BuildContext context) {
    if (item.type == ShopItemType.font || item.type == ShopItemType.textColor) {
      unawaited(ShopChatPreviewDialog.show(context, item: item, lang: lang));
      return;
    }
    setState(() => _isTrying = !_isTrying);
  }

  Future<void> _buy(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result = await ref.read(purchaseShopItemProvider)(item.id);
    final message = switch (result) {
      PurchaseResult.success => S.shopBought(lang),
      PurchaseResult.alreadyOwned => S.shopAlreadyOwned(lang),
      PurchaseResult.insufficientFunds => S.shopInsufficientFunds(lang),
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
    navigator.pop();
  }

  Future<void> _equip(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(inventoryRepositoryProvider).equip(item.id);
    } on Object catch (error, stack) {
      ref.read(loggerProvider).error('Equip failed', error, stack);
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(S.shopApplied(lang))));
    navigator.pop();
  }
}
