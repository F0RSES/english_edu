import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:test/test.dart';

void main() {
  test('should_contain_forty_items_when_catalog_read', () {
    expect(ShopCatalog.items, hasLength(40));
  });

  test('should_have_unique_ids_when_catalog_read', () {
    final ids = ShopCatalog.items.map((item) => item.id).toSet();

    expect(ids, hasLength(ShopCatalog.items.length));
  });

  test('should_cover_all_types_when_catalog_read', () {
    int countOf(ShopItemType type) =>
        ShopCatalog.items.where((item) => item.type == type).length;

    // По 10 позиций в каждой категории (Phase 59b).
    expect(countOf(ShopItemType.avatarFrame), 10);
    expect(countOf(ShopItemType.appTheme), 10);
    expect(countOf(ShopItemType.font), 10);
    expect(countOf(ShopItemType.textColor), 10);
  });

  test('should_price_new_items_within_50_to_500', () {
    // Новые товары Phase 59b (после исходных 11) — в диапазоне 50–500.
    for (final item in ShopCatalog.items.skip(11)) {
      expect(item.price, greaterThanOrEqualTo(50), reason: item.id);
      expect(item.price, lessThanOrEqualTo(500), reason: item.id);
    }
  });

  test('should_have_positive_prices_and_data_when_catalog_read', () {
    for (final item in ShopCatalog.items) {
      expect(item.price, greaterThan(0));
      expect(item.data, isNotEmpty);
      expect(item.name, isNotEmpty);
    }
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

  test('should_use_valid_system_families_when_fonts_read', () {
    // Только реально работающие офлайн семейства (Phase 62c): системные
    // алиасы Android и ассет Inter; Google Fonts не используются.
    const systemFamilies = {
      'Inter',
      'sans-serif',
      'sans-serif-light',
      'sans-serif-black',
      'sans-serif-condensed',
      'serif',
      'monospace',
      'cursive',
      'fantasy',
    };
    final fonts = ShopCatalog.items.where(
      (item) => item.type == ShopItemType.font,
    );
    final specs = <String>{};
    for (final item in fonts) {
      final parts = item.data.split('|');
      expect(systemFamilies, contains(parts.first), reason: item.id);
      if (parts.length > 1) {
        expect(parts[1], 'italic', reason: item.id);
      }
      specs.add(item.data);
    }
    // Все 10 шрифтов — уникальные спецификации.
    expect(specs, hasLength(10));
  });
}
