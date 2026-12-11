import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/purchase_result.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:english_edu/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Панграмма для превью шрифта и цвета текста (Phase 59c).
const _pangram = 'The quick brown fox jumps over the lazy dog';

/// Размер аватара в превью рамки.
const _previewAvatarSize = 96.0;

/// Шторка осмотра предмета магазина (Phase 59c, ADR-056).
///
/// Показывает, как предмет выглядит: рамка — аватар пользователя в рамке,
/// тема — мини-макет в этой теме, шрифт/цвет — панграмма. «Попробовать»
/// временно применяет предмет ко всему приложению (без записи в БД);
/// закрытие шторки без покупки откатывает превью (см. ShopScreen).
class ShopItemPreviewSheet extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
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
        _preview(context),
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

  /// Превью по типу предмета.
  Widget _preview(BuildContext context) {
    switch (item.type) {
      case ShopItemType.avatarFrame:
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
            child: const UserAvatar(size: _previewAvatarSize),
          ),
        );
      case ShopItemType.appTheme:
        return Theme(
          data: buildLightTheme(equipped: {item.type: item}),
          child: Card(
            key: const Key('shop-preview-theme'),
            child: ListTile(
              leading: const Icon(Icons.palette),
              title: Text(item.name),
              subtitle: Text(S.shopTry(lang)),
            ),
          ),
        );
      case ShopItemType.font:
        return Text(
          _pangram,
          key: const Key('shop-preview-font'),
          textAlign: TextAlign.center,
          style: TextStyle(fontFamily: item.data, fontSize: 18),
        );
      case ShopItemType.textColor:
        return Text(
          _pangram,
          key: const Key('shop-preview-color'),
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.fromHex(item.data), fontSize: 18),
        );
    }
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
            onPressed: () =>
                ref.read(shopPreviewProvider.notifier).preview = item,
            child: Text(S.shopTry(lang)),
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
