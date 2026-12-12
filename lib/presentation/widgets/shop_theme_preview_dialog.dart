import 'dart:ui' show ImageFilter;

import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:english_edu/presentation/widgets/home_screen_mockup.dart';
import 'package:flutter/material.dart';

/// Сила размытия фона под диалогом (Phase 61).
const _blurSigma = 5.0;

/// Максимальная ширина макета на широких экранах.
const _cardMaxWidth = 420.0;

/// Полноэкранное превью темы магазина (Phase 61, ADR-059; 62b; 63b).
///
/// «Попробовать» в шторке осмотра открывает этот диалог поверх экрана:
/// размытый фон и статический макет Главного экрана (HomeScreenMockup:
/// бейдж уровня, серия, цель, урок, режимы, игры, навигация) в теме
/// предмета — видны primary, surface и scaffoldBackground. Переключатель
/// солнца/луны (63b) показывает светлую/тёмную версию; по умолчанию
/// наследуется brightness текущей темы приложения. Тема применяется
/// только к макету; приложение не меняется, после закрытия всё остаётся
/// прежним.
class ShopThemePreviewDialog extends StatefulWidget {
  /// Создаёт макет Главного экрана в теме [item].
  const ShopThemePreviewDialog({
    required this.item,
    required this.lang,
    super.key,
  });

  /// Осматриваемая тема.
  final ShopItem item;

  /// Язык интерфейса.
  final AppLanguage lang;

  /// Открывает макет с размытым полупрозрачным фоном.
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
        child: ShopThemePreviewDialog(item: item, lang: lang),
      ),
    ),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );

  @override
  State<ShopThemePreviewDialog> createState() => _ShopThemePreviewDialogState();
}

class _ShopThemePreviewDialogState extends State<ShopThemePreviewDialog> {
  /// null — наследуем brightness текущей темы приложения (63b).
  bool? _isDarkMode;

  @override
  Widget build(BuildContext context) {
    final isDark =
        _isDarkMode ?? Theme.of(context).brightness == Brightness.dark;
    final previewTheme = isDark
        ? buildDarkTheme(equipped: {ShopItemType.appTheme: widget.item})
        : buildLightTheme(equipped: {ShopItemType.appTheme: widget.item});
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Переключатель вне IgnorePointer: сам макет неинтерактивен,
          // а светлая/тёмная версия переключается (63b). Белая иконка
          // читается на затемнённом фоне при любой теме приложения.
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                key: const Key('shop-theme-preview-mode'),
                tooltip: isDark
                    ? S.themeLight(widget.lang)
                    : S.themeDark(widget.lang),
                color: Colors.white,
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                onPressed: () => setState(() => _isDarkMode = !isDark),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
                child: Material(
                  key: const Key('shop-theme-preview'),
                  color: previewTheme.scaffoldBackgroundColor,
                  clipBehavior: Clip.antiAlias,
                  borderRadius: BorderRadius.circular(appRadius),
                  child: Theme(
                    data: previewTheme,
                    // Макет неинтерактивен: цвета темы видны, но тапы
                    // не уходят в пустоту (обработчики макета — no-op).
                    child: IgnorePointer(
                      child: HomeScreenMockup(lang: widget.lang),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            key: const Key('shop-theme-preview-close'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(S.close(widget.lang)),
          ),
        ],
      ),
    );
  }
}
