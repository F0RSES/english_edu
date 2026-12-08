import 'package:english_edu/domain/repositories/inventory_repository.dart';
import 'package:english_edu/domain/usecases/purchase_shop_item.dart';
import 'package:english_edu/domain/value_objects/purchase_result.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:test/test.dart';

import 'fakes/fake_inventory_repository.dart';
import 'fakes/fake_wallet_repository.dart';

/// Инвентарь, падающий на записи: проверка возврата монет (компенсация).
final class _ThrowingInventory implements InventoryRepository {
  @override
  Future<List<String>> getAllPurchased() async => [];

  @override
  Stream<List<String>> watchAllPurchased() => const Stream.empty();

  @override
  Future<void> purchase(String itemId) async => throw StateError('boom');

  @override
  Future<void> equip(String itemId) async {}

  @override
  Future<String?> getEquipped(ShopItemType type) async => null;

  @override
  Stream<Map<ShopItemType, String>> watchEquipped() => const Stream.empty();
}

void main() {
  test('should_purchase_when_enough_coins', () async {
    final wallet = FakeWalletRepository(initialCoins: 100);
    final inventory = FakeInventoryRepository();
    final purchase = PurchaseShopItem(wallet: wallet, inventory: inventory);

    final result = await purchase('frame_bronze');

    expect(result, PurchaseResult.success);
    expect(wallet.coins, 60);
    expect(inventory.purchased, contains('frame_bronze'));
  });

  test('should_return_already_owned_when_item_purchased', () async {
    final wallet = FakeWalletRepository(initialCoins: 100);
    final inventory = FakeInventoryRepository(purchased: ['frame_bronze']);
    final purchase = PurchaseShopItem(wallet: wallet, inventory: inventory);

    final result = await purchase('frame_bronze');

    expect(result, PurchaseResult.alreadyOwned);
    expect(wallet.coins, 100);
  });

  test('should_return_insufficient_funds_when_balance_low', () async {
    final wallet = FakeWalletRepository(initialCoins: 10);
    final inventory = FakeInventoryRepository();
    final purchase = PurchaseShopItem(wallet: wallet, inventory: inventory);

    final result = await purchase('frame_bronze');

    expect(result, PurchaseResult.insufficientFunds);
    expect(wallet.coins, 10);
    expect(inventory.purchased, isEmpty);
  });

  test('should_throw_when_item_not_in_catalog', () async {
    final purchase = PurchaseShopItem(
      wallet: FakeWalletRepository(initialCoins: 100),
      inventory: FakeInventoryRepository(),
    );

    await expectLater(purchase('no_such_item'), throwsArgumentError);
  });

  test('should_refund_coins_when_inventory_write_fails', () async {
    final wallet = FakeWalletRepository(initialCoins: 100);
    final purchase = PurchaseShopItem(
      wallet: wallet,
      inventory: _ThrowingInventory(),
    );

    await expectLater(purchase('frame_bronze'), throwsStateError);
    expect(wallet.coins, 100);
  });
}
