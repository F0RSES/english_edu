import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:english_edu/core/chat_images/chat_image_picker.dart';
import 'package:english_edu/core/chat_images/chat_image_storage.dart';
import 'package:english_edu/core/chat_images/image_data_url.dart';
import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/stt/speech_input_port.dart';
import 'package:english_edu/data/ai/ai_client.dart';
import 'package:english_edu/domain/entities/chat_message.dart';
import 'package:english_edu/domain/entities/chat_session.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/chat_role.dart';
import 'package:english_edu/presentation/screens/chat_screen.dart';
import 'package:english_edu/presentation/widgets/ai_avatar.dart';
import 'package:english_edu/presentation/widgets/assistant_markdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../core/chat_images/fake_chat_image_picker.dart';
import '../../core/chat_images/fake_chat_image_storage.dart';
import '../../core/stt/fake_speech_input.dart';
import '../../core/tts/fake_tts_service.dart';
import '../../domain/usecases/fakes/fake_chat_repository.dart';
import '../../domain/usecases/fakes/fake_chat_session_repository.dart';
import '../../domain/usecases/fakes/fake_inventory_repository.dart';
import '../../domain/usecases/fakes/fake_settings_repository.dart';

final _now = DateTime.utc(2026, 11, 13, 12);

const _greeting =
    'Привет! Я Маффин 🧁. Твой личный помощник в английском. '
    'Задай любой вопрос или попроси объяснить слово!';

/// Валидный 1×1 PNG: Image.file в тестах декодируется без ошибок.
const _pngBytes = [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, //
  0, 0, 0, 1, 0, 0, 0, 1, 8, 6, 0, 0, 0, 31, 21, 196, 137, //
  0, 0, 0, 13, 73, 68, 65, 84, 120, 156, 99, 96, 0, 2, 0, 0, 5, 0, 1, //
  122, 94, 171, 63, 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130, //
];

