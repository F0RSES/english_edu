import 'dart:async';

import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/usecases/purchase_shop_item.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/screens/shop_screen.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:english_edu/presentation/widgets/app_bottom_sheet.dart';
import 'package:english_edu/presentation/widgets/home_screen_mockup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/tts/fake_tts_service.dart';
import '../../domain/usecases/fakes/fake_inventory_repository.dart';
import '../../domain/usecases/fakes/fake_settings_repository.dart';
import '../../domain/usecases/fakes/fake_wallet_repository.dart';

Widget host({
  UserSettings? settings,
  FakeWalletRepository? wallet,
  FakeInventoryRepository? inventory,
  PurchaseShopItem? purchase,
  Stream<List<String>>? inventoryStream,
  TtsService? tts,
}) => ProviderScope(
  overrides: [
    settingsRepositoryProvider.overrideWithValue(
      FakeSettingsRepository(settings),
    ),
    walletRepositoryProvider.overrideWithValue(
      wallet ?? FakeWalletRepository(initialCoins: 200),
    ),
    inventoryRepositoryProvider.overrideWithValue(
      inventory ?? FakeInventoryRepository(),
    ),
    ttsProvider.overrideWithValue(tts ?? FakeTtsService()),
    if (purchase != null) purchaseShopItemProvider.overrideWithValue(purchase),
    if (inventoryStream != null)
      inventoryProvider.overrideWith((ref) => inventoryStream),
  ],
  child: const MaterialApp(home: ShopScreen()),
);

/// Активна ли кнопка (onPressed не null).
bool buttonEnabled(WidgetTester tester, Key key) =>
    tester.widget<ButtonStyleButton>(find.byKey(key)).onPressed != null;

/// Цвет рамки карточки товара.
Color cardBorderColor(WidgetTester tester, String itemId) {
  final card = tester.widget<Container>(find.byKey(Key('shop-item-$itemId')));
  final decoration = card.decoration! as BoxDecoration;
  return (decoration.border! as Border).top.color;
}

