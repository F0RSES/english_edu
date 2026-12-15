# Project Context

Шаблон состояния проекта. Обновляется в конце каждой задачи. Плейсхолдеры `<...>` заполняются по факту.

## Phase
76a закрыта (изображения в чате: Vision chat_vision через Worker, БД v26 image_path, пикер q80/1024 + копия в application support, data-URL через Isolate.run (лимит 5 МБ), таймаут 40 с, скрепка/превью/миниатюра в пузыре, дефолтная подпись ru/en; APK 479.4 МБ arm64; QA на устройстве за владельцем). Схема v26, 22 таблицы; 1484 теста, 72 ADR (ADR-046…072 Proposed). Следующая: по плану владельца.

## Done
- Phase 0 — Bootstrap: 11 файлов управления проектом (`.clinerules/` + `docs/`).
- Phase 1, task 1.0 — ADR-001 и ADR-002 в статусе Accepted.
- Phase 1, task 1.1a.0 — toolchain verified on Dart 3.13.4; pubspec.lock committed.
- Phase 1, task 1.1a.1 — value objects (6 VO, 44 теста, analyze=0).
- Phase 1, task 1.1a.2 — entities (5) + WordStatus (86 tests, analyze=0).
- Phase 1, task 1.1b.0 — TodayQueue + 5 interfaces (95 tests).
- Phase 1, task 1.1b.1 — ComputeStreak + GetTodayQueue (114 tests).
- Phase 1, task 1.1b.2b — TZ fix + replaceAll/getAll + ADR-005 (136 tests).
- Phase 1, task 1.1c — Sm2SrsCalculator (152 tests).
- Phase 1, task 1.1c.1 — release-safe проверки + связка RecordReview с SM-2 (156 tests).
- Phase 1, task 1.1c.2b — mastery fix: reps ≥ 5 && interval ≥ 21 (161 tests).
- Phase 1, task 1.2a — seed schema + validator + 20 слов (169 tests).
- Phase 1, task 1.2b — генератор контента + лицензии + `autoTranslated` (173 tests).
- **Phase 1 закрыта.**
- Phase 2, task 2a.0b — Flutter bootstrap: `flutter create`, ADR-006, ADR-007, 174 tests.
- Phase 2, task 2a.0c — README (статус, How to run, Environment) + аудит 4 отключённых линтов.
- Phase 2, task 2a.1 — Drift schema v1: 5 таблиц, `AppDatabase`, codegen, 6 smoke-тестов (180 tests).
- Phase 2, task 2a.2a — мапперы domain↔data + `JsonSeedLoader` (202 tests).
- Phase 2, task 2a.2b — 5 Drift-репозиториев, `insertMany`, seed loader через репозиторий (240 tests).
- Phase 2, task 2a.2c — Riverpod-провайдеры, `NextReviewLogIdGenerator`, bootstrap в `main` (245 tests). **Phase 2a завершена, BL-03 Done.**
- Phase 2, task 2a.2d — seed под try/catch, `assetBundleProvider`, тесты bootstrap (249 tests).
- Phase 3, task 3a — `LessonScreen` + сессия, router, theme, undo, ADR-010 (265 tests).
- Phase 3, task 3a.1 — `Logger`, `XpRules`, `ReviewOutcome`, undo откатывает stats, ADR-011 (270 tests).
- Phase 3, task 3b — TTS в `WordCard` и `ProfileScreen`, ADR-012 (278 tests). Notifications отложены.
- Phase 4, task 4a — `DictionaryScreen`: список, вкладки, поиск, добавление слова (297 tests).
- Phase 4, task 4a.1 — `WordRepository.nextId()` вместо `getAll().fold` (300 tests). BL-39 переформулирован: осталась атомарность.
- Phase 4, task 4b — `HomeScreen`: `StreakCard`, `DailyGoalCard`, `NavigationBar`, блокировка старта при пустой очереди (311 tests).
- Phase 4, task 4b.1 — `FutureProvider` для серии/очереди/цели, `ref.invalidate` после сессии, плюрализация streak (319 tests). **BL-41 Done.**
- Phase 4, task 4c — дневные лимиты, сброс прогресса (ADR-013), export/import через clipboard (ADR-014), `PopScope` в уроке (334 tests). **Phase 4 закрыта.**
- Phase 5, task 5a+5b — `PopScope` confirm (BL-43), общий `pluralize` (BL-45), визуал `StreakCard`; ADR-015 (freeze) — Proposed, без кода (347 tests).
- Phase 6, task 6a — Sentry: `CrashReporter`/`SentryCrashReporter`/`NoOpCrashReporter`, `crashReporterProvider`, DSN через `--dart-define`, `minSdk` 24 → 26; ADR-016 Accepted (355 tests).
- Phase 6, task 6b — `dart format` по всему репозиторию (BL-40), `scripts/ci.sh` (format + analyze + test), финальный README с инструкцией для бета-тестеров; тег `phase-6-mvp`. **Phase 6 закрыта** (без APK, iOS и reminders).
- Phase 5, task 5c — Локальные напоминания (ADR-017): `flutter_local_notifications` 22.3.3, desugaring + multiDex, `NotificationService` + NoOp, tz init в `bootstrapApp`, переключатель и выбор времени в `ProfileScreen`; `flutter build apk --debug` — успех. **BL-38 Done.**
- Phase 5, task 5d — Freeze system (ADR-015 Accepted): `frozen_days` + `schemaVersion 2` (миграция v1→v2 под тестом), `StreakRule` (7/30), `ComputeStreak` учитывает заморозки, `MarkMissedDay` в `bootstrapApp`, `StreakCard` показывает остаток и бейдж; BL-46 Done (385 tests).
- Phase 7–12 — AI-подсказки (ADR-019, схема v4 `word_hints`), Error Hunter (ADR-020), аналитика (ADR-021), UI/UX overhaul, онбординг-гейт, релизная подпись; Phase 12 — облачная синхронизация прогресса через Supabase (ADR-022): `CloudSyncService`/`CloudAuthService` в domain, `lib/data/sync/` с merge по `updatedAtUtc`, секция «Синхронизация» в профиле; ключи только через `--dart-define` (513 tests).
- Phase 13a — CEFR-градация (ADR-023): `CefrLevel` (A0–C2), `Word.level` и `UserSettings.preferredLevel`, схема v6 (`words.level`, `user_settings.preferred_level`), фильтр `newWords` по уровню (due — без фильтра), выбор уровня в онбординге и профиле, фильтр и бейдж уровня в словаре (534 test).
- Phase 13b — BL-67: `ExportPayload` v4 с `Word.level` (снимки v1–v3 читаются с A1), выбор уровня в `AddWordDialog` (544 test). **BL-67 Done.**
- Phase 13c–13e — контент и упаковка: генератор берёт уровень из списка (`term,level`), чистит `partOfSpeech`; `tools/merge_seeds.dart` слил 2796 записей в 2071 уникальное слово (`assets/seed/words_v2.json`, уровни A1–C1), `JsonSeedLoader` читает слитый файл, в APK попадает только он; ExportPayload **v5** с `UserSettings.preferredLevel` (564 test). **BL-68 Done.**
- Phase 13f — защита от дубликатов (ADR-024): `findByTerm`, диалог «Перейти» в `AddWordDialog`, дедупликация в `ExportPayloadCodec.decode` (574 test).
- Phase 14a — игра «Заполни пропуск» (ADR-025): `ClozeTask`, `AiClient.generateCloze`, кэш `cloze_tasks` (схема v7), `GetClozeTask`, экран `/cloze-test` (643 test).
- Phase 14c — повторение сложных слов (ADR-026): `GetWeakWordsQueue` (lapses > 0 или ease < 2.0), `LessonMode.weak` в `LessonScreen`, маршрут `/weak-words`, кнопка «Повторить сложные (N)» с бейджем (643 test).
- Phase 14d — игра «Собери слово» (ADR-027): `ScramblePuzzle`, `GenerateScramblePuzzles` (офлайн, без AI), `/word-scramble`, кнопка на главном (643 test).
- Phase 14e — аудио-диктант (ADR-028): `GenerateDictationQueue`, TTS-озвучка, `RecordReview` в диктанте и Scramble — **BL-71 Done**, BL-72 в бэклоге (643 test).
- Phase 15–30 — daily challenge, challenge streak, smart review, категории, 30 достижений, игры (memory, typing, phrasebook, reading), облако Supabase, чат (ADR-041), error helper (ADR-042), RU/EN локализация UI (ADR-043), аватар/никнейм (ADR-044), Cloze UX (5 вариантов, bulk-лист) — подробно в docs/CHANGELOG.md.
- Phase 31 (BL-94 Done) — локализация внутренностей 12 экранов: 65 ключей `S` (ru/en), EN-тесты каждого экрана, плюрализация `readingWordUnit` (972 теста).
- Phase 32 — сброс устаревшего кэша `cloze_tasks`: миграция v19 (обновлён AI-промпт Worker), 973 теста.
- Phase 33 — BL-95 (доки приведены к коду), ADR-041/042/043/044 → Accepted, BL-96 (кэш переводов `word_translations`, схема v20, `TranslateWord`): 984 теста.
- Phase 34 — главный экран: секции «Обучение» и «Тренировки» с заголовками, hero и Weak/Smart сохранены (987 тестов).
- Phase 35 — Sentence Builder: порядок слов, офлайн из `exampleSentence`, AI-fallback `sentence_builder`, сессия 5 предложений (1014 тестов).
- Phase 36a — Typing Speed: `Word.synonyms` (схема v21), подсказка «4 буквы, m...», общий `SubmitTypingAnswer.matches`; `meal` ↔ `food` в seed (1026 тестов).
- Phase 36b — Listening v2: аудио-диктант предложений (TTS, перевод-подсказка, нормализация ответа, сессия 5); сетка «Обучения» 2×2 — роадмап игр закрыт (1042 теста).
- Phase 37a — полная синхронизация доков к v1.32.0-beta (README, PROJECT_CONTEXT, ARCHITECTURE, BACKLOG).
- Phase 38f — SeedLoader переведён на `assets/seed/words_v3.json`: 7416 слов (A0–C2), 5 источников; v2 остаётся в репозитории базой для tools, из APK убран. ci.sh зелёный (1042 теста), apk --debug собран.
- Phase 42 — История чатов DeepSeek-style (ADR-046 Proposed): схема v23 (`chat_sessions` + `chat_messages.session_id` FK cascade, миграция с backfill старых сообщений в дефолтную сессию), `ChatSession`/`ChatSessionRepository`/`ChatSessionGroup`, drawer с группами Сегодня/Вчера/Последние 7 дней/Старые + Закреплённые, переименование/закрепление/удаление через bottom sheet, автосоздание сессии при первой отправке (title — 30 символов), восстановление последнего диалога при открытии; аватар пользователя в пузырях (`UserAvatar`: файл профиля → инициалы → иконка). BL-98 Done.
- Phase 43 — Полировка истории чатов (ADR-046): скругление плиток radius 12 (`ListTile.shape` → `InkWell.customBorder`), multi-select по long-press (хедер «Выбрано: N», bulk-удаление с подтверждением и плюрализацией, check_circle/radio_button_unchecked, «Новый чат» скрыт в режиме выбора); BottomSheet только по «трём точкам». BL-99 Done.
- Phase 44 — Фиксы UI истории чатов и ребрендинг (ADR-046): SafeArea снаружи Drawer (панель целиком ниже статус-бара), явный вход в multi-select (checklist в хедере, пустой набор), AppBar без аватара бота; бот — «Маффин»/«Muffin» (ключи assistant/explain/helper.ask/aiHelper.title/chat.greeting, приветствие представляется). BL-100 Done.
- Phase 45 — Markdown-рендеринг ответов ИИ (ADR-047 Proposed): `flutter_markdown_plus ^1.0.12` (+markdown 7.3.1), виджет `AssistantMarkdown` (тема: onSurface, код surfaceContainerHighest + radius 12, списки, GFM-таблицы), user-сообщения остаются Text; длинные строки кода — горизонтальный скролл без Overflow. BL-101 Done.
- Phase 46 — Принудительный Markdown от ИИ (ADR-047): системный промт первым сообщением каждого запроса чата (константа в AiClient, транспорт); contentPadding плитки drawer 16/4 в обоих режимах. BL-102 Done.
- Phase 47 — Полировка цветов Markdown и выравнивание Drawer (ADR-046/047): strong — primary/w600, код — surfaceContainerLow + рамка; меню плитки прижато к правому краю (contentPadding right 4, VisualDensity.compact, SizedBox.square(40) для иконки выбора). BL-103 Done.
- Phase 48 — Фиолетовый Markdown, приветствие 🍏, унификация AI-иконок (ADR-047): strong по теме (dark 0xFFD0BCFF / light 0xFF6750A4, w600); новое краткое приветствие RU/EN; 6 Icons.smart_toy → мини-аватары Маскота (radius 12) с ключами; auto_awesome челленджа/Smart Review не тронуты. BL-104 Done.
- Phase 49 — Подтверждение добавления слов + авто-статус «Изучаю» (ADR-048 Proposed): кнопка «Разобрать слово» (AI-поток), шторка подтверждения с разбором и FAB «+», upsert + UpdateWordStatus(learning), SnackBar «Слово добавлено в «Изучаю»»; bulk-ключ отделён; ручной диалог и bulk не менялись. BL-105 Done.
- Phase 50 — Фиксы критических багов добавления слов (ADR-048): cloze bulk-кнопка → «Разобрать слово»; существующему слову обе кнопки («+» → learning без upsert/дубликата, корзина); сброс фильтров словаря после добавления (слово видно в «Изучаю»); интеграционный тест на реальной БД ×2. BL-106 Done.
- Phase 51 — Системный фикс UX разбора слов (ADR-049 Proposed): одна шторка (_ConfirmAddWordSheet удалён), одна статус-кнопка (не learning → «+», learning → корзина = сброс прогресса), иерархия блоков, пример EN/RU (exampleRu из прокси, seed только EN), PartOfSpeechChip + глоссарий core/grammar (10 POS, пояснения RU/EN) в шторке и WordListItem. BL-107 Done.
- Phase 56b — Полноэкранный редизайн результатов «Скорость печати» (BL-123): TypingResultsScreen (Navigator.push) вместо TypingResultsSheet; AppBar «Результаты» + крестик; шапка точность/прогресс/время в 3 контейнерах (WPM убран); ChoiceChip-фильтр; список в 3 колонки + Divider; закреплённые «Ещё раз»/«Закрыть». 1260 тестов.
- Phase 57a — Фундамент экономики (BL-124, ADR-050 Proposed): схема v24 (user_wallet + user_inventory, стартовый бонус 50), ShopItem/ShopCatalog (11 товаров), AwardCoins (+1 верный ответ Cloze/Scramble/Typing, +5 финиш SRS-сессии), userWalletProvider StreamProvider, бейдж монет в профиле + «Магазин» → заглушка /shop. 1298 тестов.
- Phase 57b — Витрина магазина (BL-125, ADR-051 Proposed): InventoryRepository (equip один-на-тип транзакцией), trySpendCoins (атомарное списание), PurchaseShopItem (3 исхода + компенсация), ShopScreen (бейдж, TabBar ×4, сетка, покупка/экипировка, SnackBar). 1320 тестов.
- Phase 57c — Применение кастомизации к UI (BL-127, ADR-052 Proposed): appThemeProvider/appDarkThemeProvider (seed/font/textColor из экипировки), AppColors.fromHex, AvatarFrame в профиле и чате; фикс drift-таймеров в тестах с EnglishEduApp. 1332 теста.
- Phase 57d — Экономика достижений (BL-128, ADR-053 Proposed): 40 достижений с rewardCoins (once-only через AwardCoins), схема v25 (total_earned, game_sessions, theme_mode), запись сессий в 12 играх, AppThemeMode + переключатель, экран достижений с фильтром/наградами. 1353 теста.
- Phase 59a — Каталог достижений до 120 (BL-129, ADR-054 Proposed): +80 достижений (6 групп), map-резолв метрик, WordRepository/WordTranslationRepository.count/AppMeta, сессии sentenceAnalysis + accuracy урока. 1368 тестов.
- Phase 59b — Магазин до 40 товаров (BL-131, ADR-055 Proposed): по 10 позиций в 4 категориях (+29), цены новых 50–500, шрифты системные+Inter+Google Fonts fontFamily. 1369 тестов.
- Phase 59c — «Осмотр» в магазине (BL-132, ADR-056 Proposed): превью предмета в AppBottomSheet, shopPreviewProvider (временное «Попробовать» без БД, откат при закрытии). 1373 теста.
- Phase 59d — Мягко-серая светлая тема (BL-133): copyWith поверх fromSeed только для light (surface/onSurface/surfaceContainerHighest/surfaceContainerLow), контраст WCAG AA сохранён и проверен тестом; dark, seed магазина и mint-фон scaffold не тронуты. 1378 тестов.
- Phase 60a — Локальное превью магазина (BL-134, ADR-057 Proposed): shopPreviewProvider удалён, превью («Попробовать»↔«Сбросить») живёт в ShopItemPreviewSheet (_isTrying); рамка — UserAvatar(showFrame:false) без наложения экипированной; тема — мини-макет Главного в локальном Theme; витрина: контуры рамок и кружки тем вместо иконок. 1382 теста.
- Phase 60b — Превью шрифтов/цветов с анимацией чата (BL-135, ADR-058 Proposed): карточки «Aa» реальным шрифтом/цветом, панграмма удалена (образец «Aa» в шторке); «Попробовать» открывает ShopChatPreviewDialog (blur 5 + black54, пользователь → Маффин через 1 с), стиль только в макете чата. 1385 тестов.
- Phase 61 — Полноэкранное превью тем + шрифт во всём чат-диалоге (BL-136, ADR-059 Proposed): ShopThemePreviewDialog (blur 5 + black54, макет Главного в Theme(buildLightTheme(equipped:{appTheme:item})), IgnorePointer), мини-макет из шторки удалён; стиль предмета и на кнопке «Закрыть» чат-диалога; глобальное применение шрифта (57c) проверено тестом. 1386 тестов.
- Phase 62a — Мелкие фиксы UI магазина (BL-137): табы без скролла (labelPadding zero), цена скрыта у купленных, UserAvatar — кэш Future загрузки + Image.file(gaplessPlayback:true) против мерцания при смене рамки. 1389 тестов.
- Phase 62b — Превью темы: макет Главного экрана (BL-138): HomeScreenMockup — статическая копия HomeScreen (бейдж A1, StreakCard/DailyGoalCard, hero-градиент, таблетки, сетка 2×2, NavigationBar) в теме предмета; SingleChildScrollView, IgnorePointer; найден долг BL-139 (overflow карточек на 360×480). 1390 тестов.
- Phase 62c — Уникальные рабочие шрифты (BL-140, ADR-060 Proposed): 6 Google-имён → системные алиасы Android (sans-serif/-light/-black/-condensed, fantasy, serif|italic), id сохранены; shopFontOf во всех потребителях; italic всех стилей textTheme; стиль чата у всех текстов подтверждён. 1394 теста.
- Phase 63a — Кастомные шрифты из zip + фиксы UI (BL-141, ADR-061 Proposed): 9 TTF + Inter (pubspec-семейства = имена файлов, tools/check_fonts.dart), id сохранены; Inter восстановлен из git; аватар без мерцания (стабильный AvatarFrame + _AvatarImage gaplessPlayback); табы scrollable+center; «Закрыть» стандартным стилем; долг BL-142 (ProfileScreen._avatar). 1395 тестов.
- Phase 63b — Переключатель тем в превью (BL-143): ShopThemePreviewDialog StatefulWidget, _isDarkMode наследует brightness приложения, IconButton солнца/луны вне IgnorePointer, buildDarkTheme/buildLightTheme; макет перекрашивается через Theme.of без изменений. 1396 тестов.
- Phase 64a — Локализация названий товаров (BL-144): S.shopItemName(id, lang), ключ shop.item.<id> (id как ключ, ShopItem не менялся), 40 ключей RU/EN; карточки витрины и заголовок шторки локализованы. 1398 тестов.
- Phase 64b — Анимация печати в чате (BL-145): пульсирующий индикатор (repeat 1200мс, respect disableAnimations), typewriter свежего ответа (20мс, адаптивный шаг ≤2с, только UI, БД сразу, история мгновенно). 1400 тестов.
- Phase 64c — Перенос строк в код-блоках (BL-146, ADR-062 Proposed): _WrappingCodeBuilder через builders['pre'], Text softWrap шириной 100% вместо горизонтального скролла, декорация сохранена; markdown ^7.3.1 формализован. 1401 тест.
- Phase 65a — «Собери предложение»: полное предложение (BL-147): минимум 4 слова в примере (короткие пропускаются, нет подходящих → AI), AiClient валидирует sentence ≥4 слов; заголовок-перевод по дизайну; промпт Worker — BL-148 (владелец). 1405 тестов.
- Phase 65b — Разговорник A1–C2 (BL-149): 580 фраз в 7 разделах (все ячейки ≥10), phrasebook_v2.json, версионирование PhraseSeedLoader (clear+перезапись при смене версии), PhraseRepository.clear(); tools/generate_phrasebook.dart (Worker generate_phrases — BL-150 за владельцем). 1410 тестов.
- Phase 65c — Чтение A1–C2 (BL-151): 36 текстов 100–200 слов в 6 темах (все ячейки уровень×тема, C2 впервые), reading_v2.json, версионирование StorySeedLoader (clear+перезапись при смене версии), StoryRepository.clear(), фильтр экрана до C2; tools/generate_reading.dart (Worker generate_reading — BL-152 за владельцем). 1417 тестов.
- Phase 65d — Магазин «Голоса» (BL-153, ADR-063 Proposed): flutter_tts ^4.2.5 вместо stts (KGP-риск — BL-154), TtsService +pitch/availableVoices, FlutterTtsService, TtsVoiceParams.parse; 5 голосов (каталог 45, Standard бесплатный — ShopItem.price >= 0), 5-й таб, «Прослушать» в шторке; ttsParamsProvider в обоих диктантах (экипировка > настроек). 1442 теста.
- Phase 66 — Нейросетевой TTS Kokoro (BL-155, ADR-064 Proposed): kokoro_tts_flutter + just_audio вместо flutter_tts; модель int8 + voices.json (5 голосов) в ассетах, офлайн; KokoroTtsService (WAV→just_audio), TtsVoice.parse, equippedVoiceProvider; все потребители TTS (оба диктанта, word_card, настройки, превью) на экипированном голосе; пикер голоса настроек — долг BL-156. 1438 тестов.
- Phase 67 — Фиксы перевода и TTS: «Собери предложение» — AI-основной путь (перевод всего предложения, валидация ≥2 слов), офлайн-фолбэк (BL-157); TTS — словари malsami в ассетах (host-тест воспроизвёл ошибку), isInt8-каст вывода исправлен (ONNX output FLOAT), поэтапные логи + TtsException + конкретная ошибка в SnackBar. 1449 тестов.
- Phase 68 — TTS-краш «Прослушать» (BL-158, ADR-065 Proposed): engine-изолят (порт + BackgroundIsolateBinaryMessenger + PCM TransferableTypedData), idle-dispose 60 с + dispose при закрытии шторки/фоне (AppLifecycleListener), in-flight guard, busy UI + «Отмена», largeHeap. 1461 тест.
- Phase 69 — TTS: краш init Kokoro в изоляте (BL-159, ADR-066 Proposed): initKokoroWorkerServices (_WorkerBinding: SchedulerBinding+ServicesBinding, мессенджер-делегат, no-op timings/lifecycle, catch UnsupportedError регистрации хендлеров); host-регрессия упавшего выражения ServicesBinding.instance + негативный контроль. 1463 теста.
- Phase 70 — TTS: Kokoro → Piper (BL-160, ADR-067 Proposed): flutter_piper_tts ^0.5.2 (Rust/native assets, изолят внутри пакета), 2 модели medium (lessac + alba), 5 id магазина сохранены (алиасы), PiperTtsService (guard/idle-dispose 60 с/disposeNow), скорость через inference.length_scale; Kokoro/ORT/just_audio + ассеты удалены; хост-сборке нужен libasound2-dev. 1456 тестов.
- Phase 71 — TTS: 5 разных голосов магазина (BL-162, ADR-068 Proposed): +3 модели medium (ryan/amy/kristin), 5 id → 5 уникальных voice: (алиасы закрыты, BL-161 в части голосов); low не экономит размер (проверено); тесты +1 и uniqueness каталога; APK 362.4 МБ arm64 (Play >200 МБ — PAD/сокращение, решение владельца). 1457 тестов.
- Phase 72 — TTS: краш «expected a character» (BL-163, ADR-069 Proposed): Rust-ядро dart_piper_tts требует односимвольные phoneme_id_map (HashMap<char>); ryan/amy/alba (дифтонги aɪ/aʊ/ɔɪ/eɪ/oʊ, сломан и British) заменены на norman/ljspeech-medium/cori-high (акцент сохранён); +2 регресс-теста (single-char keys, dataset match); APK 409.9 МБ arm64. 1459 тестов.
- Phase 73 — лимит GitHub + бамп версии (BL-164, ADR-069 обновлён): cori-high (108.93 МБ > 100 МБ) → southern_english_female-low (63.1 МБ, 16 кГц, женский британский; совместимых en_GB medium нет), regex TtsVoice — подчёркивания в имени, pubspec 1.59.0+59 → 1.75.0+75; amend незапушенного Phase 72 (большой blob не попадает в историю). 1460 тестов.
- Phase 74 — TTS: lifecycle шторки + аватарки + мужские голоса (BL-165, ADR-070 Proposed): dispose шторки → stop (движок живёт до idle 60 с/фона, keepAlive), VoiceAvatar (уникальные иконка+цвет по id, domain чист), +voice_bryce 180 (bryce-medium) и voice_danny 220 (danny-low) — каталог 47, 7 моделей; APK 479.3 МБ arm64. 1465 тестов.
- Phase 75a — голосовой ввод в чате (BL-166, ADR-071 Proposed): speech_to_text ^7.5.0, SpeechInputPort + SpeechToTextEngine + speechInputProvider, mic-кнопка с partial-текстом (база сохраняется), SnackBar ошибок, RECORD_AUDIO + queries, iOS plist-ключи; тесты +7. 1472 теста.
- Phase 76a — изображения в чате, Vision (BL-167, ADR-072 Proposed): БД v26 image_path, порты пикера/хранилища (копия в application support), encodeImageAsDataUrl через Isolate.run (5 МБ лимит), AiClient.sendVisionMessage (chat_vision, 40 с, текст ошибки Worker), скрепка/превью/миниатюра/дефолтная подпись; тесты +12. 1484 теста.
- Phase 76b — TTS-кнопка у ответов Маффина (BL-168, ADR-073 Proposed): TtsService.speakText (generation-stop, guard/idle 60 с сохранены), публичные stripMarkdownForTts/splitTtsSentences/ttsLengthScale (lib/core/tts/, переиспользование в 76c), последовательный синтез предложений; кнопка volume_up/stop у assistant-пузыря (экипированный голос, скорость из настроек), dispose экрана — stop; тесты +46. 1530 тестов.
- Phase 76c — голосовой режим чата (BL-169, ADR-074 Proposed): БД v27 voice_mode (экспорт не меняется), переключатель с персистом, push-to-talk (listenFor 30 с/pauseFor 2 с, гонка prepare — флаг), автоотправка общим ядром _sendText, автоозвучка тем же speakText 76b, статусы Ваш ход/Слушаю/Думаю/Отвечаю + крупный аватар, «Стоп» для озвучки и слушания, текстовый режим без автоповедения; тесты +15. 1545 тестов.

