import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:test/test.dart';

void main() {
  test('should_contain_eleven_items_when_catalog_read', () {
    expect(ShopCatalog.items, hasLength(11));
  });

  test('should_have_unique_ids_when_catalog_read', () {
    final ids = ShopCatalog.items.map((item) => item.id).toSet();

    expect(ids, hasLength(ShopCatalog.items.length));
  });

  test('should_cover_all_types_when_catalog_read', () {
    int countOf(ShopItemType type) =>
        ShopCatalog.items.where((item) => item.type == type).length;

    expect(countOf(ShopItemType.avatarFrame), 3);
    expect(countOf(ShopItemType.appTheme), 3);
    expect(countOf(ShopItemType.font), 2);
    expect(countOf(ShopItemType.textColor), 3);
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
}
