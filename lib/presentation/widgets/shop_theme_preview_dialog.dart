import 'dart:ui' show ImageFilter;

import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:flutter/material.dart';

/// Сила размытия фона под диалогом (Phase 61).
const _blurSigma = 5.0;

/// Максимальная ширина макета на широких экранах.
const _cardMaxWidth = 420.0;

/// Слово-образец в карточке макета.
const _sampleWord = 'apple';

/// Перевод слова-образца в карточке макета.
const _sampleTranslation = 'яблоко';

/// Полноэкранное превью темы магазина (Phase 61, ADR-059).
///
/// «Попробовать» в шторке осмотра открывает этот диалог поверх экрана:
/// размытый фон и макет Главного экрана (AppBar, приветствие, карточка
/// слова, кнопка) в теме предмета — видны primary, surface и
/// scaffoldBackground. Тема применяется только к макету; приложение
/// не меняется, после закрытия всё остаётся прежним.
class ShopThemePreviewDialog extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final previewTheme = buildLightTheme(
      equipped: {ShopItemType.appTheme: item},
    );
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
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
                    // Макет неинтерактивен: кнопка показывает primary,
                    // но тапы не уходят в пустоту.
                    child: IgnorePointer(
                      child: Builder(
                        builder: (context) {
                          final theme = Theme.of(context);
                          final scheme = theme.colorScheme;
                          return Scaffold(
                            key: const Key('shop-theme-preview-scaffold'),
                            backgroundColor:
                                previewTheme.scaffoldBackgroundColor,
                            appBar: AppBar(
                              key: const Key('shop-theme-preview-appbar'),
                              title: Text(S.home(lang)),
                              backgroundColor: scheme.primary,
                              foregroundColor: scheme.onPrimary,
                              automaticallyImplyLeading: false,
                            ),
                            body: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                Text(
                                  S.shopThemePreviewHello(lang),
                                  key: const Key('shop-theme-preview-hello'),
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(color: scheme.onSurface),
                                ),
                                const SizedBox(height: 16),
                                Card(
                                  key: const Key('shop-theme-preview-card'),
                                  color: scheme.surface,
                                  child: const ListTile(
                                    title: Text(_sampleWord),
                                    subtitle: Text(_sampleTranslation),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton(
                                  key: const Key('shop-theme-preview-button'),
                                  // IgnorePointer глушит тапы: кнопка видна
                                  // в primary, но ничего не делает.
                                  onPressed: () {},
                                  child: Text(S.startLesson(lang)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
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
            child: Text(S.close(lang)),
          ),
        ],
      ),
    );
  }
}
