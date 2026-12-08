import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';

/// Локальный реестр товаров магазина (Phase 57a, ADR-050).
///
/// Статический каталог: товары не требуют сети и БД. Цены в монетах;
/// стартового бонуса (50) хватает на самый дешёвый товар. Имена товаров —
/// продуктовые названия на английском; локализация имён — вопрос витрины
/// (следующая фаза).
final class ShopCatalog {
  const ShopCatalog._();

  /// Все товары каталога в порядке показа.
  static const List<ShopItem> items = [
    // Рамки аватара: data — hex-цвет рамки.
    ShopItem(
      id: 'frame_bronze',
      name: 'Bronze Frame',
      type: ShopItemType.avatarFrame,
      price: 40,
      data: '#CD7F32',
    ),
    ShopItem(
      id: 'frame_silver',
      name: 'Silver Frame',
      type: ShopItemType.avatarFrame,
      price: 60,
      data: '#C0C0C0',
    ),
    ShopItem(
      id: 'frame_gold',
      name: 'Gold Frame',
      type: ShopItemType.avatarFrame,
      price: 100,
      data: '#FFD700',
    ),
    // Темы приложения: data — hex seed-цвета темы.
    ShopItem(
      id: 'theme_forest',
      name: 'Forest Theme',
      type: ShopItemType.appTheme,
      price: 150,
      data: '#2E7D32',
    ),
    ShopItem(
      id: 'theme_ocean',
      name: 'Ocean Theme',
      type: ShopItemType.appTheme,
      price: 150,
      data: '#0277BD',
    ),
    ShopItem(
      id: 'theme_sunset',
      name: 'Sunset Theme',
      type: ShopItemType.appTheme,
      price: 150,
      data: '#EF6C00',
    ),
    // Шрифты: data — имя семейства.
    ShopItem(
      id: 'font_serif',
      name: 'Serif Font',
      type: ShopItemType.font,
      price: 120,
      data: 'serif',
    ),
    ShopItem(
      id: 'font_mono',
      name: 'Monospace Font',
      type: ShopItemType.font,
      price: 120,
      data: 'monospace',
    ),
    // Цвета текста: data — hex-цвет.
    ShopItem(
      id: 'text_teal',
      name: 'Teal Text',
      type: ShopItemType.textColor,
      price: 50,
      data: '#00796B',
    ),
    ShopItem(
      id: 'text_purple',
      name: 'Purple Text',
      type: ShopItemType.textColor,
      price: 50,
      data: '#6750A4',
    ),
    ShopItem(
      id: 'text_crimson',
      name: 'Crimson Text',
      type: ShopItemType.textColor,
      price: 50,
      data: '#C62828',
    ),
  ];

  /// Товар по [id] или null, если такого в каталоге нет.
  static ShopItem? byId(String id) {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }
}
