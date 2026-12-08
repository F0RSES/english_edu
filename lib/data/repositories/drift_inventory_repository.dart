import 'package:drift/drift.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/domain/repositories/inventory_repository.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';

/// `InventoryRepository` поверх Drift (Phase 57b, ADR-051).
final class DriftInventoryRepository implements InventoryRepository {
  /// Создаёт репозиторий поверх открытой базы; [clock] — источник времени
  /// покупки.
  const DriftInventoryRepository(this._db, {required DateTime Function() clock})
    : _clock = clock;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Future<List<String>> getAllPurchased() async {
    final rows = await _db.select(_db.userInventory).get();
    return [for (final row in rows) row.itemId];
  }

  @override
  Stream<List<String>> watchAllPurchased() => _db
      .select(_db.userInventory)
      .watch()
      .map((rows) => [for (final row in rows) row.itemId]);

  @override
  Future<void> purchase(String itemId) async {
    if (ShopCatalog.byId(itemId) == null) {
      throw ArgumentError.value(itemId, 'itemId', 'not in catalog');
    }
    await _db
        .into(_db.userInventory)
        .insert(
          UserInventoryCompanion.insert(
            itemId: itemId,
            purchasedAtUtc: _clock().toUtc().millisecondsSinceEpoch,
          ),
        );
  }

  @override
  Future<void> equip(String itemId) async {
    final item = ShopCatalog.byId(itemId);
    if (item == null) {
      throw ArgumentError.value(itemId, 'itemId', 'not in catalog');
    }
    final owned = await getAllPurchased();
    if (!owned.contains(itemId)) {
      throw ArgumentError.value(itemId, 'itemId', 'not purchased');
    }
    final sameTypeIds = _idsOfType(item.type);
    // Один активный предмет на тип: сброс и установка в одной транзакции,
    // чтобы промежуточное «ничего не надето» не попало в watch-потоки.
    await _db.transaction(() async {
      await (_db.update(_db.userInventory)
            ..where((t) => t.itemId.isIn(sameTypeIds)))
          .write(const UserInventoryCompanion(isEquipped: Value(false)));
      await (_db.update(_db.userInventory)
            ..where((t) => t.itemId.equals(itemId)))
          .write(const UserInventoryCompanion(isEquipped: Value(true)));
    });
  }

  @override
  Future<String?> getEquipped(ShopItemType type) async {
    final ids = _idsOfType(type);
    final row =
        await (_db.select(_db.userInventory)
              ..where((t) => t.itemId.isIn(ids) & t.isEquipped.equals(true))
              ..limit(1))
            .getSingleOrNull();
    return row?.itemId;
  }

  @override
  Stream<Map<ShopItemType, String>> watchEquipped() =>
      _db.select(_db.userInventory).watch().map((rows) {
        final equipped = <ShopItemType, String>{};
        for (final row in rows) {
          if (!row.isEquipped) {
            continue;
          }
          final item = ShopCatalog.byId(row.itemId);
          if (item != null) {
            equipped[item.type] = row.itemId;
          }
        }
        return equipped;
      });

  /// Идентификаторы каталога для типа [type].
  List<String> _idsOfType(ShopItemType type) => ShopCatalog.items
      .where((item) => item.type == type)
      .map((item) => item.id)
      .toList();
}
