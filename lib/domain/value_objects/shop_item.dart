import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:meta/meta.dart';

/// Товар магазина кастомизации (Phase 57a, ADR-050).
///
/// [data] — полезная нагрузка типа: hex-цвет для рамки/темы/цвета текста,
/// имя шрифта для шрифта, параметры голоса для ttsVoice (Phase 65d).
/// Картинки, покупка и экипировка — следующая фаза.
@immutable
final class ShopItem {
  /// Создаёт товар; [price] неотрицательный, строковые поля непустые.
  const ShopItem({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.data,
  }) : assert(id != '', 'id must not be empty'),
       assert(name != '', 'name must not be empty'),
       assert(price >= 0, 'price must not be negative'),
       assert(data != '', 'data must not be empty');

  /// Уникальный идентификатор товара (ключ в `UserInventory.itemId`).
  final String id;

  /// Отображаемое имя товара.
  final String name;

  /// Тип кастомизации.
  final ShopItemType type;

  /// Цена в монетах, неотрицательная (0 — бесплатный предмет, Phase 65d).
  final int price;

  /// Полезная нагрузка: hex-цвет, имя шрифта или параметры голоса.
  final String data;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShopItem &&
          id == other.id &&
          name == other.name &&
          type == other.type &&
          price == other.price &&
          data == other.data;

  @override
  int get hashCode => Object.hash(id, name, type, price, data);

  @override
  String toString() => 'ShopItem($id, $price coins)';
}
