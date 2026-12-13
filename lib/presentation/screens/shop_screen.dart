import 'dart:async';

import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/purchase_result.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:english_edu/presentation/widgets/app_bottom_sheet.dart';
import 'package:english_edu/presentation/widgets/shop_item_preview_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Максимальная ширина карточки витрины: на телефоне 2 колонки, на широком
/// экране больше — карточки не раздуваются на всю ширину.
const _cardMaxWidth = 220.0;

/// Отношение высоты карточки к ширине: превью + имя + цена + кнопка.
const _cardAspectRatio = 0.8;

/// Размер превью рамки/темы в карточке витрины (Phase 60a).
const _cardPreviewSize = 40.0;

/// Толщина цветной рамки в превью карточки.
const _cardFrameWidth = 3.0;

/// Скругление превью рамки в карточке.
const _cardPreviewRadius = 12.0;

/// Образец шрифта/цвета на карточке витрины (Phase 60b).
const _cardSampleText = 'Aa';

/// Размер образца шрифта/цвета на карточке витрины.
const _cardSampleFontSize = 24.0;

/// Магазин кастомизации (Phase 57b, ADR-051).
///
/// Бейдж баланса, вкладки по типам предметов и сетка карточек. Покупка —
/// через `PurchaseShopItem`, экипировка — через `InventoryRepository.equip`.
/// Инвентарь и баланс — потоки: витрина обновляется без ручного invalidate.
class ShopScreen extends ConsumerWidget {
  /// Создаёт экран.
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider).value ?? AppLanguage.ru;
    return DefaultTabController(
      length: ShopItemType.values.length,
      child: Scaffold(
        appBar: AppBar(title: Text(S.shop(lang))),
        body: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _BalanceBadge(),
            ),
            TabBar(
              // Скроллящиеся табы по центру: длинные подписи не обрезаются
              // (63a, откат нескроллимого режима 62a).
              isScrollable: true,
              tabAlignment: TabAlignment.center,
              tabs: [
                Tab(text: S.shopTabFrames(lang)),
                Tab(text: S.shopTabThemes(lang)),
                Tab(text: S.shopTabFonts(lang)),
                Tab(text: S.shopTabColors(lang)),
                Tab(text: S.shopTabVoices(lang)),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final type in ShopItemType.values)
                    _ItemGrid(type: type, lang: lang),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Бейдж баланса монет над вкладками (Phase 57b).
class _BalanceBadge extends ConsumerWidget {
  const _BalanceBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lang = ref.watch(languageProvider).value ?? AppLanguage.ru;
    final coins = ref.watch(userWalletProvider).value ?? 0;
    return Container(
      key: const Key('shop-balance-badge'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.monetization_on, size: 18, color: Colors.amber),
          const SizedBox(width: 6),
          Text(
            '$coins',
            key: const Key('shop-balance-value'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 6),
          Text(S.shopCoins(lang), style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Сетка товаров одного типа (Phase 57b).
class _ItemGrid extends ConsumerWidget {
  const _ItemGrid({required this.type, required this.lang});

  final ShopItemType type;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(inventoryProvider).value ?? const <String>[];
    final equipped =
        ref.watch(equippedItemsProvider).value ??
        const <ShopItemType, ShopItem>{};
    final balance = ref.watch(userWalletProvider).value ?? 0;
    final items = ShopCatalog.items.where((item) => item.type == type).toList();
    return GridView.builder(
      key: Key('shop-grid-${type.name}'),
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _cardMaxWidth,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: _cardAspectRatio,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return _ItemCard(
          item: item,
          owned: owned.contains(item.id),
          equipped: equipped[type]?.id == item.id,
          balance: balance,
          lang: lang,
          onTap: () => unawaited(_openPreview(context, item)),
        );
      },
    );
  }

  /// Осмотр предмета (Phase 59c): шторка с превью. Превью локально внутри
  /// шторки (60a) — закрытие ничего не меняет в глобальном UI.
  Future<void> _openPreview(BuildContext context, ShopItem item) async {
    await AppBottomSheet.show<void>(
      context,
      ShopItemPreviewSheet(item: item, lang: lang),
    );
  }
}

/// Карточка товара: превью, имя, цена и действие по состоянию (Phase 57b).
class _ItemCard extends ConsumerWidget {
  const _ItemCard({
    required this.item,
    required this.owned,
    required this.equipped,
    required this.balance,
    required this.lang,
    required this.onTap,
  });

  final ShopItem item;
  final bool owned;
  final bool equipped;
  final int balance;
  final AppLanguage lang;

  /// Тап по карточке (не по кнопке) открывает осмотр предмета (59c).
  final VoidCallback onTap;

  /// Превью в карточке (Phase 60a): рамка — контур цвета предмета,
  /// тема — кружок seed-цвета; шрифт/цвет текста — иконки.
  Widget _preview(ThemeData theme, Color accent) => switch (item.type) {
    ShopItemType.avatarFrame => Container(
      key: Key('shop-card-frame-${item.id}'),
      width: _cardPreviewSize,
      height: _cardPreviewSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_cardPreviewRadius),
        border: Border.all(
          color: AppColors.fromHex(item.data),
          width: _cardFrameWidth,
        ),
      ),
    ),
    ShopItemType.appTheme => Container(
      key: Key('shop-card-theme-${item.id}'),
      width: _cardPreviewSize,
      height: _cardPreviewSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.fromHex(item.data),
      ),
    ),
    ShopItemType.font => _fontPreview(theme, accent),
    ShopItemType.textColor => SizedBox(
      width: _cardPreviewSize,
      height: _cardPreviewSize,
      child: Center(
        // Реальный цвет текста вместо одинаковой иконки (60b).
        child: Text(
          _cardSampleText,
          key: Key('shop-card-color-${item.id}'),
          style: TextStyle(
            color: AppColors.fromHex(item.data),
            fontSize: _cardSampleFontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
    // Голоса: иконка озвучки, звучание — в шторке осмотра (65d).
    ShopItemType.ttsVoice => SizedBox(
      width: _cardPreviewSize,
      height: _cardPreviewSize,
      child: Center(
        child: Icon(
          Icons.record_voice_over,
          key: Key('shop-card-voice-${item.id}'),
          size: _cardSampleFontSize,
          color: equipped ? accent : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  };

  /// Образец шрифта на карточке: семейство + наклон из data (62c).
  Widget _fontPreview(ThemeData theme, Color accent) {
    final font = shopFontOf(item.data);
    return SizedBox(
      width: _cardPreviewSize,
      height: _cardPreviewSize,
      child: Center(
        // Реальный вид шрифта вместо одинаковой иконки (60b).
        child: Text(
          _cardSampleText,
          key: Key('shop-card-font-${item.id}'),
          style: TextStyle(
            fontFamily: font.family,
            fontStyle: font.style,
            fontSize: _cardSampleFontSize,
            color: equipped ? accent : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Future<void> _buy(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref.read(purchaseShopItemProvider)(item.id);
    if (!context.mounted) {
      return;
    }
    final message = switch (result) {
      PurchaseResult.success => S.shopBought(lang),
      PurchaseResult.alreadyOwned => S.shopAlreadyOwned(lang),
      PurchaseResult.insufficientFunds => S.shopInsufficientFunds(lang),
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _equip(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(inventoryRepositoryProvider).equip(item.id);
    } on Object catch (error, stack) {
      // Экипировка не должна ронять экран: сбой только логируется.
      ref.read(loggerProvider).error('Equip failed', error, stack);
      return;
    }
    if (!context.mounted) {
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(S.shopApplied(lang))));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final affordable = balance >= item.price;
    final accent = AppColors.accentPurple(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        key: Key('shop-item-${item.id}'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          // Надетый предмет подсвечен фиолетовой рамкой.
          border: Border.all(
            color: equipped ? accent : scheme.outlineVariant,
            width: equipped ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            _preview(theme, accent),
            const SizedBox(height: 6),
            Text(
              S.shopItemName(item.id, lang),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            // Цена только у некупленных: купленным она не нужна (62a).
            if (!owned) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.monetization_on,
                    size: 14,
                    color: Colors.amber,
                  ),
                  const SizedBox(width: 4),
                  Text('${item.price}', style: theme.textTheme.bodyMedium),
                ],
              ),
            ],
            const Spacer(),
            _action(context, ref, affordable),
            if (!owned && !affordable) ...[
              const SizedBox(height: 4),
              Text(
                S.shopNotEnough(item.price - balance, lang),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Кнопка по состоянию: купить / применить / активно.
  Widget _action(BuildContext context, WidgetRef ref, bool affordable) {
    if (owned) {
      if (equipped) {
        return OutlinedButton.icon(
          key: Key('shop-active-${item.id}'),
          onPressed: null,
          icon: const Icon(Icons.check, size: 18),
          label: Text(S.shopActive(lang)),
        );
      }
      return OutlinedButton(
        key: Key('shop-apply-${item.id}'),
        onPressed: () => unawaited(_equip(context, ref)),
        child: Text(S.shopApply(lang)),
      );
    }
    return FilledButton(
      key: Key('shop-buy-${item.id}'),
      style: FilledButton.styleFrom(backgroundColor: Colors.green),
      onPressed: affordable ? () => unawaited(_buy(context, ref)) : null,
      child: Text(S.shopBuy(lang)),
    );
  }
}
