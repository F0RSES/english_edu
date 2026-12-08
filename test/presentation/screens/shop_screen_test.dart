import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/presentation/screens/shop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/usecases/fakes/fake_settings_repository.dart';

Widget host({UserSettings? settings}) => ProviderScope(
  overrides: [
    settingsRepositoryProvider.overrideWithValue(
      FakeSettingsRepository(settings),
    ),
  ],
  child: const MaterialApp(home: ShopScreen()),
);

void main() {
  testWidgets('should_show_title_and_coming_soon_when_opened', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Магазин'), findsOneWidget);
    expect(
      find.text('Магазин скоро откроется — копите монеты!'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.storefront_outlined), findsOneWidget);
  });

  testWidgets('should_switch_to_en_when_lang_en', (tester) async {
    await tester.pumpWidget(
      host(settings: const UserSettings(language: AppLanguage.en)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shop'), findsOneWidget);
    expect(
      find.text('The shop is coming soon — keep collecting coins!'),
      findsOneWidget,
    );
  });
}
