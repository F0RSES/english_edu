import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:test/test.dart';

const _item = ShopItem(
  id: 'frame_gold',
  name: 'Gold Frame',
  type: ShopItemType.avatarFrame,
  price: 100,
  data: '#FFD700',
);

void main() {
  test('should_expose_fields_when_created', () {
    expect(_item.id, 'frame_gold');
    expect(_item.name, 'Gold Frame');
    expect(_item.type, ShopItemType.avatarFrame);
    expect(_item.price, 100);
    expect(_item.data, '#FFD700');
  });

  test('should_be_equal_when_all_fields_match', () {
    const same = ShopItem(
      id: 'frame_gold',
      name: 'Gold Frame',
      type: ShopItemType.avatarFrame,
      price: 100,
      data: '#FFD700',
    );

    expect(same, _item);
    expect(same.hashCode, _item.hashCode);
  });

  test('should_differ_when_price_differs', () {
    const other = ShopItem(
      id: 'frame_gold',
      name: 'Gold Frame',
      type: ShopItemType.avatarFrame,
      price: 90,
      data: '#FFD700',
    );

    expect(other, isNot(_item));
  });

  test('should_allow_zero_price_when_item_free', () {
    // Бесплатный Standard-голос (Phase 65d).
    const free = ShopItem(
      id: 'voice_standard',
      name: 'Standard Voice',
      type: ShopItemType.ttsVoice,
      price: 0,
      data: 'lang:en-US,pitch:1.0,rate:0.5',
    );

    expect(free.price, 0);
  });

  test('should_throw_when_price_negative', () {
    expect(
      () => ShopItem(
        id: 'x',
        name: 'X',
        type: ShopItemType.font,
        price: -1,
        data: 'serif',
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  test('should_throw_when_id_empty', () {
    expect(
      () => ShopItem(
        id: '',
        name: 'X',
        type: ShopItemType.font,
        price: 10,
        data: 'serif',
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  test('should_contain_id_and_price_in_toString', () {
    expect(_item.toString(), 'ShopItem(frame_gold, 100 coins)');
  });
}
