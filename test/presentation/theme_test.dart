import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Минимальный контраст WCAG AA для основного текста.
const _wcagAaContrast = 4.5;

/// Контраст двух цветов по WCAG: (L1 + 0.05) / (L2 + 0.05).
double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Inter лежит в ассетах: как в main, сеть за шрифтами не ходим.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('should_use_soft_gray_palette_when_light_theme_built', () {
    final scheme = buildLightTheme().colorScheme;

    expect(scheme.surface, const Color(0xFFF2F2F2));
    expect(scheme.onSurface, const Color(0xFF1C1B1F));
    expect(scheme.surfaceContainerHighest, const Color(0xFFE6E6E6));
    expect(scheme.surfaceContainerLow, const Color(0xFFF7F7F7));
  });

  test('should_keep_seed_primary_when_light_theme_built', () {
    expect(
      buildLightTheme().colorScheme.primary,
      ColorScheme.fromSeed(seedColor: Colors.teal).primary,
    );
  });

  test('should_keep_soft_gray_palette_when_shop_theme_equipped', () {
    final theme = buildLightTheme(
      equipped: {ShopItemType.appTheme: ShopCatalog.byId('theme_ocean')!},
    );

    expect(theme.colorScheme.surface, const Color(0xFFF2F2F2));
    expect(
      theme.colorScheme.primary,
      ColorScheme.fromSeed(seedColor: const Color(0xFF0277BD)).primary,
    );
  });

  test('should_keep_dark_scheme_unchanged_when_dark_theme_built', () {
    final expected = ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: Brightness.dark,
    );
    final scheme = buildDarkTheme().colorScheme;

    expect(scheme.surface, expected.surface);
    expect(scheme.onSurface, expected.onSurface);
    expect(scheme.surfaceContainerHighest, expected.surfaceContainerHighest);
    expect(scheme.surfaceContainerLow, expected.surfaceContainerLow);
  });

  test('should_keep_wcag_contrast_when_light_theme_built', () {
    final scheme = buildLightTheme().colorScheme;

    expect(
      _contrastRatio(scheme.onSurface, scheme.surface),
      greaterThan(_wcagAaContrast),
    );
    expect(
      _contrastRatio(scheme.onSurface, scheme.surfaceContainerHighest),
      greaterThan(_wcagAaContrast),
    );
    expect(
      _contrastRatio(scheme.onSurface, scheme.surfaceContainerLow),
      greaterThan(_wcagAaContrast),
    );
  });

  test('should_apply_italic_when_font_data_has_variant', () {
    // Формат 'family|italic' (62c) поддерживается парсером и темой.
    const item = ShopItem(
      id: 'font_test',
      name: 'Test Font',
      type: ShopItemType.font,
      price: 10,
      data: 'serif|italic',
    );
    final theme = buildLightTheme(equipped: {ShopItemType.font: item});

    expect(theme.textTheme.bodyMedium?.fontFamily, 'serif');
    expect(theme.textTheme.bodyMedium?.fontStyle, FontStyle.italic);
    expect(theme.textTheme.titleLarge?.fontStyle, FontStyle.italic);
  });
}
