import 'package:english_edu/domain/value_objects/shop_item_type.dart';

/// Хранилище купленных предметов магазина (Phase 57b, ADR-051).
///
/// Тип предмета не хранится в БД: выводится из `ShopCatalog` по `itemId`.
/// Активным может быть только один предмет каждого типа.
abstract interface class InventoryRepository {
  /// Идентификаторы всех купленных предметов.
  Future<List<String>> getAllPurchased();

  /// Поток купленных предметов для реактивного UI.
  Stream<List<String>> watchAllPurchased();

  /// Записывает покупку [itemId]; момент покупки — из внедрённых часов.
  ///
  /// Бросает [ArgumentError], если предмета нет в каталоге.
  Future<void> purchase(String itemId);

  /// Делает [itemId] активным и снимает активность с других предметов
  /// того же типа.
  ///
  /// Бросает [ArgumentError], если предмет не куплен или не из каталога.
  Future<void> equip(String itemId);

  /// Активный предмет типа [type] или null, если ничего не надето.
  Future<String?> getEquipped(ShopItemType type);

  /// Поток активных предметов по типам для реактивного UI.
  Stream<Map<ShopItemType, String>> watchEquipped();
}