## In progress
- Подготовка к Google Play (Phase 37b: QA и релиз).

## Next
- Сбор фидбэка, иконка, Privacy Policy.
- Остальные улучшения — BACKLOG (P2/P3).

## Open questions
- Release QA: ручной проход на реальном устройстве (`docs/QA_CHECKLIST.md`) — TTS, уведомления, темы, переключение RU/EN, новые игры.
- Store listing: лицензия кода и support email (BL-08), Privacy Policy, иконка, Sentry DSN для release (ADR-016).

## Environment
- Flutter 3.47.9 (stable), Dart 3.13.7, linux_x64.
- Словарь: 7415 слов (A0: 67, A1: 747, A2: 1933, B1: 1821, B2: 1504, C1: 832, C2: 491); seed — `assets/seed/words_v3.json` (+20 базовых слов без level читаются как A1).
- Схема БД v21 (17 таблиц); 1042 теста (131 файл), analyze=0.
- very_good_analysis 11.0.0; тулинг — `flutter analyze` / `flutter test`.
- Версии пакетов: ADR-007; pubspec.lock коммитится.

## Структура репозитория
- `.clinerules/` — правила работы в репозитории.
- `docs/` — контекст, ADR, бэклог, discovery, changelog.
- `lib/core/`, `lib/data/`, `lib/domain/`, `lib/presentation/` — слои приложения.
- `android/`, `ios/` — платформенные каталоги Flutter.
- `test/` — тесты домена, тулинга и виджет-тесты.
- `tools/` — генератор и валидатор seed.

## Ключевые файлы
- `docs/PROJECT_CONTEXT.md` — состояние проекта.
- `docs/DECISIONS.md` — ADR, архитектурные решения.
- `docs/BACKLOG.md` — задачи и критерии приёмки.
- `docs/ARCHITECTURE.md` — карта контрактов домена.
- `docs/SEED_FORMAT.md` — схема контента.
- `docs/CHANGELOG.md` — история изменений.

## Известные проблемы
- Документация синхронизирована с кодом в Phase 37a: схема v21 (17 таблиц), 1042 теста (131 файл), 43 ADR, ExportPayload v7, 19 экранов / 21 маршрут.
- Ручной QA-проход по устройству — `docs/QA_CHECKLIST.md` (автотесты не покрывают TTS, уведомления, темы и железо).
- Отключены 4 линта анализатора 3.13.7 (ADR-007), уборка — BL-28.

- Host: Dart 3.13.7 stable, linux_x64.

## Технический долг
- См. BACKLOG (P2/P3).
