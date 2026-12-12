import 'dart:convert';
import 'dart:io';

import 'package:english_edu/core/avatar/avatar_storage.dart';
import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/presentation/widgets/user_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/usecases/fakes/fake_inventory_repository.dart';
import '../../domain/usecases/fakes/fake_settings_repository.dart';

/// Прозрачный PNG 1×1 для теста файлового аватара.
const _png1x1 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/'
    'PzWvWQAAAABJRU5ErkJggg==';

/// FutureBuilder файлового аватара: nullable-дженерик внутри byType
/// не парсится, нужен алиас.
typedef _AvatarFutureBuilder = FutureBuilder<File?>;

Widget host(
  UserSettings? settings, {
  AvatarStorage? storage,
  FakeInventoryRepository? inventory,
  bool showFrame = true,
}) => ProviderScope(
  overrides: [
    settingsRepositoryProvider.overrideWithValue(
      FakeSettingsRepository(settings),
    ),
    inventoryRepositoryProvider.overrideWithValue(
      inventory ?? FakeInventoryRepository(),
    ),
    if (storage != null) avatarStorageProvider.overrideWithValue(storage),
  ],
  child: MaterialApp(
    home: Scaffold(body: UserAvatar(size: 32, showFrame: showFrame)),
  ),
);

void main() {
  testWidgets('should_show_two_initials_when_nickname_has_two_words', (
    tester,
  ) async {
    await tester.pumpWidget(host(const UserSettings(nickname: 'Norman Smith')));
    await tester.pumpAndSettle();

    expect(find.text('NS'), findsOneWidget);
    expect(find.byIcon(Icons.person), findsNothing);
  });

  testWidgets('should_show_single_initial_when_nickname_has_one_word', (
    tester,
  ) async {
    await tester.pumpWidget(host(const UserSettings(nickname: 'norman')));
    await tester.pumpAndSettle();

    expect(find.text('N'), findsOneWidget);
  });

  testWidgets('should_take_first_two_words_when_nickname_has_many_words', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(const UserSettings(nickname: 'anna maria smith')),
    );
    await tester.pumpAndSettle();

    expect(find.text('AM'), findsOneWidget);
  });

  testWidgets('should_show_person_icon_when_nickname_absent', (tester) async {
    await tester.pumpWidget(host(null));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person), findsOneWidget);
  });

  testWidgets('should_show_person_icon_when_nickname_blank', (tester) async {
    await tester.pumpWidget(host(const UserSettings(nickname: '   ')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person), findsOneWidget);
  });

  testWidgets('should_fallback_to_initials_when_avatar_file_missing', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('user_avatar_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final storage = AvatarStorage(documentsDirectory: () async => dir);

    await tester.pumpWidget(
      host(
        UserSettings(
          nickname: 'Norman Smith',
          avatarPath: '${dir.path}/missing.jpg',
        ),
        storage: storage,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('NS'), findsOneWidget);
  });

  testWidgets('should_draw_equipped_frame_by_default', (tester) async {
    await tester.pumpWidget(
      host(
        null,
        inventory: FakeInventoryRepository(
          purchased: ['frame_bronze'],
          equipped: {ShopItemType.avatarFrame: 'frame_bronze'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('avatar-frame')), findsOneWidget);
  });

  testWidgets('should_skip_equipped_frame_when_show_frame_false', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        null,
        inventory: FakeInventoryRepository(
          purchased: ['frame_bronze'],
          equipped: {ShopItemType.avatarFrame: 'frame_bronze'},
        ),
        showFrame: false,
      ),
    );
    await tester.pumpAndSettle();

    // Рамка погашена: DecoratedBox с пустой декорацией (63a).
    final frame = tester.widget<DecoratedBox>(
      find.byKey(const Key('avatar-frame')),
    );
    expect(frame.decoration, const BoxDecoration());
  });

  testWidgets('should_keep_file_avatar_when_rebuilt_with_other_frame', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('user_avatar_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/avatar.png')
      ..writeAsBytesSync(base64Decode(_png1x1));
    final storage = AvatarStorage(documentsDirectory: () async => dir);
    // Одни и те же репозитории в обоих деревьях: смена showFrame не должна
    // сбрасывать провайдеры — только пересобрать аватар.
    final settingsRepo = FakeSettingsRepository(
      UserSettings(nickname: 'Norman Smith', avatarPath: file.path),
    );
    final inventoryRepo = FakeInventoryRepository();

    Widget tree({bool showFrame = true}) => ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settingsRepo),
        inventoryRepositoryProvider.overrideWithValue(inventoryRepo),
        avatarStorageProvider.overrideWithValue(storage),
      ],
      child: MaterialApp(
        home: Scaffold(body: UserAvatar(size: 32, showFrame: showFrame)),
      ),
    );

    await tester.pumpWidget(tree());
    await tester.pumpAndSettle();

    final futureBefore = tester
        .widget<_AvatarFutureBuilder>(find.byType(_AvatarFutureBuilder))
        .future;
    expect(tester.widget<Image>(find.byType(Image)).gaplessPlayback, isTrue);

    // Пересборка со сменой рамки не сбрасывает загрузку и не мигает (62a).
    await tester.pumpWidget(tree(showFrame: false));
    await tester.pump();

    final futureAfter = tester
        .widget<_AvatarFutureBuilder>(find.byType(_AvatarFutureBuilder))
        .future;
    expect(futureAfter, same(futureBefore));
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.person), findsNothing);
  });
}
