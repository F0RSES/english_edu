import 'dart:async';

import 'package:drift/native.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/data/repositories/drift_inventory_repository.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:test/test.dart';

final _now = DateTime.utc(2026, 12, 8, 12);

void main() {
  late AppDatabase db;
  late DriftInventoryRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DriftInventoryRepository(db, clock: () => _now);
  });

  tearDown(() => db.close());

  test('should_record_purchase_when_item_bought', () async {
    await repo.purchase('frame_gold');

    expect(await repo.getAllPurchased(), ['frame_gold']);
    final row = (await db.select(db.userInventory).get()).single;
    expect(row.isEquipped, isFalse);
    expect(row.purchasedAtUtc, _now.millisecondsSinceEpoch);
  });

  test('should_throw_when_purchasing_unknown_item', () async {
    await expectLater(repo.purchase('no_such_item'), throwsArgumentError);
  });

  test('should_emit_purchased_when_item_bought', () async {
    final first = Completer<List<String>>();
    final second = Completer<List<String>>();
    final sub = repo.watchAllPurchased().listen((ids) {
      if (!first.isCompleted) {
        first.complete(ids);
      } else if (!second.isCompleted) {
        second.complete(ids);
      }
    });
    addTearDown(sub.cancel);

    expect(await first.future, isEmpty);

    await repo.purchase('frame_gold');

    expect(await second.future, ['frame_gold']);
  });

  test('should_keep_one_equipped_per_type_when_equipping_another', () async {
    await repo.purchase('theme_ocean');
    await repo.purchase('theme_sunset');

    await repo.equip('theme_ocean');
    await repo.equip('theme_sunset');

    expect(await repo.getEquipped(ShopItemType.appTheme), 'theme_sunset');
    final rows = await db.select(db.userInventory).get();
    final ocean = rows.firstWhere((row) => row.itemId == 'theme_ocean');
    expect(ocean.isEquipped, isFalse);
  });

  test('should_not_unequip_other_types_when_equipping', () async {
    await repo.purchase('frame_gold');
    await repo.purchase('theme_ocean');

    await repo.equip('frame_gold');
    await repo.equip('theme_ocean');

    expect(await repo.getEquipped(ShopItemType.avatarFrame), 'frame_gold');
    expect(await repo.getEquipped(ShopItemType.appTheme), 'theme_ocean');
  });

  test('should_return_null_when_nothing_equipped', () async {
    expect(await repo.getEquipped(ShopItemType.font), isNull);
  });

  test('should_throw_when_equipping_not_purchased', () async {
    await expectLater(repo.equip('frame_gold'), throwsArgumentError);
  });

  test('should_emit_equipped_map_when_item_equipped', () async {
    await repo.purchase('frame_gold');
    final first = Completer<Map<ShopItemType, String>>();
    final second = Completer<Map<ShopItemType, String>>();
    final sub = repo.watchEquipped().listen((map) {
      if (!first.isCompleted) {
        first.complete(map);
      } else if (map.isNotEmpty && !second.isCompleted) {
        // Транзакция может эмитить промежуточные снимки — ждём непустой.
        second.complete(map);
      }
    });
    addTearDown(sub.cancel);

    expect(await first.future, isEmpty);

    await repo.equip('frame_gold');

    expect(await second.future, {ShopItemType.avatarFrame: 'frame_gold'});
  });
}
