import 'package:drift/native.dart';
import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/di/review_log_id_generator.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'core/tts/fake_tts_service.dart';

void main() {
  testWidgets('boots inside ProviderScope with overrides', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          nextReviewLogIdProvider.overrideWithValue(
            NextReviewLogIdGenerator(1).next,
          ),
          onboardingSeenProvider.overrideWith(
            () => OnboardingSeen(seeded: true),
          ),
        ],
        child: const EnglishEduApp(),
      ),
    );

    await tester.pumpAndSettle();
    // Главный экран с пустой базой показывает «Все слова изучены», поэтому
    // признак загрузки — селектор уровня в AppBar (Phase 27a): пустая база
    // даёт дефолтный уровень A1.
    expect(find.text('A1'), findsOneWidget);

    // База закрывается до dispose дерева: drift держит таймеры кэша
    // watch-потоков, и binding ловит pending Timer (рекомендация drift).
    await db.close();
  });

  testWidgets('disposes TTS engine when app pauses (68)', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final tts = FakeTtsService();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          nextReviewLogIdProvider.overrideWithValue(
            NextReviewLogIdGenerator(1).next,
          ),
          onboardingSeenProvider.overrideWith(
            () => OnboardingSeen(seeded: true),
          ),
          ttsProvider.overrideWithValue(tts),
        ],
        child: const EnglishEduApp(),
      ),
    );
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(tts.disposeNowCalls, 1);

    await db.close();
  });
}
