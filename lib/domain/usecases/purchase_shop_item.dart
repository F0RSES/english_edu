import 'package:english_edu/domain/repositories/inventory_repository.dart';
import 'package:english_edu/domain/repositories/wallet_repository.dart';
import 'package:english_edu/domain/value_objects/purchase_result.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';

/// Покупает предмет магазина (Phase 57b, ADR-051).
///
/// Проверяет владение и баланс, атомарно списывает монеты
/// (`trySpendCoins`) и записывает предмет в инвентарь. При сбое записи
/// инвентаря после списания монеты возвращаются (компенсация):
/// транзакция поверх двух репозиториев на уровне use case недоступна.
final class PurchaseShopItem {
  /// Создаёт use case поверх кошелька и инвентаря.
  const PurchaseShopItem({
    required WalletRepository wallet,
    required InventoryRepository inventory,
  }) : _wallet = wallet,
       _inventory = inventory;

  final WalletRepository _wallet;
  final InventoryRepository _inventory;

  /// Покупает предмет [itemId]; бизнес-отказы возвращает как [PurchaseResult].
  ///
  /// Бросает [ArgumentError], если предмета нет в каталоге.
  Future<PurchaseResult> call(String itemId) async {
    final item = ShopCatalog.byId(itemId);
    if (item == null) {
      throw ArgumentError.value(itemId, 'itemId', 'not in catalog');
    }
    final owned = await _inventory.getAllPurchased();
    if (owned.contains(itemId)) {
      return PurchaseResult.alreadyOwned;
    }
    final balance = await _wallet.getCoins();
    if (balance < item.price) {
      return PurchaseResult.insufficientFunds;
    }
    // Атомарное условное списание: параллельные покупки не уводят баланс
    // в минус (проверка и списание — один SQL-запрос).
    if (!await _wallet.trySpendCoins(item.price)) {
      return PurchaseResult.insufficientFunds;
    }
    try {
      await _inventory.purchase(itemId);
    } on Object {
      // Монеты уже списаны, а предмет не записан — возвращаем списанное.
      await _wallet.addCoins(item.price);
      rethrow;
    }
    return PurchaseResult.success;
  }
}
