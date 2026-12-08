import 'dart:async';

import 'package:english_edu/domain/repositories/inventory_repository.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';

/// In-memory inventory repository for tests.
final class FakeInventoryRepository implements InventoryRepository {
  /// Creates an inventory with [purchased] items and [equipped] actives.
  FakeInventoryRepository({
    List<String> purchased = const [],
    Map<ShopItemType, String> equipped = const {},
  }) : _purchased = {...purchased},
       _equipped = {...equipped};

  final Set<String> _purchased;
  final Map<ShopItemType, String> _equipped;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Purchased item ids for assertions.
  Set<String> get purchased => _purchased;

  @override
  Future<List<String>> getAllPurchased() async => _purchased.toList();

  @override
  Stream<List<String>> watchAllPurchased() async* {
    yield _purchased.toList();
    yield* _changes.stream.map((_) => _purchased.toList());
  }

  @override
  Future<void> purchase(String itemId) async {
    if (ShopCatalog.byId(itemId) == null) {
      throw ArgumentError.value(itemId, 'itemId', 'not in catalog');
    }
    _purchased.add(itemId);
    _changes.add(null);
  }

  @override
  Future<void> equip(String itemId) async {
    final item = ShopCatalog.byId(itemId);
    if (item == null) {
      throw ArgumentError.value(itemId, 'itemId', 'not in catalog');
    }
    if (!_purchased.contains(itemId)) {
      throw ArgumentError.value(itemId, 'itemId', 'not purchased');
    }
    _equipped[item.type] = itemId;
    _changes.add(null);
  }

  @override
  Future<String?> getEquipped(ShopItemType type) async => _equipped[type];

  @override
  Stream<Map<ShopItemType, String>> watchEquipped() async* {
    yield Map<ShopItemType, String>.of(_equipped);
    yield* _changes.stream.map((_) => Map<ShopItemType, String>.of(_equipped));
  }
}
