import 'dart:async';

import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/purchase_result.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:english_edu/presentation/widgets/shop_chat_preview_dialog.dart';
import 'package:english_edu/presentation/widgets/shop_theme_preview_dialog.dart';
import 'package:english_edu/presentation/widgets/user_avatar.dart';
import 'package:english_edu/presentation/widgets/voice_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Образец шрифта/цвета в шторке и на карточках витрины (Phase 60b).
const _sampleText = 'Aa';

/// Размер образца шрифта/цвета в шторке.
const _sheetSampleFontSize = 48.0;

/// Размер аватара в превью рамки.
const _previewAvatarSize = 96.0;

/// Образец для прослушивания голоса (Phase 65d).
const _voiceSampleText = 'Hello! This is how I sound.';

/// Шторка осмотра предмета магазина (Phase 59c, ADR-056; 60a, ADR-057;
/// 60b, ADR-058; 61, ADR-059).
///
/// Показывает, как предмет выглядит: рамка — аватар пользователя в рамке,
/// шрифт/цвет — образец «Aa». «Попробовать» для рамки переключает превью
/// локально внутри шторки («Сбросить» возвращает экипированное), для
/// шрифта/цвета открывает макет чата, для темы — полноэкранный макет
/// Главного экрана, для голоса — кнопка «Прослушать» озвучивает образец
/// с параметрами предмета (65d). Без записи в БД и без изменения
/// глобальной темы; закрытие шторки ничего не меняет в UI.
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
  /// Локальное превью рамки (60a): true — выбранная рамка, false —
  /// экипированная. Состояние живёт только внутри шторки.
  bool _isTrying = false;

  /// Идёт озвучка (Phase 68): кнопка отключена, индикатор + «Отмена».
  bool _isListening = false;

  /// Кэш сервиса для dispose: ref в dispose небезопасен (Riverpod 3).
  TtsService? _tts;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tts = ref.read(ttsProvider);
  }

  @override
  void dispose() {
    // Закрытие шторки только останавливает воспроизведение (Phase 74):
    // движок живёт до idle-dispose 60 с — повторный «Прослушать» не грузит
    // модель заново. Провайдер keepAlive; disposeNow зовёт фон приложения.
    unawaited(_tts?.stop());
    super.dispose();
  }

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
          S.shopItemName(item.id, lang),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _preview(),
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

  /// Превью по типу предмета: рамка — toggle экипированной/выбранной (60a),
  /// шрифт/цвет — образец «Aa» (60b); тема — без макета в шторке,
  /// полноэкранный диалог по «Попробовать» (61).
  Widget _preview() {
    switch (item.type) {
      case ShopItemType.avatarFrame:
        return _framePreview();
      case ShopItemType.appTheme:
        return const SizedBox.shrink();
      case ShopItemType.font:
        final font = shopFontOf(item.data);
        return Text(
          _sampleText,
          key: const Key('shop-preview-font'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: font.family,
            fontStyle: font.style,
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
      case ShopItemType.ttsVoice:
        // Уникальная аватарка голоса (Phase 74) + «Прослушать».
        return VoiceAvatar(
          key: const Key('shop-preview-voice'),
          itemId: item.id,
          size: _sheetSampleFontSize,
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

  /// Кнопки: купить/применить/активно + «Попробовать» для некупленного.
  /// Голоса (65d): «Прослушать» всегда, рядом — действие по состоянию.
  Widget _buttons(
    BuildContext context,
    WidgetRef ref, {
    required bool owned,
    required bool equipped,
    required bool affordable,
  }) {
    if (item.type == ShopItemType.ttsVoice) {
      return _voiceButtons(
        context,
        ref,
        owned: owned,
        equipped: equipped,
        affordable: affordable,
      );
    }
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

  /// «Попробовать»: шрифт/цвет — макет чата (60b), тема — полноэкранный
  /// макет Главного (61), рамка — локальный toggle превью (60a).
  void _onTry(BuildContext context) {
    switch (item.type) {
      case ShopItemType.font:
      case ShopItemType.textColor:
        unawaited(ShopChatPreviewDialog.show(context, item: item, lang: lang));
      case ShopItemType.appTheme:
        unawaited(ShopThemePreviewDialog.show(context, item: item, lang: lang));
      case ShopItemType.avatarFrame:
        setState(() => _isTrying = !_isTrying);
      case ShopItemType.ttsVoice:
        unawaited(_listen());
    }
  }

  /// Кнопки голоса (65d): «Прослушать» + купить/применить/активно.
  Widget _voiceButtons(
    BuildContext context,
    WidgetRef ref, {
    required bool owned,
    required bool equipped,
    required bool affordable,
  }) {
    final Widget action;
    if (owned) {
      action = equipped
          ? OutlinedButton.icon(
              key: const Key('shop-preview-active'),
              onPressed: null,
              icon: const Icon(Icons.check, size: 18),
              label: Text(S.shopActive(lang)),
            )
          : FilledButton(
              key: const Key('shop-preview-apply'),
              onPressed: () => _equip(context, ref),
              child: Text(S.shopApply(lang)),
            );
    } else {
      action = FilledButton(
        key: const Key('shop-preview-buy'),
        style: FilledButton.styleFrom(backgroundColor: Colors.green),
        onPressed: affordable ? () => _buy(context, ref) : null,
        child: Text(S.shopBuy(lang)),
      );
    }
    return Row(
      children: [
        Expanded(
          child: _isListening
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      key: const Key('shop-preview-cancel'),
                      onPressed: _cancelListen,
                      child: Text(S.cancel(lang)),
                    ),
                  ],
                )
              : OutlinedButton.icon(
                  key: const Key('shop-preview-listen'),
                  onPressed: () => unawaited(_listen()),
                  icon: const Icon(Icons.play_arrow, size: 18),
                  label: Text(S.shopListen(lang)),
                ),
        ),
        const SizedBox(width: 8),
        Expanded(child: action),
      ],
    );
  }

  /// «Прослушать» (65d, 70): озвучивает образец голосом Piper предмета.
  ///
  /// Ошибка движка не ломает осмотр: логируем и показываем подсказку,
  /// что озвучка недоступна. Пока идёт работа, кнопка отключена (68).
  Future<void> _listen() async {
    if (_isListening) {
      return;
    }
    setState(() => _isListening = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final voice = TtsVoice.parse(item.data);
      await ref.read(ttsProvider).speak(_voiceSampleText, voice: voice.id);
    } on Object catch (error, stack) {
      ref.read(loggerProvider).warn('Voice preview TTS failed', error, stack);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              S.ttsErrorDetail(
                error,
                lang,
                fallback: S.dictationTtsUnavailable(lang),
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isListening = false);
      }
    }
  }

  /// «Отмена» (68): останавливает воспроизведение.
  ///
  /// Piper stop() прерывает и синтез, и нативное воспроизведение (70).
  void _cancelListen() {
    unawaited(ref.read(ttsProvider).stop());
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