void main() {
  testWidgets('should_show_balance_tabs_and_cards', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Магазин'), findsOneWidget);
    expect(find.byKey(const Key('shop-balance-badge')), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.text('Рамки'), findsOneWidget);
    expect(find.text('Темы'), findsOneWidget);
    expect(find.text('Шрифты'), findsOneWidget);
    expect(find.text('Цвет текста'), findsOneWidget);
    expect(find.text('Бронзовая рамка'), findsOneWidget);
    expect(find.text('Серебряная рамка'), findsOneWidget);
    expect(find.text('Золотая рамка'), findsOneWidget);
    // Рамки в карточках — контур цвета предмета, не иконка (60a).
    final framePreview = tester.widget<Container>(
      find.byKey(const Key('shop-card-frame-frame_bronze')),
    );
    expect(
      ((framePreview.decoration! as BoxDecoration).border! as Border).top.color,
      const Color(0xFFCD7F32),
    );
  });

  testWidgets('should_enable_buy_when_affordable', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(buttonEnabled(tester, const Key('shop-buy-frame_bronze')), isTrue);
  });

  testWidgets('should_disable_buy_and_show_shortfall_when_not_affordable', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(wallet: FakeWalletRepository(initialCoins: 10)),
    );
    await tester.pumpAndSettle();

    expect(buttonEnabled(tester, const Key('shop-buy-frame_bronze')), isFalse);
    expect(find.text('Не хватает 30'), findsOneWidget);
  });

  testWidgets('should_buy_item_and_update_state', (tester) async {
    final wallet = FakeWalletRepository(initialCoins: 200);
    final inventory = FakeInventoryRepository();
    await tester.pumpWidget(host(wallet: wallet, inventory: inventory));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-buy-frame_bronze')));
    await tester.pumpAndSettle();

    expect(find.text('Куплено!'), findsOneWidget);
    expect(wallet.coins, 160);
    expect(find.text('160'), findsOneWidget);
    expect(find.byKey(const Key('shop-apply-frame_bronze')), findsOneWidget);
  });

  testWidgets('should_show_apply_when_owned', (tester) async {
    await tester.pumpWidget(
      host(inventory: FakeInventoryRepository(purchased: ['frame_bronze'])),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-apply-frame_bronze')), findsOneWidget);
    expect(find.byKey(const Key('shop-buy-frame_bronze')), findsNothing);
  });
  testWidgets('should_equip_and_mark_active', (tester) async {
    final inventory = FakeInventoryRepository(purchased: ['frame_bronze']);
    await tester.pumpWidget(host(inventory: inventory));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-apply-frame_bronze')));
    await tester.pumpAndSettle();

    expect(find.text('Применено'), findsOneWidget);
    expect(find.byKey(const Key('shop-active-frame_bronze')), findsOneWidget);
    expect(
      buttonEnabled(tester, const Key('shop-active-frame_bronze')),
      isFalse,
    );
    expect(
      cardBorderColor(tester, 'frame_bronze'),
      AppColors.accentPurpleLight,
    );
  });

  testWidgets('should_show_active_when_equipped_initially', (tester) async {
    await tester.pumpWidget(
      host(
        inventory: FakeInventoryRepository(
          purchased: ['frame_bronze'],
          equipped: {ShopItemType.avatarFrame: 'frame_bronze'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-active-frame_bronze')), findsOneWidget);
    expect(
      cardBorderColor(tester, 'frame_bronze'),
      AppColors.accentPurpleLight,
    );
    // Не надетая рамка остаётся с обычной рамкой.
    expect(
      cardBorderColor(tester, 'frame_silver'),
      isNot(AppColors.accentPurpleLight),
    );
  });

  testWidgets('should_show_already_owned_snackbar', (tester) async {
    final inventory = FakeInventoryRepository(purchased: ['frame_bronze']);
    // Витрина видит пустой инвентарь (поток переопределён), а use case —
    // репозиторий с купленным предметом: гонка состояний даёт alreadyOwned.
    await tester.pumpWidget(
      host(inventory: inventory, inventoryStream: Stream.value(<String>[])),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-buy-frame_bronze')));
    await tester.pumpAndSettle();

    expect(find.text('Уже куплено'), findsOneWidget);
  });

  testWidgets('should_show_insufficient_funds_snackbar', (tester) async {
    final inventory = FakeInventoryRepository();
    // UI видит баланс 200, а use case работает с пустым кошельком.
    await tester.pumpWidget(
      host(
        inventory: inventory,
        purchase: PurchaseShopItem(
          wallet: FakeWalletRepository(),
          inventory: inventory,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-buy-frame_bronze')));
    await tester.pumpAndSettle();

    expect(find.text('Недостаточно монет'), findsOneWidget);
  });

  testWidgets('should_switch_to_themes_tab', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Темы'));
    await tester.pumpAndSettle();

    expect(find.text('Лесная тема'), findsOneWidget);
    // Темы в карточках — кружок seed-цвета, не иконка (60a).
    final themeCircle = tester.widget<Container>(
      find.byKey(const Key('shop-card-theme-theme_ocean')),
    );
    expect(
      (themeCircle.decoration! as BoxDecoration).color,
      const Color(0xFF0277BD),
    );
  });

  testWidgets('should_switch_to_en_when_lang_en', (tester) async {
    await tester.pumpWidget(
      host(
        settings: const UserSettings(language: AppLanguage.en),
        wallet: FakeWalletRepository(initialCoins: 10),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shop'), findsOneWidget);
    expect(find.text('Frames'), findsOneWidget);
    expect(find.text('Buy'), findsWidgets);
    expect(find.text('Need 30 more'), findsOneWidget);
    // Имена товаров тоже локализованы (64a).
    expect(find.text('Bronze Frame'), findsOneWidget);
  });

  testWidgets('should_localize_item_names_when_language_changes', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('Серебряная рамка'), findsOneWidget);
    expect(find.text('Silver Frame'), findsNothing);

    await tester.pumpWidget(
      host(settings: const UserSettings(language: AppLanguage.en)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Silver Frame'), findsOneWidget);
    expect(find.text('Серебряная рамка'), findsNothing);
  });

  testWidgets('should_open_preview_sheet_when_card_tapped', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // Тап по карточке (не по кнопке «Купить») открывает осмотр.
    await tester.tap(find.text('Бронзовая рамка'));
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomSheet), findsOneWidget);
    expect(find.byKey(const Key('shop-preview-sheet')), findsOneWidget);
    expect(find.byKey(const Key('shop-preview-frame')), findsOneWidget);
    expect(find.byKey(const Key('shop-preview-buy')), findsOneWidget);
    expect(find.byKey(const Key('shop-preview-try')), findsOneWidget);
  });

  testWidgets('should_show_voices_tab_with_five_cards', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Голоса'), findsOneWidget);
    await tester.tap(find.text('Голоса'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-grid-ttsVoice')), findsOneWidget);
    expect(find.text('Стандартный'), findsOneWidget);
    expect(find.text('Адам'), findsOneWidget);
    expect(find.text('Белла'), findsOneWidget);
    expect(find.text('Эмма (британский)'), findsOneWidget);
    expect(find.text('Сара'), findsOneWidget);
    expect(find.text('Брайс'), findsOneWidget);
    expect(find.text('Дэнни'), findsOneWidget);
  });

  testWidgets('should_speak_sample_with_item_params_when_listen_tapped', (
    tester,
  ) async {
    final tts = FakeTtsService();
    await tester.pumpWidget(host(tts: tts));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голоса'));
    await tester.pumpAndSettle();

    // Тап по карточке открывает осмотр голоса (65d, 70: Piper).
    await tester.tap(find.text('Адам'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-preview-voice')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shop-preview-listen')));
    await tester.pumpAndSettle();

    expect(tts.lastText, 'Hello! This is how I sound.');
    expect(tts.lastVoice, 'en_US-norman-medium');
  });

  testWidgets('should_buy_free_standard_voice_when_zero_coins', (tester) async {
    final wallet = FakeWalletRepository();
    final inventory = FakeInventoryRepository();
    await tester.pumpWidget(host(wallet: wallet, inventory: inventory));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голоса'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-buy-voice_standard')));
    await tester.pumpAndSettle();

    expect(wallet.coins, 0);
    expect(inventory.purchased, contains('voice_standard'));
  });

  testWidgets('should_show_stage_error_when_listen_fails (67)', (tester) async {
    final tts = FakeTtsService()
      ..ttsException = const TtsException(TtsStage.init, 'model file missing');
    await tester.pumpWidget(host(tts: tts));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голоса'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Адам'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-preview-listen')));
    await tester.pumpAndSettle();

    // Конкретная ошибка этапа вместо generic «Озвучка недоступна».
    expect(
      find.text('Ошибка загрузки модели: model file missing'),
      findsOneWidget,
    );
  });

  testWidgets('should_disable_listen_and_show_progress_while_busy (68)', (
    tester,
  ) async {
    final gate = Completer<void>();
    final tts = FakeTtsService()..speakCompleter = gate;
    await tester.pumpWidget(host(tts: tts));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голоса'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Адам'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-preview-listen')));
    await tester.pump();

    // Пока идёт работа: кнопка скрыта/отключена, индикатор и «Отмена».
    expect(find.byKey(const Key('shop-preview-listen')), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(find.byKey(const Key('shop-preview-cancel')), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-preview-listen')), findsOneWidget);
  });

  testWidgets('should_stop_playback_when_cancel_tapped (68)', (tester) async {
    final gate = Completer<void>();
    final tts = FakeTtsService()..speakCompleter = gate;
    await tester.pumpWidget(host(tts: tts));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голоса'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Адам'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-preview-listen')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('shop-preview-cancel')));
    await tester.pump();

    expect(tts.stopCalls, 1);

    gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('should_stop_but_not_dispose_engine_when_sheet_closed (74)', (
    tester,
  ) async {
    final tts = FakeTtsService();
    await tester.pumpWidget(host(tts: tts));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голоса'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Адам'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shop-preview-listen')));
    await tester.pumpAndSettle();
    expect(tts.speakCount, 1);

    // Закрытие шторки: pop модального маршрута — только stop, движок жив.
    final sheetContext = tester.element(
      find.byKey(const Key('shop-preview-sheet')),
    );
    Navigator.of(sheetContext).pop();
    await tester.pumpAndSettle();

    expect(tts.stopCalls, greaterThanOrEqualTo(1));
    expect(tts.disposeNowCalls, 0);

    // Повторное «Прослушать» после переоткрытия: движок не уничтожен,
    // повторной инициализации нет (idle-dispose 60 с ещё не истёк).
    await tester.tap(find.text('Адам'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-listen')));
    await tester.pumpAndSettle();

    expect(tts.speakCount, 2);
    expect(tts.disposeNowCalls, 0);
  });

  testWidgets('should_show_font_sample_and_keep_app_font_on_open', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShopScreen)),
    );
    final fontBefore = container
        .read(appThemeProvider)
        .textTheme
        .bodyMedium
        ?.fontFamily;

    await tester.tap(find.text('Шрифты'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Шрифт с засечками'));
    await tester.pumpAndSettle();

    // Образец шрифта вместо панграммы; приложение не изменилось (60b).
    final sample = tester.widget<Text>(
      find.byKey(const Key('shop-preview-font')),
    );
    expect(sample.data, 'Aa');
    expect(sample.style?.fontFamily, 'Faust Antiqua');
    expect(
      find.text('The quick brown fox jumps over the lazy dog'),
      findsNothing,
    );
    expect(
      container.read(appThemeProvider).textTheme.bodyMedium?.fontFamily,
      fontBefore,
    );
  });

  testWidgets('should_toggle_local_preview_and_keep_global_theme_on_close', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShopScreen)),
    );
    final schemeBefore = container.read(appThemeProvider).colorScheme;

    await tester.tap(find.text('Бронзовая рамка'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pumpAndSettle();

    // Превью локально: кнопка стала «Сбросить», глобальная тема не изменилась.
    expect(find.text('Сбросить'), findsOneWidget);
    expect(container.read(appThemeProvider).colorScheme, schemeBefore);

    // Повторный тап — сброс к текущему экипированному.
    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pumpAndSettle();
    expect(find.text('Попробовать'), findsOneWidget);

    // Закрытие шторки ничего не меняет в глобальной теме.
    await tester.tapAt(const Offset(400, 30));
    await tester.pumpAndSettle();
    expect(container.read(appThemeProvider).colorScheme, schemeBefore);
  });

  testWidgets('should_show_apply_when_owned_in_preview', (tester) async {
    await tester.pumpWidget(
      host(inventory: FakeInventoryRepository(purchased: ['frame_bronze'])),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Бронзовая рамка'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('shop-preview-apply')), findsOneWidget);
    expect(find.byKey(const Key('shop-preview-buy')), findsNothing);
  });

  testWidgets('should_show_only_selected_frame_in_try_preview', (tester) async {
    await tester.pumpWidget(
      host(
        inventory: FakeInventoryRepository(
          purchased: ['frame_bronze'],
          equipped: {ShopItemType.avatarFrame: 'frame_bronze'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Серебряная рамка'));
    await tester.pumpAndSettle();

    // До «Попробовать» превью показывает экипированную бронзовую рамку.
    final equippedFrame = tester.widget<DecoratedBox>(
      find.byKey(const Key('avatar-frame')),
    );
    expect(
      ((equippedFrame.decoration as BoxDecoration).border! as Border).top.color,
      const Color(0xFFCD7F32),
    );

    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pumpAndSettle();

    // В превью только выбранная рамка: экипированная погашена (63a).
    final disabledFrame = tester.widget<DecoratedBox>(
      find.byKey(const Key('avatar-frame')),
    );
    expect(disabledFrame.decoration, const BoxDecoration());
    final previewFrame = tester.widget<Container>(
      find.byKey(const Key('shop-preview-frame')),
    );
    expect(
      ((previewFrame.decoration! as BoxDecoration).border! as Border).top.color,
      const Color(0xFFC0C0C0),
    );
  });

  testWidgets('should_open_fullscreen_theme_preview_dialog_on_try', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShopScreen)),
    );
    final schemeBefore = container.read(appThemeProvider).colorScheme;

    await tester.tap(find.text('Темы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Океанская тема'));
    await tester.pumpAndSettle();

    // Старого мини-макета в шторке больше нет (61).
    expect(find.byKey(const Key('shop-preview-theme')), findsNothing);

    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Диалог с размытым фоном и реальным макетом Главного экрана (62b).
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(HomeScreenMockup), findsOneWidget);

    final expectedTheme = buildLightTheme(
      equipped: {ShopItemType.appTheme: ShopCatalog.byId('theme_ocean')!},
    );
    final expected = expectedTheme.colorScheme;
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const Key('home-mockup-scaffold')),
    );
    expect(scaffold.backgroundColor, expectedTheme.scaffoldBackgroundColor);
    final levelBadge = tester.widget<Container>(
      find.byKey(const Key('home-mockup-level')),
    );
    expect(
      (levelBadge.decoration! as BoxDecoration).color,
      expected.primaryContainer,
    );
    final hero = tester.widget<Ink>(find.byKey(const Key('home-mockup-hero')));
    final gradient =
        (hero.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors.first, expected.primary);
    final header = tester.widget<Text>(find.text('Обучение'));
    expect(header.style?.color, expected.primary);

    // Статические данные: серия, цель, игры и нижняя навигация.
    expect(find.text(S.daysInARow(2, AppLanguage.ru)), findsOneWidget);
    expect(find.text(S.wordsToday(40, 60, AppLanguage.ru)), findsOneWidget);
    expect(find.text('Чтение'), findsOneWidget);
    expect(find.text('Разговорник'), findsOneWidget);
    expect(find.byKey(const Key('home-mockup-nav')), findsOneWidget);

    // Закрытие: глобальная тема не изменилась.
    await tester.tap(find.byKey(const Key('shop-theme-preview-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-theme-preview')), findsNothing);
    expect(container.read(appThemeProvider).colorScheme, schemeBefore);
  });

  testWidgets('should_fit_theme_mockup_on_small_screen', (tester) async {
    tester.view.physicalSize = const Size(412, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Темы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Океанская тема'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Макет не переполняется на маленьком экране: контент скроллится (62b).
    expect(tester.takeException(), isNull);
    expect(find.byType(HomeScreenMockup), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(HomeScreenMockup),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
  });

  testWidgets('should_switch_theme_preview_between_light_and_dark', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShopScreen)),
    );
    final schemeBefore = container.read(appThemeProvider).colorScheme;

    await tester.tap(find.text('Темы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Океанская тема'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final ocean = ShopCatalog.byId('theme_ocean')!;
    final light = buildLightTheme(equipped: {ShopItemType.appTheme: ocean});
    final dark = buildDarkTheme(equipped: {ShopItemType.appTheme: ocean});
    final scaffold = find.byKey(const Key('home-mockup-scaffold'));

    // По умолчанию — светлая версия (приложение светлое).
    expect(
      tester.widget<Scaffold>(scaffold).backgroundColor,
      light.scaffoldBackgroundColor,
    );

    // Переключение на тёмную: scaffold, бейдж и hero в тёмных цветах (63b).
    await tester.tap(find.byKey(const Key('shop-theme-preview-mode')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Scaffold>(scaffold).backgroundColor,
      dark.scaffoldBackgroundColor,
    );
    final badge = tester.widget<Container>(
      find.byKey(const Key('home-mockup-level')),
    );
    expect(
      (badge.decoration! as BoxDecoration).color,
      dark.colorScheme.primaryContainer,
    );
    final hero = tester.widget<Ink>(find.byKey(const Key('home-mockup-hero')));
    final gradient =
        (hero.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors.first, dark.colorScheme.primary);

    // Обратно на светлую.
    await tester.tap(find.byKey(const Key('shop-theme-preview-mode')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Scaffold>(scaffold).backgroundColor,
      light.scaffoldBackgroundColor,
    );

    // Глобальная тема приложения не изменилась.
    expect(container.read(appThemeProvider).colorScheme, schemeBefore);
  });

  testWidgets('should_show_unique_font_and_color_samples_on_cards', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Шрифты'));
    await tester.pumpAndSettle();
    final fontSample = tester.widget<Text>(
      find.byKey(const Key('shop-card-font-font_serif')),
    );
    expect(fontSample.data, 'Aa');
    expect(fontSample.style?.fontFamily, 'Faust Antiqua');

    await tester.tap(find.text('Цвет текста'));
    await tester.pumpAndSettle();
    final colorSample = tester.widget<Text>(
      find.byKey(const Key('shop-card-color-text_purple')),
    );
    expect(colorSample.data, 'Aa');
    expect(colorSample.style?.color, const Color(0xFF6750A4));
  });

  testWidgets('should_open_animated_chat_preview_on_try_font', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShopScreen)),
    );
    final fontBefore = container
        .read(appThemeProvider)
        .textTheme
        .bodyMedium
        ?.fontFamily;

    await tester.tap(find.text('Шрифты'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Шрифт с засечками'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Размытый фон и сначала только сообщение пользователя.
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Привет, как дела?'), findsOneWidget);
    final botAppear = tester.widget<AnimatedOpacity>(
      find.byKey(const Key('shop-chat-preview-bot-appear')),
    );
    expect(botAppear.opacity, 0);

    // Через секунду появляется ответ Маффина.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("I'm fine, and you?"), findsOneWidget);

    // Шрифт предмета — только в тексте макета чата.
    final userText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('shop-chat-preview-user')),
        matching: find.byType(Text),
      ),
    );
    expect(userText.style?.fontFamily, 'Faust Antiqua');
    final botText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('shop-chat-preview-bot')),
        matching: find.byType(Text),
      ),
    );
    expect(botText.style?.fontFamily, 'Faust Antiqua');
    // «Закрыть» — стандартный стиль темы, шрифт только в пузырях (63a).
    final closeText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('shop-chat-preview-close')),
        matching: find.byType(Text),
      ),
    );
    expect(closeText.style, isNull);

    // Закрытие: шрифт приложения остался прежним.
    await tester.tap(find.byKey(const Key('shop-chat-preview-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-chat-preview')), findsNothing);
    expect(
      container.read(appThemeProvider).textTheme.bodyMedium?.fontFamily,
      fontBefore,
    );
  });

  testWidgets('should_apply_text_color_only_in_chat_preview', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShopScreen)),
    );
    final colorBefore = container
        .read(appThemeProvider)
        .textTheme
        .bodyMedium
        ?.color;

    await tester.tap(find.text('Цвет текста'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Фиолетовый текст'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));

    const purple = Color(0xFF6750A4);
    final userText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('shop-chat-preview-user')),
        matching: find.byType(Text),
      ),
    );
    expect(userText.style?.color, purple);
    final botText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('shop-chat-preview-bot')),
        matching: find.byType(Text),
      ),
    );
    expect(botText.style?.color, purple);
    // «Закрыть» — стандартный стиль темы, цвет только в пузырях (63a).
    final closeText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('shop-chat-preview-close')),
        matching: find.byType(Text),
      ),
    );
    expect(closeText.style, isNull);

    await tester.tap(find.byKey(const Key('shop-chat-preview-close')));
    await tester.pumpAndSettle();
    expect(
      container.read(appThemeProvider).textTheme.bodyMedium?.color,
      colorBefore,
    );
  });

  testWidgets('should_apply_custom_font_to_bubbles_only', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Шрифты'));
    await tester.pumpAndSettle();
    // Курсивный шрифт — 10-я карточка, ниже видимой области сетки.
    await tester.scrollUntilVisible(
      find.text('Курсивный шрифт'),
      200,
      scrollable: find.descendant(
        of: find.byKey(const Key('shop-grid-font')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Курсивный шрифт'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-try')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));

    // Семейство — у пользователя и бота; «Закрыть» стандартная (63a).
    for (final key in const [
      'shop-chat-preview-user',
      'shop-chat-preview-bot',
    ]) {
      final text = tester.widget<Text>(
        find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
      );
      expect(text.style?.fontFamily, 'Ronaldson-Italic', reason: key);
    }
    final closeText = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('shop-chat-preview-close')),
        matching: find.byType(Text),
      ),
    );
    expect(closeText.style, isNull);
  });

  testWidgets('should_apply_font_globally_after_apply_in_preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(inventory: FakeInventoryRepository(purchased: ['font_serif'])),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShopScreen)),
    );

    await tester.tap(find.text('Шрифты'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Шрифт с засечками'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shop-preview-apply')));
    await tester.pumpAndSettle();

    // «Применить» меняет шрифт всего приложения (57c, проверка 61).
    expect(
      container.read(appThemeProvider).textTheme.bodyMedium?.fontFamily,
      'Faust Antiqua',
    );
  });

  testWidgets('should_center_scrollable_tabs', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabBar.isScrollable, isTrue);
    expect(tabBar.tabAlignment, TabAlignment.center);
  });

  testWidgets('should_hide_price_when_item_owned', (tester) async {
    await tester.pumpWidget(
      host(inventory: FakeInventoryRepository(purchased: ['frame_bronze'])),
    );
    await tester.pumpAndSettle();

    // У купленной рамки нет ни цены, ни монеты; у некупленной — есть (62a).
    final ownedCard = find.byKey(const Key('shop-item-frame_bronze'));
    expect(
      find.descendant(of: ownedCard, matching: find.text('40')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: ownedCard,
        matching: find.byIcon(Icons.monetization_on),
      ),
      findsNothing,
    );
    expect(find.text('60'), findsOneWidget);
  });
}