http.Response okResponse({String content = 'Ответ бота'}) => http.Response(
  jsonEncode({'message': content}),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

ChatSession session({
  required int id,
  required String title,
  bool isPinned = false,
  DateTime? updatedAtUtc,
}) => ChatSession(
  id: id,
  title: title,
  isPinned: isPinned,
  createdAtUtc: updatedAtUtc ?? _now,
  updatedAtUtc: updatedAtUtc ?? _now,
);

ChatMessage message({
  required int id,
  required int sessionId,
  required String content,
  ChatRole role = ChatRole.user,
}) => ChatMessage(
  id: id,
  sessionId: sessionId,
  role: role,
  content: content,
  createdAtUtc: _now,
);

/// Реальный файловый IO (base64-изолят) завершается только вне FakeAsync-
/// зоны testWidgets; цепочка await-шагов требует чередования окон реального
/// времени и pump (Phase 76a).
Future<void> _settleRealIo(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Widget host({
  required FakeChatRepository chat,
  required http.Client httpClient,
  FakeChatSessionRepository? sessions,
  UserSettings? settings,
  FakeSettingsRepository? settingsRepository,
  String? initialContext,
  SpeechInputPort? stt,
  ChatImagePickerPort? imagePicker,
  ChatImageStoragePort? imageStorage,
  FakeTtsService? tts,
}) => ProviderScope(
  overrides: [
    if (stt != null) speechInputProvider.overrideWithValue(stt),
    if (tts != null) ttsProvider.overrideWithValue(tts),
    if (imagePicker != null)
      chatImagePickerProvider.overrideWithValue(imagePicker),
    if (imageStorage != null)
      chatImageStorageProvider.overrideWithValue(imageStorage),
    chatRepositoryProvider.overrideWithValue(chat),
    chatSessionRepositoryProvider.overrideWithValue(
      sessions ?? FakeChatSessionRepository(),
    ),
    aiClientProvider.overrideWithValue(AiClient(httpClient)),
    settingsRepositoryProvider.overrideWithValue(
      settingsRepository ?? FakeSettingsRepository(settings),
    ),
    inventoryRepositoryProvider.overrideWithValue(FakeInventoryRepository()),
    clockProvider.overrideWithValue(() => _now),
  ],
  child: MaterialApp(home: ChatScreen(initialContext: initialContext)),
);

/// Рекурсивный поиск жирного span с [text] в дереве RichText
/// (Markdown-рендер ответа ассистента, Phase 45; w600 — Phase 47).
bool _spanHasBold(InlineSpan span, String text) {
  if (span is! TextSpan) {
    return false;
  }
  if (span.style?.fontWeight == FontWeight.w600 &&
      (span.text?.contains(text) ?? false)) {
    return true;
  }
  final children = span.children;
  return children != null && children.any((child) => _spanHasBold(child, text));
}

bool _hasBoldSpan(WidgetTester tester, String text) => tester
    .widgetList<RichText>(find.byType(RichText))
    .any((rich) => _spanHasBold(rich.text, text));

void main() {
  // Аватар повторяет анимацию вечно: без запрета анимаций pumpAndSettle
  // не завершится. Запрет уважается и роутами (меню/диалоги открываются
  // мгновенно), в отличие от TickerMode, который морозит и их.
  setUp(() {
    TestWidgetsFlutterBinding
        .instance
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });

  testWidgets('renders empty state with greeting', (tester) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_greeting), findsOneWidget);
  });

  testWidgets('initialContext prefills the input without sending', (
    tester,
  ) async {
    const prompt =
        "Расскажи подробнее про слово 'could' (перевод: мог, "
        'часть речи: verb). Какие у него формы, примеры использования '
        'и типичные ошибки?';
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        initialContext: prompt,
      ),
    );
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, prompt);
    // Контекст не отправляется автоматически: приветствие ещё на месте
    // (после отправки оно исчезает — см. тест отправки выше).
    expect(find.text(_greeting), findsOneWidget);
  });

  testWidgets('app bar shows Muffin title without avatar', (tester) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    // Phase 44: в AppBar только текст; аватар — лишь в приветствии.
    expect(find.text('Маффин'), findsOneWidget);
    expect(find.byType(AiAvatar), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Hero && w.tag == 'main_chat_hero'),
      findsNothing,
    );
  });

  testWidgets('messages show messenger-style avatars', (tester) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    // До отправки: только аватар приветствия (AppBar без аватара, Phase 44).
    expect(find.byType(AiAvatar), findsOneWidget);
    expect(find.byIcon(Icons.person), findsNothing);

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    // После отправки: пузырь ассистента; у пузыря юзера — person.
    expect(find.byType(AiAvatar), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.text('Привет'), findsOneWidget);
    expect(find.text('Ответ бота'), findsOneWidget);
  });

  testWidgets('typing message and sending adds to list', (tester) async {
    final chat = FakeChatRepository();
    await tester.pumpWidget(
      host(chat: chat, httpClient: MockClient((_) async => okResponse())),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    expect(find.text('Привет'), findsOneWidget);
    expect(find.text('Ответ бота'), findsOneWidget);
    expect(chat.messages.length, 2);
    expect(find.text(_greeting), findsNothing);
  });

  testWidgets('shows typing indicator while sending', (tester) async {
    final gate = Completer<void>();
    final chat = FakeChatRepository();
    await tester.pumpWidget(
      host(
        chat: chat,
        httpClient: MockClient((_) async {
          await gate.future;
          return okResponse();
        }),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pump();

    expect(find.byKey(const Key('chat-typing-indicator')), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-typing-indicator')), findsNothing);
    expect(find.text('Ответ бота'), findsOneWidget);
  });

  testWidgets('typing indicator pulses while sending', (tester) async {
    // Анимации включены (в setUp они запрещены): точки пульсируют (64b).
    TestWidgetsFlutterBinding
            .instance
            .platformDispatcher
            .accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    final gate = Completer<void>();
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async {
          await gate.future;
          return okResponse();
        }),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pump();

    final indicator = find.byKey(const Key('chat-typing-indicator'));
    expect(indicator, findsOneWidget);
    double firstDotOpacity() => tester
        .widgetList<Opacity>(
          find.descendant(of: indicator, matching: find.byType(Opacity)),
        )
        .first
        .opacity;
    final before = firstDotOpacity();
    await tester.pump(const Duration(milliseconds: 300));
    expect(firstDotOpacity(), isNot(before));

    gate.complete();
    // Индикатор транзиентный: после ответа тикер удаляется вместе с ним,
    // поэтому pumpAndSettle завершается.
    await tester.pumpAndSettle();
    expect(indicator, findsNothing);
    expect(find.text('Ответ бота'), findsOneWidget);
  });

  testWidgets('bot reply types out gradually and is saved immediately', (
    tester,
  ) async {
    TestWidgetsFlutterBinding
            .instance
            .platformDispatcher
            .accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    final reply = List.filled(
      4,
      'Маффин печатает длинный ответ символ за символом.',
    ).join(' ');
    final gate = Completer<void>();
    final chat = FakeChatRepository();
    await tester.pumpWidget(
      host(
        chat: chat,
        httpClient: MockClient((_) async {
          await gate.future;
          return okResponse(content: reply);
        }),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pump();
    gate.complete();

    // Прокручиваем асинхронную цепочку ответа маленькими шагами, пока
    // индикатор не сменится пузырём; pumpAndSettle здесь нельзя — он
    // допечатал бы текст до конца.
    var guard = 0;
    while (find
            .byKey(const Key('chat-typing-indicator'))
            .evaluate()
            .isNotEmpty &&
        guard < 100) {
      await tester.pump(const Duration(milliseconds: 20));
      guard++;
    }
    expect(find.byKey(const Key('chat-typing-indicator')), findsNothing);

    // В БД ответ уже полный, в UI — только начало (64b).
    expect(chat.messages.last.content, reply);
    final markdown = tester.widget<AssistantMarkdown>(
      find.byType(AssistantMarkdown),
    );
    expect(markdown.data.length, lessThan(reply.length));
    expect(reply.startsWith(markdown.data), isTrue);

    // Допечатываем до конца: pumpAndSettle не ждёт таймеры между тиками,
    // поэтому проматываем время печати явно.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.textContaining(reply), findsOneWidget);
  });

  testWidgets('shows error snackbar on failure', (tester) async {
    final chat = FakeChatRepository();
    await tester.pumpWidget(
      host(
        chat: chat,
        httpClient: MockClient((_) async => http.Response('boom', 500)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Не удалось получить ответ, проверьте интернет'),
      findsOneWidget,
    );
    // Сообщение пользователя переживает ошибку AI.
    expect(chat.messages.length, 1);
  });

  testWidgets('clear history asks for confirmation and empties the list', (
    tester,
  ) async {
    final chat = FakeChatRepository([
      message(id: 1, sessionId: 1, content: 'Старое сообщение'),
    ]);
    final sessions = FakeChatSessionRepository([
      session(id: 1, title: 'Старый чат'),
    ]);
    await tester.pumpWidget(
      host(
        chat: chat,
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Старое сообщение'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Очистить историю'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Очистить'));
    await tester.pumpAndSettle();

    expect(chat.messages, isEmpty);
    expect(find.text('Старое сообщение'), findsNothing);
    expect(find.text(_greeting), findsOneWidget);
  });

  testWidgets('switches to EN labels when lang=en', (tester) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        settings: const UserSettings(language: AppLanguage.en),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Muffin'), findsOneWidget);
    expect(
      find.text(
        "Hi! I'm Muffin 🧁. Your personal English assistant. "
        'Ask me anything or ask to explain a word!',
      ),
      findsOneWidget,
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.hintText, 'Ask about English...');

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear history'));
    await tester.pumpAndSettle();

    expect(find.text('Clear history?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Clear'), findsOneWidget);
  });

  testWidgets('drawer shows sessions grouped by time with pinned on top', (
    tester,
  ) async {
    final sessions = FakeChatSessionRepository([
      session(
        id: 1,
        title: 'Закреплённый старый',
        isPinned: true,
        updatedAtUtc: _now.subtract(const Duration(days: 30)),
      ),
      session(id: 2, title: 'Сегодняшний'),
      session(
        id: 3,
        title: 'Вчерашний',
        updatedAtUtc: _now.subtract(const Duration(days: 1)),
      ),
      session(
        id: 4,
        title: 'Недельный',
        updatedAtUtc: _now.subtract(const Duration(days: 5)),
      ),
      session(
        id: 5,
        title: 'Древний',
        updatedAtUtc: _now.subtract(const Duration(days: 10)),
      ),
    ]);
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('История чатов'), findsOneWidget);
    expect(find.text('Закрепленные'), findsOneWidget);
    expect(find.text('Сегодня'), findsOneWidget);
    expect(find.text('Вчера'), findsOneWidget);
    expect(find.text('Последние 7 дней'), findsOneWidget);
    expect(find.text('Старые'), findsOneWidget);
    expect(find.text('Закреплённый старый'), findsOneWidget);
    expect(find.text('Сегодняшний'), findsOneWidget);
    expect(find.text('Вчерашний'), findsOneWidget);
    expect(find.text('Недельный'), findsOneWidget);
    expect(find.text('Древний'), findsOneWidget);
  });

  testWidgets('restores most recent session on open', (tester) async {
    final chat = FakeChatRepository([
      message(id: 1, sessionId: 1, content: 'Сообщение первого'),
      message(id: 2, sessionId: 2, content: 'Сообщение второго'),
    ]);
    final sessions = FakeChatSessionRepository([
      session(
        id: 1,
        title: 'Первый',
        updatedAtUtc: _now.subtract(const Duration(hours: 1)),
      ),
      session(id: 2, title: 'Второй'),
    ]);
    await tester.pumpWidget(
      host(
        chat: chat,
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Сообщение второго'), findsOneWidget);
    expect(find.text('Сообщение первого'), findsNothing);
    expect(find.text(_greeting), findsNothing);
  });

  testWidgets('selecting a session in drawer loads its messages', (
    tester,
  ) async {
    final chat = FakeChatRepository([
      message(id: 1, sessionId: 1, content: 'Сообщение первого'),
      message(id: 2, sessionId: 2, content: 'Сообщение второго'),
    ]);
    final sessions = FakeChatSessionRepository([
      session(
        id: 1,
        title: 'Первый',
        updatedAtUtc: _now.subtract(const Duration(hours: 1)),
      ),
      session(id: 2, title: 'Второй'),
    ]);
    await tester.pumpWidget(
      host(
        chat: chat,
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Первый'));
    await tester.pumpAndSettle();

    expect(find.text('Сообщение первого'), findsOneWidget);
    expect(find.text('Сообщение второго'), findsNothing);
    // Drawer закрылся после выбора.
    expect(find.text('История чатов'), findsNothing);
  });

  testWidgets('initialContext starts a new chat despite existing sessions', (
    tester,
  ) async {
    final chat = FakeChatRepository([
      message(id: 1, sessionId: 1, content: 'Старое сообщение'),
    ]);
    final sessions = FakeChatSessionRepository([
      session(id: 1, title: 'Старый чат'),
    ]);
    await tester.pumpWidget(
      host(
        chat: chat,
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
        initialContext: 'Вопрос про слово could',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_greeting), findsOneWidget);
    expect(find.text('Старое сообщение'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Вопрос про слово could');
  });

  testWidgets('highlights the active session in drawer', (tester) async {
    final sessions = FakeChatSessionRepository([
      session(id: 1, title: 'Активный'),
      session(
        id: 2,
        title: 'Неактивный',
        updatedAtUtc: _now.subtract(const Duration(hours: 1)),
      ),
    ]);
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    final active = tester.widget<ListTile>(
      find.byKey(const Key('chat-session-1')),
    );
    final inactive = tester.widget<ListTile>(
      find.byKey(const Key('chat-session-2')),
    );
    expect(active.selected, isTrue);
    expect(inactive.selected, isFalse);
  });

  testWidgets('renames a session from the bottom sheet', (tester) async {
    final sessions = FakeChatSessionRepository([
      session(id: 1, title: 'Старое имя'),
    ]);
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-session-menu-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-session-rename')));
    await tester.pumpAndSettle();

    expect(find.text('Переименовать чат'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('chat-rename-field')),
      'Новое имя',
    );
    await tester.tap(find.byKey(const Key('chat-rename-save')));
    await tester.pumpAndSettle();

    expect(sessions.sessions.single.title, 'Новое имя');
    // Переименование не дергает updatedAt: список не прыгает.
    expect(sessions.sessions.single.updatedAtUtc, _now);
    expect(find.text('Новое имя'), findsOneWidget);
    expect(find.text('Старое имя'), findsNothing);
  });

  testWidgets('pins a session from the bottom sheet', (tester) async {
    final sessions = FakeChatSessionRepository([
      session(id: 1, title: 'Обычный чат'),
    ]);
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Закрепленные'), findsNothing);

    await tester.tap(find.byKey(const Key('chat-session-menu-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-session-pin')));
    await tester.pumpAndSettle();

    expect(sessions.sessions.single.isPinned, isTrue);
    expect(sessions.sessions.single.updatedAtUtc, _now);
    expect(find.text('Закрепленные'), findsOneWidget);
  });

  testWidgets('long press enters selection mode instead of the sheet', (
    tester,
  ) async {
    final sessions = FakeChatSessionRepository([session(id: 1, title: 'Чат')]);
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('chat-session-1')));
    await tester.pumpAndSettle();

    expect(find.text('Выбрано: 1'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('Переименовать'), findsNothing);
  });

  testWidgets('deletes active session with confirmation and resets to new', (
    tester,
  ) async {
    final chat = FakeChatRepository([
      message(id: 1, sessionId: 1, content: 'Сообщение активного'),
    ]);
    final sessions = FakeChatSessionRepository([
      session(id: 1, title: 'Активный чат'),
    ]);
    await tester.pumpWidget(
      host(
        chat: chat,
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Сообщение активного'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-session-menu-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-session-delete')));
    await tester.pumpAndSettle();

    expect(find.text('Удалить чат?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chat-delete-confirm')));
    await tester.pumpAndSettle();

    expect(sessions.sessions, isEmpty);
    // Экран сброшен в новый чат: приветствие вместо сообщений.
    expect(find.text(_greeting), findsOneWidget);
    expect(find.text('Сообщение активного'), findsNothing);
  });

  testWidgets('new chat button resets to empty state', (tester) async {
    final chat = FakeChatRepository([
      message(id: 1, sessionId: 1, content: 'Сообщение активного'),
    ]);
    final sessions = FakeChatSessionRepository([
      session(id: 1, title: 'Активный чат'),
    ]);
    await tester.pumpWidget(
      host(
        chat: chat,
        sessions: sessions,
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-new-chat-button')));
    await tester.pumpAndSettle();

    expect(find.text(_greeting), findsOneWidget);
    expect(find.text('Сообщение активного'), findsNothing);
    // Пустая сессия в БД не создаётся: список не засоряется.
    expect(sessions.sessions, hasLength(1));
  });

  testWidgets('shows nickname initials in the user bubble', (tester) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        settings: const UserSettings(nickname: 'Norman Smith'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    expect(find.text('NS'), findsOneWidget);
    expect(find.byIcon(Icons.person), findsNothing);
  });

  testWidgets('failed send in new chat keeps session for the next send', (
    tester,
  ) async {
    final chat = FakeChatRepository();
    final sessions = FakeChatSessionRepository();
    var calls = 0;
    await tester.pumpWidget(
      host(
        chat: chat,
        sessions: sessions,
        httpClient: MockClient((_) async {
          calls++;
          return calls == 1 ? http.Response('boom', 500) : okResponse();
        }),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Первый вопрос');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();
    expect(sessions.sessions, hasLength(1));

    // SnackBar ошибки перекрывает поле ввода: ждём его автозакрытия.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Второй вопрос');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    // Дубль сессии не создан: все сообщения в одном диалоге.
    expect(sessions.sessions, hasLength(1));
    expect(chat.messages, hasLength(3));
    expect(
      chat.messages.every((m) => m.sessionId == sessions.sessions.single.id),
      isTrue,
    );
  });

  testWidgets('assistant markdown renders bold without raw asterisks', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({'message': '**hello**'}),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    // Сырых звёзд нет, жирный span отрендерен (Phase 45).
    expect(find.text('**hello**'), findsNothing);
    expect(_hasBoldSpan(tester, 'hello'), isTrue);
  });

  testWidgets('user message keeps raw markdown text', (tester) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '**hello**');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    // Пользовательский пузырь — обычный Text: звёзды видны как есть.
    expect(find.text('**hello**'), findsOneWidget);
  });

  testWidgets('long markdown answer with code block does not overflow', (
    tester,
  ) async {
    final longLine = 'x' * 300;
    final answer =
        'Вот примеры:\n\n'
        '- First example sentence\n'
        '- Second example sentence\n\n'
        '```\n$longLine\n```\n\n'
        'И очень длинное слово: ${'y' * 200}.';
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({'message': answer}),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Примеры');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    // Переполнения ловятся тестовым фреймворком; здесь — явная проверка.
    expect(tester.takeException(), isNull);
    expect(find.textContaining('First example sentence'), findsOneWidget);
    expect(find.textContaining('Second example sentence'), findsOneWidget);
  });

  testWidgets('send passes the Markdown system prompt to the proxy', (
    tester,
  ) async {
    Object? capturedBody;
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((request) async {
          capturedBody = jsonDecode(request.body);
          return okResponse();
        }),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();

    // Инструкция про Markdown уходит первым сообщением (Phase 46).
    expect(capturedBody, {
      'type': 'chat',
      'messages': [
        {
          'role': 'system',
          'content': allOf(
            contains('Markdown'),
            contains('жирный'),
            contains('списки'),
            contains('блоки кода'),
          ),
        },
        {'role': 'user', 'content': 'Привет'},
      ],
      'word': 'A1',
    });
  });

  testWidgets('should_show_mic_button_when_chat_opened (75a)', (tester) async {
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-mic-button')), findsOneWidget);
    expect(find.byIcon(Icons.mic), findsOneWidget);
  });

  testWidgets('should_fill_input_with_speech_when_mic_tapped (75a)', (
    tester,
  ) async {
    final stt = FakeSpeechInput();
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        stt: stt,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-mic-button')));
    await tester.pumpAndSettle();

    expect(stt.prepareCalls, 1);
    expect(stt.startCalls, 1);
    expect(find.byIcon(Icons.stop), findsOneWidget);

    stt.emitPartial('привет');
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'привет');

    stt.emitFinal('привет маффин');
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.mic), findsOneWidget);
    expect(field.controller!.text, 'привет маффин');
  });

  testWidgets('should_show_permission_snackbar_when_mic_denied (75a)', (
    tester,
  ) async {
    final stt = FakeSpeechInput()
      ..prepareResult = false
      ..permission = false;
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        stt: stt,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-mic-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Разрешите доступ к микрофону в настройках'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.mic_off), findsOneWidget);
    expect(stt.startCalls, 0);
  });

  testWidgets('should_show_unavailable_snackbar_when_no_recognizer (75a)', (
    tester,
  ) async {
    final stt = FakeSpeechInput()..prepareResult = false;
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        stt: stt,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-mic-button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Распознавание речи недоступно на этом устройстве'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.mic_off), findsOneWidget);
    expect(stt.startCalls, 0);
  });

  testWidgets('should_show_error_snackbar_when_recognition_fails (75a)', (
    tester,
  ) async {
    final stt = FakeSpeechInput();
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        stt: stt,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-mic-button')));
    await tester.pumpAndSettle();
    stt.emitError('network timeout');
    await tester.pumpAndSettle();

    expect(find.textContaining('Ошибка распознавания'), findsOneWidget);
    expect(find.byIcon(Icons.mic_off), findsOneWidget);
  });

  testWidgets('should_stop_listening_when_mic_tapped_again (75a)', (
    tester,
  ) async {
    final stt = FakeSpeechInput();
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        stt: stt,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-mic-button')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.stop), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat-mic-button')));
    await tester.pumpAndSettle();

    expect(stt.stopCalls, 1);
    expect(find.byIcon(Icons.mic), findsOneWidget);
  });

  testWidgets('should_keep_typed_text_when_dictation_appends (75a)', (
    tester,
  ) async {
    final stt = FakeSpeechInput();
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        initialContext: 'hello',
        stt: stt,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-mic-button')));
    await tester.pumpAndSettle();
    stt.emitFinal('world');
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'hello world');
  });

  testWidgets('should_show_preview_and_caption_when_image_picked (76a)', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('chat_img_pick');
    addTearDown(() => dir.deleteSync(recursive: true));
    final picked = File('${dir.path}/picked.jpg')..writeAsBytesSync(_pngBytes);
    final picker = FakeChatImagePicker()..resultPath = picked.path;
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        imagePicker: picker,
        imageStorage: FakeChatImageStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-attach-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-pick-gallery')));
    await tester.pumpAndSettle();
    await _settleRealIo(tester);

    expect(picker.pickCalls, 1);
    expect(find.text('Не удалось выбрать изображение'), findsNothing);
    expect(picker.lastFromCamera, isFalse);
    expect(find.byKey(const Key('chat-image-preview')), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'Опиши изображение и помоги с английским');
  });

  testWidgets('should_use_camera_when_camera_source_tapped (76a)', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('chat_img_camera');
    addTearDown(() => dir.deleteSync(recursive: true));
    final picked = File('${dir.path}/picked.jpg')..writeAsBytesSync(_pngBytes);
    final picker = FakeChatImagePicker()..resultPath = picked.path;
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        imagePicker: picker,
        imageStorage: FakeChatImageStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-attach-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-pick-camera')));
    await tester.pumpAndSettle();
    await _settleRealIo(tester);

    expect(picker.lastFromCamera, isTrue);
    expect(find.byKey(const Key('chat-image-preview')), findsOneWidget);
  });

  testWidgets('should_send_chat_vision_when_image_attached (76a)', (
    tester,
  ) async {
    Object? capturedBody;
    final dir = Directory.systemTemp.createTempSync('chat_img_send');
    addTearDown(() => dir.deleteSync(recursive: true));
    final picked = File('${dir.path}/picked.jpg')..writeAsBytesSync(_pngBytes);
    final picker = FakeChatImagePicker()..resultPath = picked.path;
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((request) async {
          capturedBody = jsonDecode(request.body);
          return okResponse(content: 'На фото кот');
        }),
        imagePicker: picker,
        imageStorage: FakeChatImageStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-attach-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-pick-gallery')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-send-button')));
    await tester.pumpAndSettle();
    await _settleRealIo(tester);

    expect(capturedBody, {
      'type': 'chat_vision',
      'word': 'Опиши изображение и помоги с английским',
      'imageBase64': startsWith('data:image/jpeg;base64,'),
    });
    expect(find.byKey(const Key('chat-image-preview')), findsNothing);
    // Миниатюра изображения в пузыре пользователя (Phase 76a);
    // AiAvatar — AssetImage, ищем именно FileImage.
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is FileImage,
      ),
      findsOneWidget,
    );
  });

  testWidgets('should_show_snackbar_when_picker_fails (76a)', (tester) async {
    final picker = FakeChatImagePicker()..error = Exception('picker failed');
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        imagePicker: picker,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-attach-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-pick-gallery')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось выбрать изображение'), findsOneWidget);
    expect(find.byKey(const Key('chat-image-preview')), findsNothing);
  });

  testWidgets('should_remove_preview_when_cross_tapped (76a)', (tester) async {
    final dir = Directory.systemTemp.createTempSync('chat_img_remove');
    addTearDown(() => dir.deleteSync(recursive: true));
    final picked = File('${dir.path}/picked.jpg')..writeAsBytesSync(_pngBytes);
    final picker = FakeChatImagePicker()..resultPath = picked.path;
    await tester.pumpWidget(
      host(
        chat: FakeChatRepository(),
        httpClient: MockClient((_) async => okResponse()),
        imagePicker: picker,
        imageStorage: FakeChatImageStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chat-attach-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-pick-gallery')));
    await tester.pumpAndSettle();
    await _settleRealIo(tester);
    expect(find.byKey(const Key('chat-image-preview')), findsOneWidget);

    await tester.tap(find.byKey(const Key('chat-image-remove')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chat-image-preview')), findsNothing);
  });

  group('assistant TTS button (76b)', () {
    /// Чат с историей: сообщение пользователя id=1, ответ ассистента id=2.
    Future<FakeTtsService> pumpChatWithHistory(
      WidgetTester tester, {
      UserSettings? settings,
      String assistantContent = '**Hello** there.',
    }) async {
      final tts = FakeTtsService();
      final chat = FakeChatRepository([
        message(id: 1, sessionId: 1, content: 'My question'),
        message(
          id: 2,
          sessionId: 1,
          content: assistantContent,
          role: ChatRole.assistant,
        ),
      ]);
      final sessions = FakeChatSessionRepository([
        session(id: 1, title: 'Session'),
      ]);
      await tester.pumpWidget(
        host(
          chat: chat,
          sessions: sessions,
          httpClient: MockClient((_) async => okResponse()),
          settings: settings,
          tts: tts,
        ),
      );
      await tester.pumpAndSettle();
      return tts;
    }

    testWidgets('assistant bubble has TTS button, user bubble does not', (
      tester,
    ) async {
      await pumpChatWithHistory(tester);

      expect(find.byKey(const Key('message-tts-button-2')), findsOneWidget);
      expect(find.byKey(const Key('message-tts-button-1')), findsNothing);
    });

    testWidgets('empty assistant message has no TTS button', (tester) async {
      await pumpChatWithHistory(tester, assistantContent: '   ');

      expect(find.byKey(const Key('message-tts-button-2')), findsNothing);
    });

    testWidgets('tap calls speakText with content, voice and settings speed', (
      tester,
    ) async {
      final tts = await pumpChatWithHistory(
        tester,
        settings: UserSettings.defaults().copyWith(ttsSpeed: 0.8),
      );

      await tester.tap(find.byKey(const Key('message-tts-button-2')));
      await tester.pumpAndSettle();

      expect(tts.speakTextCount, 1);
      // Очистка Markdown — внутри speakText (ADR-073): UI передаёт content
      // как есть, «очищенный текст доходит до движка» проверяет сервис-тест.
      expect(tts.lastSpokenText, '**Hello** there.');
      expect(tts.lastSpokenVoiceId, 'en_US-lessac-medium');
      expect(tts.lastSpokenSpeed, 0.8);
    });

    testWidgets('button shows stop while speaking and resets after', (
      tester,
    ) async {
      final tts = await pumpChatWithHistory(tester);
      final gate = Completer<void>();
      tts.speakTextCompleter = gate;
      final button = find.byKey(const Key('message-tts-button-2'));

      await tester.tap(button);
      await tester.pump();

      expect(
        find.descendant(of: button, matching: find.byIcon(Icons.stop)),
        findsOneWidget,
      );

      gate.complete();
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: button, matching: find.byIcon(Icons.volume_up)),
        findsOneWidget,
      );
    });

    testWidgets('second tap while speaking stops playback', (tester) async {
      final tts = await pumpChatWithHistory(tester);
      final gate = Completer<void>();
      tts.speakTextCompleter = gate;
      final button = find.byKey(const Key('message-tts-button-2'));

      await tester.tap(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();

      expect(tts.stopCalls, 1);
      expect(
        find.descendant(of: button, matching: find.byIcon(Icons.volume_up)),
        findsOneWidget,
      );

      gate.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('TTS failure shows SnackBar and resets button', (tester) async {
      final tts = await pumpChatWithHistory(tester);
      tts.speakTextThrows = true;
      final button = find.byKey(const Key('message-tts-button-2'));

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('Озвучка недоступна'), findsOneWidget);
      expect(
        find.descendant(of: button, matching: find.byIcon(Icons.volume_up)),
        findsOneWidget,
      );
    });
  });

  group('voice mode (76c)', () {
    /// Чат с фейками STT/TTS и доступом к репозиторию настроек.
    Future<
      ({
        FakeSpeechInput stt,
        FakeTtsService tts,
        FakeSettingsRepository settings,
        FakeChatRepository chat,
      })
    >
    pumpVoiceChat(
      WidgetTester tester, {
      http.Client? httpClient,
      bool voiceMode = true,
      String? initialContext,
    }) async {
      final stt = FakeSpeechInput();
      final tts = FakeTtsService();
      final settings = FakeSettingsRepository(
        UserSettings.defaults().copyWith(voiceMode: voiceMode),
      );
      final chat = FakeChatRepository();
      await tester.pumpWidget(
        host(
          chat: chat,
          httpClient: httpClient ?? MockClient((_) async => okResponse()),
          stt: stt,
          tts: tts,
          settingsRepository: settings,
          initialContext: initialContext,
        ),
      );
      await tester.pumpAndSettle();
      return (stt: stt, tts: tts, settings: settings, chat: chat);
    }

    Finder pttButton() => find.byKey(const Key('chat-voice-ptt-button'));

    testWidgets('voice mode shows PTT and status, hides text panel', (
      tester,
    ) async {
      await pumpVoiceChat(tester);

      expect(pttButton(), findsOneWidget);
      expect(find.text('Ваш ход'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.byKey(const Key('chat-mic-button')), findsNothing);
      expect(find.byKey(const Key('chat-send-button')), findsNothing);
    });

    testWidgets('toggle switches mode and persists the setting', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(tester, voiceMode: false);
      expect(pttButton(), findsNothing);

      await tester.tap(find.byKey(const Key('chat-voice-mode-toggle')));
      await tester.pumpAndSettle();

      expect(pttButton(), findsOneWidget);
      expect((await fakes.settings.get()).voiceMode, isTrue);

      await tester.tap(find.byKey(const Key('chat-voice-mode-toggle')));
      await tester.pumpAndSettle();

      expect(pttButton(), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect((await fakes.settings.get()).voiceMode, isFalse);
    });

    testWidgets('hold listens with limits, release auto-sends', (tester) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();

      expect(fakes.stt.startCalls, 1);
      expect(fakes.stt.lastListenFor, const Duration(seconds: 30));
      expect(fakes.stt.lastPauseFor, const Duration(seconds: 2));
      expect(find.text('Слушаю…'), findsOneWidget);

      fakes.stt.emitPartial('Hello there');
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('chat-voice-partial'))).data,
        'Hello there',
      );

      await gesture.up();
      await tester.pumpAndSettle();

      // Автоотправка без кнопки «Отправить»: вопрос ушёл, ответ получен.
      expect(fakes.stt.stopCalls, 1);
      expect(fakes.chat.messages, hasLength(2));
      expect(fakes.chat.messages.first.content, 'Hello there');
      expect(find.text('Ответ бота'), findsOneWidget);
      // Автоозвучка голосового режима — тем же speakText, что и кнопка 76b.
      expect(fakes.tts.speakTextCount, 1);
      expect(fakes.tts.lastSpokenText, 'Ответ бота');
      expect(find.text('Ваш ход'), findsOneWidget);
      // Успешное распознавание: SnackBar «Речь не распознана» нет (77b).
      expect(find.text('Речь не распознана'), findsNothing);
    });

    testWidgets('statuses follow listening, thinking, speaking, idle', (
      tester,
    ) async {
      final httpGate = Completer<void>();
      final fakes = await pumpVoiceChat(
        tester,
        httpClient: MockClient((_) async {
          await httpGate.future;
          return okResponse();
        }),
      );
      final ttsGate = Completer<void>();
      fakes.tts.speakTextCompleter = ttsGate;

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      expect(find.text('Слушаю…'), findsOneWidget);

      fakes.stt.emitPartial('Question');
      await gesture.up();
      await tester.pump();
      expect(find.text('Думаю…'), findsOneWidget);

      httpGate.complete();
      // Цепочка ответа → история → автоозвучка: ждём статус, а не N кадров.
      var speaking = false;
      for (var i = 0; i < 20 && !speaking; i++) {
        await tester.pump();
        speaking = find.text('Отвечаю…').evaluate().isNotEmpty;
      }
      expect(find.text('Отвечаю…'), findsOneWidget);

      ttsGate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Ваш ход'), findsOneWidget);
    });

    testWidgets('stop button interrupts auto-TTS', (tester) async {
      final fakes = await pumpVoiceChat(tester);
      final ttsGate = Completer<void>();
      fakes.tts.speakTextCompleter = ttsGate;

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      fakes.stt.emitPartial('Hi');
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('Отвечаю…'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-voice-stop')));
      await tester.pump();

      expect(fakes.tts.stopCalls, 1);
      expect(find.text('Ваш ход'), findsOneWidget);

      ttsGate.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('swipe left beyond threshold cancels without sending (77c)', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      fakes.stt.emitPartial('Draft question');
      await tester.pump();

      // Свайп влево за порог 80 px: отмена взведена.
      await gesture.moveBy(const Offset(-100, 0));
      await tester.pump();
      expect(find.text('Отпустите для отмены'), findsOneWidget);

      await gesture.up();
      await tester.pumpAndSettle();

      expect(fakes.stt.stopCalls, 1);
      expect(fakes.chat.messages, isEmpty);
      expect(find.text('Ваш ход'), findsOneWidget);
      expect(find.text('Речь не распознана'), findsNothing);
    });

    testWidgets('PTT layout is stable while listening (77c)', (tester) async {
      await pumpVoiceChat(tester);
      final before = tester.getCenter(pttButton());

      final gesture = await tester.startGesture(before);
      await tester.pump();

      // Кнопка не сдвинулась, отдельной «Стоп» для слушания нет.
      expect(tester.getCenter(pttButton()), before);
      expect(find.byKey(const Key('chat-voice-stop')), findsNothing);
      expect(find.text('Слушаю…'), findsOneWidget);

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('swipe up beyond threshold cancels (77c)', (tester) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      fakes.stt.emitPartial('Draft');
      await tester.pump();
      await gesture.moveBy(const Offset(0, -100));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(fakes.stt.stopCalls, 1);
      expect(fakes.chat.messages, isEmpty);
      expect(find.text('Ваш ход'), findsOneWidget);
    });

    testWidgets('swipe within threshold still sends (77c)', (tester) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      fakes.stt.emitPartial('Hello there');
      await tester.pump();
      // 40 px < порога 80: отмена не взводится.
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump();
      expect(find.text('Отпустите для отмены'), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(fakes.chat.messages, hasLength(2));
      expect(fakes.chat.messages.first.content, 'Hello there');
    });

    testWidgets('swipe beyond threshold and back still sends (77c)', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      fakes.stt.emitPartial('Hello there');
      await tester.pump();
      await gesture.moveBy(const Offset(-100, 0));
      await tester.pump();
      expect(find.text('Отпустите для отмены'), findsOneWidget);
      // Возврат в порог до отпускания снимает отмену (поведение Telegram).
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(find.text('Отпустите для отмены'), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(fakes.chat.messages, hasLength(2));
      expect(fakes.chat.messages.first.content, 'Hello there');
    });

    testWidgets('empty recognition shows SnackBar and does not send', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      // Длинное удержание (≥500 мс): короткий тап SnackBar не даёт (77b).
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)),
      );
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('Речь не распознана'), findsOneWidget);
      expect(fakes.chat.messages, isEmpty);
      expect(find.text('Ваш ход'), findsOneWidget);
    });

    testWidgets('quick tap shows no empty snackbar (77b)', (tester) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('Речь не распознана'), findsNothing);
      expect(fakes.chat.messages, isEmpty);
      expect(find.text('Ваш ход'), findsOneWidget);
    });

    testWidgets('repeated onDone is ignored (77b)', (tester) async {
      final fakes = await pumpVoiceChat(tester);

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      fakes.stt.emitFinal('Hello there');
      await tester.pumpAndSettle();
      // Платформа шлёт done после notListening: второй onDone игнорируется.
      fakes.stt.emitFinal('Hello there');
      await tester.pumpAndSettle();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(fakes.chat.messages, hasLength(2));
      expect(find.text('Речь не распознана'), findsNothing);
    });

    testWidgets('throttle keeps one snackbar for repeated empty holds (77b)', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(tester);

      for (var i = 0; i < 2; i++) {
        final gesture = await tester.startGesture(
          tester.getCenter(pttButton()),
        );
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)),
        );
        await gesture.up();
        await tester.pumpAndSettle();
      }

      // Два пустых удержания подряд (<3 с): не более одного SnackBar.
      expect(find.text('Речь не распознана'), findsOneWidget);
      expect(fakes.chat.messages, isEmpty);
    });

    testWidgets('STT error shows one snackbar within throttle (77b)', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(tester);
      fakes.stt.startError = 'boom';

      for (var i = 0; i < 2; i++) {
        final gesture = await tester.startGesture(
          tester.getCenter(pttButton()),
        );
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
      }

      expect(find.text('Ошибка распознавания: boom'), findsOneWidget);
      expect(find.text('Ваш ход'), findsOneWidget);
    });

    testWidgets('STT unavailable message shown once (77b)', (tester) async {
      final fakes = await pumpVoiceChat(tester);
      fakes.stt.prepareResult = false;

      for (var i = 0; i < 2; i++) {
        final gesture = await tester.startGesture(
          tester.getCenter(pttButton()),
        );
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
      }

      expect(
        find.text('Проверьте доступ к микрофону и распознавание речи'),
        findsOneWidget,
      );
      expect(fakes.chat.messages, isEmpty);
    });

    testWidgets('STT error returns to Your turn with SnackBar', (tester) async {
      final fakes = await pumpVoiceChat(tester);
      fakes.stt.startError = 'boom';

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();

      expect(find.text('Ошибка распознавания: boom'), findsOneWidget);
      expect(find.text('Ваш ход'), findsOneWidget);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(fakes.chat.messages, isEmpty);
    });

    testWidgets('text mode has no auto-send and no auto-TTS', (tester) async {
      final fakes = await pumpVoiceChat(tester, voiceMode: false);

      // Диктовка 75a: финальный текст остаётся в поле, не отправляется.
      await tester.tap(find.byKey(const Key('chat-mic-button')));
      await tester.pump();
      fakes.stt.emitFinal('Dictated text');
      await tester.pumpAndSettle();

      expect(fakes.chat.messages, isEmpty);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Dictated text',
      );

      await tester.tap(find.byKey(const Key('chat-send-button')));
      await tester.pumpAndSettle();

      expect(fakes.chat.messages, hasLength(2));
      expect(fakes.tts.speakTextCount, 0);
    });

    testWidgets('switching to text mode during playback stops TTS', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(tester);
      final ttsGate = Completer<void>();
      fakes.tts.speakTextCompleter = ttsGate;

      final gesture = await tester.startGesture(tester.getCenter(pttButton()));
      await tester.pump();
      fakes.stt.emitPartial('Hi');
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('Отвечаю…'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-voice-mode-toggle')));
      await tester.pump();

      expect(fakes.tts.stopCalls, 1);
      expect(find.byType(TextField), findsOneWidget);
      expect(pttButton(), findsNothing);

      ttsGate.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('initialContext forces text mode without changing setting', (
      tester,
    ) async {
      final fakes = await pumpVoiceChat(
        tester,
        initialContext: 'Question about a word',
      );

      expect(pttButton(), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect((await fakes.settings.get()).voiceMode, isTrue);
    });
  });

  group('vision error handling (77a)', () {
    /// Прикрепляет фото через скрепку/галерею и отправляет.
    Future<void> attachAndSend(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('chat-attach-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-pick-gallery')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-send-button')));
      await tester.pumpAndSettle();
      await _settleRealIo(tester);
    }

    testWidgets('send error resets state and attach stays usable', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('chat_img_err');
      addTearDown(() => dir.deleteSync(recursive: true));
      final picked = File('${dir.path}/picked.jpg')
        ..writeAsBytesSync(_pngBytes);
      final picker = FakeChatImagePicker()..resultPath = picked.path;
      await tester.pumpWidget(
        host(
          chat: FakeChatRepository(),
          httpClient: MockClient((_) async => http.Response('boom', 500)),
          imagePicker: picker,
          imageStorage: FakeChatImageStorage(),
        ),
      );
      await tester.pumpAndSettle();

      await attachAndSend(tester);

      expect(
        find.text('Не удалось получить ответ, проверьте интернет'),
        findsOneWidget,
      );
      // Превью сброшено в finally, скрепка активна: новое фото выбирается.
      expect(find.byKey(const Key('chat-image-preview')), findsNothing);
      await tester.tap(find.byKey(const Key('chat-attach-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-pick-gallery')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-image-preview')), findsOneWidget);
    });

    testWidgets('attach works after 504, 413 and timeout', (tester) async {
      final failures = <Object>[
        http.Response('gateway timeout', 504),
        http.Response('payload too large', 413),
        TimeoutException('vision timeout', const Duration(seconds: 40)),
      ];
      for (final failure in failures) {
        final dir = Directory.systemTemp.createTempSync('chat_img_fail');
        addTearDown(() => dir.deleteSync(recursive: true));
        final picked = File('${dir.path}/picked.jpg')
          ..writeAsBytesSync(_pngBytes);
        final picker = FakeChatImagePicker()..resultPath = picked.path;
        await tester.pumpWidget(
          KeyedSubtree(
            // Новый ключ на итерацию: иначе Navigator сохраняет sheet
            // предыдущей итерации и тап по скрепке попадает в барьер.
            key: ValueKey<Object>(failure),
            child: host(
              chat: FakeChatRepository(),
              httpClient: MockClient((_) async {
                if (failure is http.Response) {
                  return failure;
                }
                if (failure is Exception) {
                  throw failure;
                }
                return okResponse();
              }),
              imagePicker: picker,
              imageStorage: FakeChatImageStorage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await attachAndSend(tester);

        // Скрепка снова работает: sheet открывается.
        await tester.tap(find.byKey(const Key('chat-attach-button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('chat-pick-gallery')),
          findsOneWidget,
          reason: '$failure',
        );
      }
    });

    testWidgets('broken imagePath renders placeholder without crash', (
      tester,
    ) async {
      final chat = FakeChatRepository([
        ChatMessage(
          id: 1,
          sessionId: 1,
          role: ChatRole.user,
          content: 'photo message',
          createdAtUtc: _now,
          imagePath: '/nonexistent/chat_images/broken.jpg',
        ),
      ]);
      final sessions = FakeChatSessionRepository([
        session(id: 1, title: 'Session'),
      ]);
      await tester.pumpWidget(
        host(
          chat: chat,
          sessions: sessions,
          httpClient: MockClient((_) async => okResponse()),
        ),
      );
      await tester.pumpAndSettle();
      // Чтение файла Image.file — реальный IO: завершается вне FakeAsync.
      await _settleRealIo(tester);

      expect(find.byIcon(Icons.broken_image), findsOneWidget);
    });

    testWidgets('oversized image shows snackbar without sending', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('chat_img_big');
      addTearDown(() => dir.deleteSync(recursive: true));
      final big = File('${dir.path}/big.jpg')
        ..writeAsBytesSync(Uint8List(maxChatImageBytes + 1));
      final picker = FakeChatImagePicker()..resultPath = big.path;
      var called = false;
      await tester.pumpWidget(
        host(
          chat: FakeChatRepository(),
          httpClient: MockClient((_) async {
            called = true;
            return okResponse();
          }),
          imagePicker: picker,
          imageStorage: FakeChatImageStorage(),
        ),
      );
      await tester.pumpAndSettle();

      await attachAndSend(tester);

      expect(
        find.text('Фото слишком большое, выберите меньше'),
        findsOneWidget,
      );
      expect(called, isFalse);
      expect(find.byKey(const Key('chat-image-preview')), findsNothing);
      // Скрепка активна после ошибки лимита.
      await tester.tap(find.byKey(const Key('chat-attach-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-pick-gallery')), findsOneWidget);
    });

    testWidgets('encode failure shows clear snackbar and resets', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('chat_img_gone');
      addTearDown(() => dir.deleteSync(recursive: true));
      final picked = File('${dir.path}/picked.jpg')
        ..writeAsBytesSync(_pngBytes);
      final picker = FakeChatImagePicker()..resultPath = picked.path;
      await tester.pumpWidget(
        host(
          chat: FakeChatRepository(),
          httpClient: MockClient((_) async => okResponse()),
          imagePicker: picker,
          imageStorage: FakeChatImageStorage(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('chat-attach-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-pick-gallery')));
      await tester.pumpAndSettle();
      // Файл исчез до отправки: кодирование падает типизированной ошибкой.
      picked.deleteSync();
      await tester.tap(find.byKey(const Key('chat-send-button')));
      await tester.pumpAndSettle();
      await _settleRealIo(tester);

      expect(
        find.text('Не удалось обработать изображение, попробуйте другое'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('chat-image-preview')), findsNothing);
      await tester.tap(find.byKey(const Key('chat-attach-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-pick-gallery')), findsOneWidget);
    });
  });
}
