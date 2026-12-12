import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Контейнер с доставленным потоком экипировки [equipped]: `pump`
/// прокачивает FakeAsync, иначе первый кадр стрима не доходит до темы.
Future<ProviderContainer> containerWith(
  WidgetTester tester,
  Map<ShopItemType, ShopItem> equipped,
) async {
  final container = ProviderContainer(
    overrides: [
      equippedItemsProvider.overrideWith((ref) => Stream.value(equipped)),
    ],
  );
  addTearDown(container.dispose);
  container.listen(equippedItemsProvider, (_, _) {});
  await tester.pump();
  return container;
}

void main() {
  setUpAll(() {
    // Inter лежит в ассетах: как в main, сеть за шрифтами не ходим.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('should_use_teal_seed_when_nothing_equipped', (tester) async {
    final container = await containerWith(tester, {});

    final theme = container.read(appThemeProvider);

    expect(
      theme.colorScheme.primary,
      ColorScheme.fromSeed(seedColor: Colors.teal).primary,
    );
  });

  testWidgets('should_change_seed_when_theme_equipped', (tester) async {
    final container = await containerWith(tester, {
      ShopItemType.appTheme: ShopCatalog.byId('theme_ocean')!,
    });

    final theme = container.read(appThemeProvider);

    expect(
      theme.colorScheme.primary,
      ColorScheme.fromSeed(seedColor: const Color(0xFF0277BD)).primary,
    );
  });

  testWidgets('should_change_font_when_serif_equipped', (tester) async {
    final container = await containerWith(tester, {
      ShopItemType.font: ShopCatalog.byId('font_serif')!,
    });

    final theme = container.read(appThemeProvider);

    expect(theme.textTheme.bodyMedium?.fontFamily, 'serif');
    expect(theme.textTheme.bodyLarge?.fontFamily, 'serif');
  });

  testWidgets('should_change_font_when_mono_equipped', (tester) async {
    final container = await containerWith(tester, {
      ShopItemType.font: ShopCatalog.byId('font_mono')!,
    });

    final theme = container.read(appThemeProvider);

    expect(theme.textTheme.bodyMedium?.fontFamily, 'monospace');
  });

  testWidgets('should_keep_inter_when_no_font_equipped', (tester) async {
    final container = await containerWith(tester, {});

    final theme = container.read(appThemeProvider);

    // google_fonts именует ассет-шрифт с суффиксом начертания
    // ('Inter_regular'), поэтому проверяем префикс семейства.
    expect(theme.textTheme.bodyMedium?.fontFamily, startsWith('Inter'));
  });

  testWidgets('should_color_body_text_when_text_color_equipped', (
    tester,
  ) async {
    final container = await containerWith(tester, {
      ShopItemType.textColor: ShopCatalog.byId('text_purple')!,
    });

    final theme = container.read(appThemeProvider);

    const purple = Color(0xFF6750A4);
    expect(theme.textTheme.bodyMedium?.color, purple);
    expect(theme.textTheme.bodyLarge?.color, purple);
    // Заголовки не трогаются: контраст из scheme сохраняется.
    expect(theme.textTheme.titleLarge?.color, isNot(purple));
  });

  testWidgets('should_apply_customization_to_dark_theme', (tester) async {
    final container = await containerWith(tester, {
      ShopItemType.appTheme: ShopCatalog.byId('theme_sunset')!,
    });

    final theme = container.read(appDarkThemeProvider);

    expect(
      theme.colorScheme.primary,
      ColorScheme.fromSeed(
        seedColor: const Color(0xFFEF6C00),
        brightness: Brightness.dark,
      ).primary,
    );
  });

  testWidgets('should_use_system_sans_when_classic_font_equipped', (
    tester,
  ) async {
    final container = await containerWith(tester, {
      ShopItemType.font: ShopCatalog.byId('font_roboto_slab')!,
    });

    final theme = container.read(appThemeProvider);

    // Classic Font (62c): системный sans-serif вместо мёртвого RobotoSlab.
    expect(theme.textTheme.bodyMedium?.fontFamily, 'sans-serif');
    expect(theme.textTheme.titleLarge?.fontFamily, 'sans-serif');
  });

  testWidgets('should_apply_italic_to_all_styles_when_elegant_equipped', (
    tester,
  ) async {
    final container = await containerWith(tester, {
      ShopItemType.font: ShopCatalog.byId('font_playfair')!,
    });

    final theme = container.read(appThemeProvider);

    // Elegant Font (62c): 'serif|italic' — наклон во всей типографике.
    expect(theme.textTheme.bodyMedium?.fontFamily, 'serif');
    expect(theme.textTheme.bodyMedium?.fontStyle, FontStyle.italic);
    expect(theme.textTheme.titleLarge?.fontStyle, FontStyle.italic);
    expect(theme.textTheme.labelLarge?.fontStyle, FontStyle.italic);
  });
}
