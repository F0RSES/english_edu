import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Радиус скругления карточек, полей и кнопок приложения.
const double appRadius = 20;

/// Спецификация шрифта магазина: семейство и опциональный наклон.
typedef ShopFontSpec = ({String family, FontStyle? style});

/// Разбирает data шрифта магазина (Phase 62c): 'family' или 'family|italic'.
///
/// Все семейства каталога — системные алиасы Android или ассет Inter;
/// имена Google Fonts не используются (офлайн падали в дефолт).
ShopFontSpec shopFontOf(String data) {
  final parts = data.split('|');
  return (
    family: parts.first,
    style: parts.length > 1 && parts[1] == 'italic' ? FontStyle.italic : null,
  );
}

/// Мятный фон светлой темы: тот же оттенок, что у splash.
const _lightBackground = Color(0xFFF2F7F6);

/// Мягкий светло-серый фон поверхностей (Phase 59d): чистый белый режет глаза.
const _lightSurface = Color(0xFFF2F2F2);

/// Почти чёрный текст на мягко-сером фоне — контраст WCAG AA сохраняется.
const _lightOnSurface = Color(0xFF1C1B1F);

/// Карточки и код-блоки: чуть темнее основного фона поверхностей.
const _lightSurfaceContainerHighest = Color(0xFFE6E6E6);

/// Фон шторок (AppBottomSheet): светлее карточек, но не белый.
const _lightSurfaceContainerLow = Color(0xFFF7F7F7);

/// Светлая тема.
///
/// Inter лежит в `assets/google_fonts/`, поэтому типографика работает офлайн:
/// сеть не нужна ни на первом запуске, ни в тестах.
///
/// [equipped] — экипированные предметы магазина (Phase 57c, ADR-052):
/// appTheme меняет seed, font — семейство шрифта, textColor — цвет
/// bodyMedium/bodyLarge.
ThemeData buildLightTheme({Map<ShopItemType, ShopItem> equipped = const {}}) =>
    _buildTheme(Brightness.light, equipped);

/// Тёмная тема; кастомизация применяется так же, как в светлой.
ThemeData buildDarkTheme({Map<ShopItemType, ShopItem> equipped = const {}}) =>
    _buildTheme(Brightness.dark, equipped);

/// Тема по умолчанию (светлая) — для тестов и превью.
ThemeData buildAppTheme() => buildLightTheme();

ThemeData _buildTheme(
  Brightness brightness,
  Map<ShopItemType, ShopItem> equipped,
) {
  final themeItem = equipped[ShopItemType.appTheme];
  final seedScheme = ColorScheme.fromSeed(
    seedColor: themeItem == null
        ? Colors.teal
        : AppColors.fromHex(themeItem.data),
    brightness: brightness,
  );
  // Phase 59d: мягко-серая палитра только светлой темы; тёмная тема и seed
  // кастомизации магазина остаются без изменений.
  final scheme = brightness == Brightness.light
      ? seedScheme.copyWith(
          surface: _lightSurface,
          onSurface: _lightOnSurface,
          surfaceContainerHighest: _lightSurfaceContainerHighest,
          surfaceContainerLow: _lightSurfaceContainerLow,
        )
      : seedScheme;
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  var textTheme = GoogleFonts.interTextTheme(base.textTheme);
  // Купленный шрифт заменяет Inter во всей типографике (62c: системные
  // семейства + опциональный наклон из data).
  final fontItem = equipped[ShopItemType.font];
  if (fontItem != null) {
    final font = shopFontOf(fontItem.data);
    textTheme = textTheme.apply(fontFamily: font.family);
    final fontStyle = font.style;
    if (fontStyle != null) {
      textTheme = _withFontStyle(textTheme, fontStyle);
    }
  }
  // Купленный цвет текста — только body-стили: заголовки и кнопки читаются
  // из scheme и не должны терять контраст.
  final textColorItem = equipped[ShopItemType.textColor];
  if (textColorItem != null) {
    final textColor = AppColors.fromHex(textColorItem.data);
    textTheme = textTheme.copyWith(
      bodyMedium: textTheme.bodyMedium?.copyWith(color: textColor),
      bodyLarge: textTheme.bodyLarge?.copyWith(color: textColor),
    );
  }
  final radius = BorderRadius.circular(appRadius);

  return base.copyWith(
    textTheme: textTheme,
    scaffoldBackgroundColor: brightness == Brightness.light
        ? _lightBackground
        : base.scaffoldBackgroundColor,
    appBarTheme: AppBarTheme(
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
    ),
    cardTheme: CardThemeData(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        // Компактная кнопка: в диалогах и на карточках полноширинная
        // (Size.fromHeight) выглядела как полоса.
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        // Из textTheme, а не из голого TextStyle: иначе кнопка выпадает с
        // Inter на системный шрифт.
        textStyle: textTheme.labelLarge?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: textTheme.titleMedium,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(borderRadius: radius),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: radius),
      elevation: 8,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      // Стили текста берутся из textTheme: голый TextStyle потерял бы Inter.
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        fontSize: 15,
        height: 1.45,
        color: scheme.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: radius.topLeft),
      ),
    ),
  );
}

/// Наклон всего textTheme: TextTheme.apply не умеет fontStyle (62c).
TextTheme _withFontStyle(TextTheme base, FontStyle style) => base.copyWith(
  displayLarge: base.displayLarge?.copyWith(fontStyle: style),
  displayMedium: base.displayMedium?.copyWith(fontStyle: style),
  displaySmall: base.displaySmall?.copyWith(fontStyle: style),
  headlineLarge: base.headlineLarge?.copyWith(fontStyle: style),
  headlineMedium: base.headlineMedium?.copyWith(fontStyle: style),
  headlineSmall: base.headlineSmall?.copyWith(fontStyle: style),
  titleLarge: base.titleLarge?.copyWith(fontStyle: style),
  titleMedium: base.titleMedium?.copyWith(fontStyle: style),
  titleSmall: base.titleSmall?.copyWith(fontStyle: style),
  bodyLarge: base.bodyLarge?.copyWith(fontStyle: style),
  bodyMedium: base.bodyMedium?.copyWith(fontStyle: style),
  bodySmall: base.bodySmall?.copyWith(fontStyle: style),
  labelLarge: base.labelLarge?.copyWith(fontStyle: style),
  labelMedium: base.labelMedium?.copyWith(fontStyle: style),
  labelSmall: base.labelSmall?.copyWith(fontStyle: style),
);
