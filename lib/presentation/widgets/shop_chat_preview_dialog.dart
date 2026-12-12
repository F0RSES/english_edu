import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:english_edu/presentation/widgets/ai_avatar.dart';
import 'package:flutter/material.dart';

/// Сила размытия фона под диалогом (Phase 60b).
const _blurSigma = 5.0;

/// Задержка ответа бота в макете чата.
const _botReplyDelay = Duration(seconds: 1);

/// Длительность появления пузыря сообщения.
const _appearDuration = Duration(milliseconds: 250);

/// Размер аватара Маффина у пузыря (как в чате).
const _avatarSize = 32.0;

/// Цвет пузыря пользователя.
const Color _userBubbleColor = Colors.green;

/// Цвет пузыря бота.
const _botBubbleColor = Color(0xFF2B2B2B);

/// Цвет текста в пузырях по умолчанию.
const Color _bubbleTextColor = Colors.white;

/// Скругление пузырей (как в чате).
const _bubbleRadius = 16.0;

/// Размер текста в макете чата.
const _chatFontSize = 15.0;

/// Максимальная ширина карточки макета на широких экранах.
const _cardMaxWidth = 420.0;

/// Макет чата для превью шрифта и цвета текста (Phase 60b, ADR-058).
///
/// «Попробовать» в шторке осмотра открывает этот диалог поверх экрана:
/// размытый фон, сначала сообщение пользователя, через секунду ответ
/// Маффина. Шрифт/цвет предмета применяется ко всему тексту диалога
/// (пузыри и кнопка «Закрыть», Phase 61) — приложение не меняется,
/// после закрытия всё остаётся прежним.
class ShopChatPreviewDialog extends StatefulWidget {
  /// Создаёт макет чата для [item].
  const ShopChatPreviewDialog({
    required this.item,
    required this.lang,
    super.key,
  });

  /// Осматриваемый предмет (шрифт или цвет текста).
  final ShopItem item;

  /// Язык интерфейса.
  final AppLanguage lang;

  /// Открывает макет чата с размытым полупрозрачным фоном.
  static Future<void> show(
    BuildContext context, {
    required ShopItem item,
    required AppLanguage lang,
  }) => showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: S.close(lang),
    barrierColor: Colors.black54,
    pageBuilder: (context, _, _) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
      child: SizedBox.expand(
        child: Center(
          child: ShopChatPreviewDialog(item: item, lang: lang),
        ),
      ),
    ),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  @override
  State<ShopChatPreviewDialog> createState() => _ShopChatPreviewDialogState();
}

class _ShopChatPreviewDialogState extends State<ShopChatPreviewDialog> {
  bool _showUser = false;
  bool _showBot = false;
  Timer? _botTimer;

  @override
  void initState() {
    super.initState();
    // Пузырь пользователя появляется после первого кадра диалога.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _showUser = true);
      }
    });
    _botTimer = Timer(_botReplyDelay, () {
      if (mounted) {
        setState(() => _showBot = true);
      }
    });
  }

  @override
  void dispose() {
    _botTimer?.cancel();
    super.dispose();
  }

  /// Стиль текста макета: шрифт или цвет предмета — только здесь.
  /// Наклон из data ('serif|italic') применяется ко всем пузырям (62c).
  TextStyle _chatTextStyle() {
    const base = TextStyle(fontSize: _chatFontSize, color: _bubbleTextColor);
    switch (widget.item.type) {
      case ShopItemType.font:
        final font = shopFontOf(widget.item.data);
        return base.copyWith(fontFamily: font.family, fontStyle: font.style);
      case ShopItemType.textColor:
        return base.copyWith(color: AppColors.fromHex(widget.item.data));
      case ShopItemType.avatarFrame:
      case ShopItemType.appTheme:
        return base;
    }
  }

  /// Стиль кнопки «Закрыть»: шрифт/цвет предмета виден во всём диалоге (61).
  TextStyle _buttonTextStyle() {
    switch (widget.item.type) {
      case ShopItemType.font:
        final font = shopFontOf(widget.item.data);
        return TextStyle(fontFamily: font.family, fontStyle: font.style);
      case ShopItemType.textColor:
        return TextStyle(color: AppColors.fromHex(widget.item.data));
      case ShopItemType.avatarFrame:
      case ShopItemType.appTheme:
        return const TextStyle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = _chatTextStyle();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
        child: Material(
          key: const Key('shop-chat-preview'),
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(appRadius),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedSlide(
                  offset: _showUser ? Offset.zero : const Offset(0, 0.3),
                  duration: _appearDuration,
                  child: AnimatedOpacity(
                    key: const Key('shop-chat-preview-user-appear'),
                    opacity: _showUser ? 1 : 0,
                    duration: _appearDuration,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _Bubble(
                        key: const Key('shop-chat-preview-user'),
                        color: _userBubbleColor,
                        text: S.shopChatPreviewUser(widget.lang),
                        textStyle: textStyle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSlide(
                  offset: _showBot ? Offset.zero : const Offset(0, 0.3),
                  duration: _appearDuration,
                  child: AnimatedOpacity(
                    key: const Key('shop-chat-preview-bot-appear'),
                    opacity: _showBot ? 1 : 0,
                    duration: _appearDuration,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const AiAvatar(size: _avatarSize, animated: false),
                        const SizedBox(width: 8),
                        Flexible(
                          child: _Bubble(
                            key: const Key('shop-chat-preview-bot'),
                            color: _botBubbleColor,
                            text: S.shopChatPreviewBot(widget.lang),
                            textStyle: textStyle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('shop-chat-preview-close'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(S.close(widget.lang), style: _buttonTextStyle()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Пузырь сообщения макета чата.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.color,
    required this.text,
    required this.textStyle,
    super.key,
  });

  final Color color;
  final String text;
  final TextStyle textStyle;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(_bubbleRadius),
    ),
    child: Text(text, style: textStyle),
  );
}
