import 'dart:io';

import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/tts_voice_params.dart';
import 'package:test/test.dart';

void main() {
  test('should_contain_forty_five_items_when_catalog_read', () {
    expect(ShopCatalog.items, hasLength(45));
  });

  test('should_have_unique_ids_when_catalog_read', () {
    final ids = ShopCatalog.items.map((item) => item.id).toSet();

    expect(ids, hasLength(ShopCatalog.items.length));
  });

  test('should_cover_all_types_when_catalog_read', () {
    int countOf(ShopItemType type) =>
        ShopCatalog.items.where((item) => item.type == type).length;

    // По 10 позиций в каждой категории (Phase 59b) + 5 голосов (65d).
    expect(countOf(ShopItemType.avatarFrame), 10);
    expect(countOf(ShopItemType.appTheme), 10);
    expect(countOf(ShopItemType.font), 10);
    expect(countOf(ShopItemType.textColor), 10);
    expect(countOf(ShopItemType.ttsVoice), 5);
  });

  test('should_price_new_items_within_50_to_500', () {
    // Новые товары Phase 59b (после исходных 11) — в диапазоне 50–500;
    // голоса 65d вне диапазона: Standard бесплатный.
    final scoped = ShopCatalog.items
        .skip(11)
        .where((item) => item.type != ShopItemType.ttsVoice);
    for (final item in scoped) {
      expect(item.price, greaterThanOrEqualTo(50), reason: item.id);
      expect(item.price, lessThanOrEqualTo(500), reason: item.id);
    }
  });

  test('should_have_non_negative_prices_and_data_when_catalog_read', () {
    for (final item in ShopCatalog.items) {
      expect(item.price, greaterThanOrEqualTo(0));
      expect(item.data, isNotEmpty);
      expect(item.name, isNotEmpty);
    }
  });

  test('should_parse_voice_data_and_free_standard_when_catalog_read', () {
    final voices = ShopCatalog.items.where(
      (item) => item.type == ShopItemType.ttsVoice,
    );
    for (final item in voices) {
      expect(
        () => TtsVoiceParams.parse(item.data),
        returnsNormally,
        reason: item.id,
      );
    }
    expect(ShopCatalog.byId('voice_standard')!.price, 0);
  });

  test('should_be_affordable_when_starting_bonus_spent', () {
    // Стартовый бонус 50 монет: хотя бы один товар по карману новому
    // пользователю (Phase 57a).
    final cheapest = ShopCatalog.items
        .map((item) => item.price)
        .reduce((a, b) => a < b ? a : b);

    expect(cheapest, lessThanOrEqualTo(50));
  });

  test('should_find_item_when_id_known', () {
    final item = ShopCatalog.byId('frame_gold');

    expect(item, isNotNull);
    expect(item!.name, 'Gold Frame');
  });

  test('should_return_null_when_id_unknown', () {
    expect(ShopCatalog.byId('no_such_item'), isNull);
  });

  test('should_use_pubspec_families_when_fonts_read', () {
    // Все шрифты каталога — реальные семейства, объявленные в pubspec
    // (Phase 63a: кастомные TTF из assets/fonts).
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final families = RegExp('- family: (.+)')
        .allMatches(pubspec)
        .map((m) => m.group(1)!.trim())
        .toSet();
    final fonts = ShopCatalog.items.where(
      (item) => item.type == ShopItemType.font,
    );
    final specs = <String>{};
    for (final item in fonts) {
      final family = item.data.split('|').first;
      expect(families, contains(family), reason: item.id);
      specs.add(item.data);
    }
    // Все 10 шрифтов — уникальные спецификации.
    expect(specs, hasLength(10));
  });
}
