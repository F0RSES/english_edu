import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';

/// Локальный реестр товаров магазина (Phase 57a, ADR-050; 59b — 40 товаров;
/// 65d — 45: +5 голосов озвучки).
///
/// Статический каталог: товары не требуют сети и БД. По 10 позиций в каждой
/// из 4 категорий (рамки, темы, шрифты, цвета текста) и 5 голосов озвучки
/// (Phase 65d). Цены в монетах; стартового бонуса (50) хватает на самый
/// дешёвый товар. [ShopItem.name] —
/// английское продуктовое имя; UI показывает локализованное имя через
/// `S.shopItemName(id, lang)` (Phase 64a, ключ = id товара).
///
/// Шрифты: кастомные TTF из assets/fonts (Phase 63a) — семейства совпадают
/// с именами файлов и объявлены в pubspec; кириллица и латиница проверены
/// tools/check_fonts.dart. Системные алиасы и имена Google Fonts убраны:
/// алиасы не везде различимы, Google-имена без ассетов падали в дефолт.
/// data шрифта: 'family' или 'family|italic' (разбор — shopFontOf в theme).
/// id товаров сохранены от 59b: инвентарь хранит id, переименование
/// сломало бы купленные предметы.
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
    ShopItem(
      id: 'frame_neon',
      name: 'Neon Frame',
      type: ShopItemType.avatarFrame,
      price: 150,
      data: '#39FF14',
    ),
    ShopItem(
      id: 'frame_blood',
      name: 'Blood Frame',
      type: ShopItemType.avatarFrame,
      price: 150,
      data: '#8B0000',
    ),
    ShopItem(
      id: 'frame_azure',
      name: 'Azure Frame',
      type: ShopItemType.avatarFrame,
      price: 120,
      data: '#007FFF',
    ),
    ShopItem(
      id: 'frame_violet',
      name: 'Violet Frame',
      type: ShopItemType.avatarFrame,
      price: 120,
      data: '#8A2BE2',
    ),
    ShopItem(
      id: 'frame_rose',
      name: 'Rose Frame',
      type: ShopItemType.avatarFrame,
      price: 100,
      data: '#FF007F',
    ),
    ShopItem(
      id: 'frame_ice',
      name: 'Ice Frame',
      type: ShopItemType.avatarFrame,
      price: 100,
      data: '#A5F2F3',
    ),
    ShopItem(
      id: 'frame_obsidian',
      name: 'Obsidian Frame',
      type: ShopItemType.avatarFrame,
      price: 200,
      data: '#0B0B0B',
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
    ShopItem(
      id: 'theme_cyberpunk',
      name: 'Cyberpunk Theme',
      type: ShopItemType.appTheme,
      price: 300,
      data: '#9C27B0',
    ),
    ShopItem(
      id: 'theme_midnight',
      name: 'Midnight Theme',
      type: ShopItemType.appTheme,
      price: 250,
      data: '#1A237E',
    ),
    ShopItem(
      id: 'theme_crimson',
      name: 'Crimson Theme',
      type: ShopItemType.appTheme,
      price: 250,
      data: '#B71C1C',
    ),
    ShopItem(
      id: 'theme_sakura',
      name: 'Sakura Theme',
      type: ShopItemType.appTheme,
      price: 200,
      data: '#F48FB1',
    ),
    ShopItem(
      id: 'theme_amber',
      name: 'Amber Theme',
      type: ShopItemType.appTheme,
      price: 200,
      data: '#FF8F00',
    ),
    ShopItem(
      id: 'theme_arctic',
      name: 'Arctic Theme',
      type: ShopItemType.appTheme,
      price: 220,
      data: '#4DD0E1',
    ),
    ShopItem(
      id: 'theme_monochrome',
      name: 'Monochrome Theme',
      type: ShopItemType.appTheme,
      price: 280,
      data: '#424242',
    ),
    // Шрифты: data — семейство из pubspec (assets/fonts, Phase 63a).
    ShopItem(
      id: 'font_serif',
      name: 'Faust Antiqua',
      type: ShopItemType.font,
      price: 120,
      data: 'Faust Antiqua',
    ),
    ShopItem(
      id: 'font_mono',
      name: 'Konpyuta Font',
      type: ShopItemType.font,
      price: 120,
      data: 'XYZKonpyuta-Regular',
    ),
    ShopItem(
      id: 'font_cursive',
      name: 'Handwritten Font',
      type: ShopItemType.font,
      price: 100,
      data: 'SheAlwaysWalksAlone',
    ),
    ShopItem(
      id: 'font_inter',
      name: 'Inter Font',
      type: ShopItemType.font,
      price: 80,
      data: 'Inter',
    ),
    ShopItem(
      id: 'font_roboto_slab',
      name: 'Helvetsia Font',
      type: ShopItemType.font,
      price: 150,
      data: 'Helvetsia',
    ),
    ShopItem(
      id: 'font_merriweather',
      name: 'Sorbonne Font',
      type: ShopItemType.font,
      price: 150,
      data: 'Sorbonne Zirkular',
    ),
    ShopItem(
      id: 'font_oswald',
      name: 'Blanchard Font',
      type: ShopItemType.font,
      price: 150,
      data: 'Blanchard',
    ),
    ShopItem(
      id: 'font_lato',
      name: 'Burlington Black',
      type: ShopItemType.font,
      price: 120,
      data: 'Burlington BlackC',
    ),
    ShopItem(
      id: 'font_montserrat',
      name: 'Allegro Deco',
      type: ShopItemType.font,
      price: 120,
      data: 'Allegro Deco',
    ),
    ShopItem(
      id: 'font_playfair',
      name: 'Ronaldson Italic',
      type: ShopItemType.font,
      price: 180,
      data: 'Ronaldson-Italic',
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
    ShopItem(
      id: 'text_green',
      name: 'Green Text',
      type: ShopItemType.textColor,
      price: 80,
      data: '#2E7D32',
    ),
    ShopItem(
      id: 'text_blue',
      name: 'Blue Text',
      type: ShopItemType.textColor,
      price: 80,
      data: '#1565C0',
    ),
    ShopItem(
      id: 'text_neon',
      name: 'Neon Text',
      type: ShopItemType.textColor,
      price: 120,
      data: '#39FF14',
    ),
    ShopItem(
      id: 'text_amber',
      name: 'Amber Text',
      type: ShopItemType.textColor,
      price: 80,
      data: '#FF8F00',
    ),
    ShopItem(
      id: 'text_rose',
      name: 'Rose Text',
      type: ShopItemType.textColor,
      price: 100,
      data: '#FF007F',
    ),
    ShopItem(
      id: 'text_ice',
      name: 'Ice Text',
      type: ShopItemType.textColor,
      price: 100,
      data: '#00ACC1',
    ),
    ShopItem(
      id: 'text_slate',
      name: 'Slate Text',
      type: ShopItemType.textColor,
      price: 60,
      data: '#455A64',
    ),
    // Голоса озвучки Piper (Phase 70, ADR-067): data — 'voice:<piper_id>'.
    // Standard бесплатный (price 0); id сохранены от 65d (инвентарь).
    // Phase 71 (ADR-068): у каждого id своя модель; Phase 74 — 7 голосов.
    // Phase 72 (ADR-069): только конфиги с односимвольными phoneme_id_map
    // (контракт Rust-ядра); Phase 73: British — southern_english_female-low
    // (cori-high 114 МБ > лимита GitHub 100 МБ; en_GB medium несовместимы).
    ShopItem(
      id: 'voice_standard',
      name: 'Default Voice',
      type: ShopItemType.ttsVoice,
      price: 0,
      data: 'voice:en_US-lessac-medium',
    ),
    ShopItem(
      id: 'voice_deep',
      name: 'Adam Voice',
      type: ShopItemType.ttsVoice,
      price: 150,
      data: 'voice:en_US-norman-medium',
    ),
    ShopItem(
      id: 'voice_fast',
      name: 'Bella Voice',
      type: ShopItemType.ttsVoice,
      price: 120,
      data: 'voice:en_US-ljspeech-medium',
    ),
    ShopItem(
      id: 'voice_british',
      name: 'Emma British Voice',
      type: ShopItemType.ttsVoice,
      price: 200,
      data: 'voice:en_GB-southern_english_female-low',
    ),
    ShopItem(
      id: 'voice_slow',
      name: 'Sarah Voice',
      type: ShopItemType.ttsVoice,
      price: 100,
      data: 'voice:en_US-kristin-medium',
    ),
    // Мужские голоса Phase 74: новые id — инвентарь не ломается.
    ShopItem(
      id: 'voice_bryce',
      name: 'Bryce Voice',
      type: ShopItemType.ttsVoice,
      price: 180,
      data: 'voice:en_US-bryce-medium',
    ),
    ShopItem(
      id: 'voice_danny',
      name: 'Danny Voice',
      type: ShopItemType.ttsVoice,
      price: 220,
      data: 'voice:en_US-danny-low',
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
