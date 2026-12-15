# Decisions

Architecture Decision Records: один ADR — одно решение.
Статусы: Proposed → Accepted / Rejected / Superseded by ADR-<NNN>. Утверждает владелец продукта.

## Шаблон

### ADR-<NNN>: <Название>
- **Status:** Proposed | Accepted | Rejected | Superseded by ADR-<NNN>
- **Date:** <YYYY-MM-DD>
- **Context:** <проблема, ограничения, что уже существует>
- **Decision:** <решение одной формулировкой>
- **Alternatives considered:** <вариант — почему отклонён>
- **Consequences:** <что проще, что сложнее, какой долг берём>
- **Open questions:** <что проверить до Accepted>

---

### ADR-001: Core stack
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** Нужен минимальный стек для offline-first приложения для изучения английского: работа без сети, тестируемый domain, минимум зависимостей на старте, предсказуемая сборка. Persistence в этот ADR не входит — выбор хранилища решается отдельно в ADR-002.
- **Decision:** Ядро MVP:
  - Flutter — UI и рантайм.
  - Riverpod, riverpod_generator + riverpod_annotation — state management и DI.
  - go_router — навигация и deep links.
  - freezed + json_serializable — модели, state, сериализация.
  - build_runner — кодогенерация.
  - stts — STT/TTS; используется только TTS (flutter_tts заменён в ADR-018).
  - flutter_local_notifications — локальные напоминания.
  - very_good_analysis — линт.
- **Alternatives considered:**
  - Bloc вместо Riverpod — больше шаблонного кода на тот же объём состояния.
  - Ручная навигация вместо go_router — выше стоимость поддержки deep links и вложенных маршрутов.
  - Ручные модели вместо freezed — рутина и риск расхождения equals/copyWith.
  - Manual providers вместо riverpod_generator — меньше зависимостей, но больше boilerplate; оставлено fallback-путём.
- **Scope out:** i18n/l10n вне MVP. UI locale — ru, учебный контент — en. Persistence — ADR-002. Sentry (Phase 6, без PII, DSN только через --dart-define) и AI (out of scope MVP, только через прокси, отдельный ADR, post-launch) в этот ADR не входят.
- **Version policy:** caret ranges в pubspec.yaml; pubspec.lock коммитится и является источником правды по фактическим версиям. Пересмотр версий — при плановом обновлении зависимостей, не по расписанию.
- **Consequences:**
  - (a) stts (ранее flutter_tts) и flutter_local_notifications требуют разрешений и platform-конфигурации iOS/Android в Phase 2a.
  - (b) build_runner обязателен в сборке; политика «коммитить generated-файлы (.drift/.freezed/.g/.riverpod) или генерировать в CI» — решение Phase 2a.
  - (c) riverpod_generator + riverpod_annotation — основной путь; при проблемах в Phase 2a допускается fallback на manual providers с обновлением этого ADR.
  - (d) pubspec.lock committed as source of truth for dependency versions. Host SDK: Dart 3.13.4.
  - (e) effective minimum Dart SDK — 3.13.4 (dev_deps VGA 11 требует ^3.13.0); pubspec lower bound >=3.5.0 — официальная совместимость, фактическая — 3.13.
  - (f) Domain may depend on package:meta for @immutable; meta — annotations only, no runtime.
  - (g) Major versions зафиксированы в ADR-007.
- **Open questions:** зрелость пакетов пересмотреть в Phase 2a (см. ADR-002 Verification gate); выбор TZ-пакета — Phase 1.1; лицензия проекта — BL-08.

---

### ADR-002: Persistence — Drift vs Isar
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** Нужно offline-first хранилище. Требования: выборки по dueAt для очереди повторений, версионированные миграции, кодогенерация, in-memory тесты без эмулятора, удобный export/import JSON, зрелость и поддерживаемость. Версии пакетов здесь не фиксируются.
- **Decision:** Принято: Drift.
- **Options:**

| Критерий | Drift | Isar | raw sqflite |
|---|---|---|---|
| Query expressiveness (SQL для SRS) | Полный SQL: выборка по dueAt, join к review log, агрегаты одним запросом | Объектный query API; сложные выборки и агрегаты — фильтры плюс обработка в коде | Полный SQL, но типизация и маппинг целиком ручные |
| Migrations | Версионированные миграции и schema export, сценарии upgrade тестируемы | Схема и миграции ручные, гарантий меньше | Полностью ручные, риск расхождения схемы и кода |
| Codegen cost | build_runner на каждое изменение схемы, холодная сборка медленная | build_runner, объём генерируемого кода меньше | Кодогенерации нет |
| Test support (in-memory) | Нативная in-memory база: тесты без файлов и эмулятора | Нужен файловый путь, изоляция тестов сложнее | In-memory возможна, обвязка ручная |
| Export/import ergonomics | Строки читаются в типизированные объекты, сериализация предсказуема | Документный формат проще, но контроль версии схемы ручной | Полный ручной контроль при полной ручной работе |
| Maturity | Проверить на pub.dev: активность и поддержка платформ | Проверить на pub.dev отдельно | Стабилен как часть платформы, но минимум возможностей |

- **Recommendation:** Drift. Обоснование: очередь повторений — это выборка по dueAt с join к review log и агрегатами по прогрессу, что на SQL выражается прямым запросом без ручной фильтрации; in-memory тесты дают быстрые тесты репозиториев без эмулятора; версионированные миграции нужны с первой версии схемы. Цена — стоимость build_runner и генерируемый код в репозитории. Оценки зрелости предварительные и проверяются по pub.dev в Phase 2a.
- **Consequences:** build_runner обязателен в CI; generated-файлы попадают в репозиторий (финально фиксируется политикой ADR-001, п. b); схема стартует с v1 и с первого дня требует миграционного пути.
- **Verification gate:** зрелость пакетов проверяется в Phase 2a при пине версий. unmaintained = нет релиза > 12 месяцев ИЛИ репозиторий archived ИЛИ открытые критические issue без ответа > 3 месяцев. Если Drift окажется unmaintained — ADR-002 → Superseded ADR-XXX, миграция через export/import. Это не блокирует Accepted.
- **Migration path if switch later:** смена хранилища — export JSON → импорт в новый repository → удаление DAO. Стоимость ограничена объёмом данных пользователя (тысячи записей) — несколько дней. Фиксируется здесь, чтобы будущий Superseded ADR имел явную цену отката.
- **Open questions:** точные версии пакетов; политика commit vs CI-generate для generated-файлов; производительность build_runner при росте числа таблиц.

### ADR-003: Domain layer location
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** Контракты домена — это код, а не документация. Без pubspec и analysis_options контракты не компилируются, `dart analyze` неприменим, DoD «analyze clean» не проверяется. ADR-001 не фиксировал момент появления pubspec в Phase 1.
- **Decision:** Доменный слой живёт в `lib/domain/`, pure Dart, без Flutter SDK. Создаётся `pubspec.yaml` без зависимости от Flutter: только `dev_dependencies` (very_good_analysis, test), `publish_to: none`, environment `sdk: ">=3.5.0 <4.0.0"`. Runtime-зависимостей нет.
- **Alternatives considered:**
  - Держать контракты только в docs до Phase 2a — тогда компиляция и DoD «analyze clean» не проверяются, контракты расходятся с кодом.
  - Выделить domain в отдельный пакет сразу — изоляция лучше, но tooling и структура усложняются до появления второго потребителя.
- **Consequences:**
  - pubspec появляется в Phase 1, а не в Phase 2a; в Phase 1 используются `dart analyze` и `dart test`, `flutter analyze` и `flutter test` — с Phase 2a; домен компилируется независимо от Flutter.
  - runtime-зависимости: meta (annotations only, no runtime code). Иных runtime-зависимостей до Phase 2a нет.
  - LocalDate stores days since epoch; no implicit TZ conversion; fromDateTime uses Y/M/D as provided.
  - assert на DateTime.isUtc требует non-const конструктора; WordProgress и ReviewLog — non-const, runtime assert.
- **Open questions:** решить в Phase 2a: остаётся ли `lib/domain/` внутри приложения или выделяется в отдельный Dart-пакет.

### ADR-004: WordStatus source of truth
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** `Word` и `WordProgress` оба содержали `status`. При upsert двух записей это даёт два источника истины и расхождение между ними.
- **Decision:** Статус принадлежит `WordProgress`. `Word` — словарная статья: `term`, `translation`, `transcription`, `partOfSpeech`, `exampleSentence`.
- **Alternatives considered:**
  - (A) Денормализация в `Word` — отклонено: синхронизация при каждом upsert, два места для одного бага.
  - (C) Статус только в `Word` — отклонено: прогресс без статуса не имеет смысла для SRS и streak.
- **Consequences:** `WordRepository.getByStatus` удалён; добавлен `getByIds` — очередь собирается двумя запросами вместо N+1; join остаётся делом реализации Drift в Phase 2, контракт domain остаётся чистым.
- **Open questions:** индексы Drift для `getByIds` и `getDueBefore` — Phase 2.

### ADR-005: ReviewLog append-only + replaceAll for import
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** REPLACE-импорт требует атомарной замены всех записей. Для журнала ответов это противоречит append-only, который защищает историю от перезаписи.
- **Decision:** Append-only сохраняется для работы с одной записью (`append`). `replaceAll` — единственное исключение, доступное только импорту и восстановлению; dartdoc контракта прямо запрещает вызывать его из обычного кода.
- **Alternatives considered:**
  - Оставить `clear()` + цикл вставок — два вызова вместо одного, промежуточное пустое состояние, больше точек отказа.
  - Отказаться от REPLACE в пользу merge — отложено до Phase 5, требует отдельного ADR.
- **Consequences:** Четыре репозитория получают `replaceAll`; `getAll` добавлен в progress/log/stats для экспорта; экспорт больше не зависит от перечисления `WordStatus` и диапазонов дат.
  - v2: `+ frozenDays`. v1 импортируется с пустым `frozenDays` (backward compat).
  - v3: `+ Word.category` (BL-57). Снимки v1/v2 читаются с `category = null`.
  - v4: `+ Word.level` (BL-67, ADR-023). Снимки v1/v2/v3 читаются с `level = A1`: формат уровня в них не было, а A1 — безопасный дефолт словаря. `ExportPayload.currentSchemaVersion = 4`.
- **Open questions:** межрепозиторная атомарность (транзакция на все пять шагов) — Phase 2.

### ADR-006: Flutter bootstrap
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** Phase 2a — каркас приложения. До этого проект был pure Dart с готовым доменным слоем и 173 тестами.
- **Decision:** Flutter-проект создаётся в корне репозитория (`flutter create .`); `lib/domain/` не меняется; Flutter-зависимости добавляются в `pubspec.yaml`; тулинг переходит на `flutter analyze` / `flutter test`. Вместо `sqlite3_flutter_libs` используется `drift_flutter` (ADR-007).
- **Alternatives considered:**
  - Отдельный подкаталог `app/` — усложняет пути к домену и дублирует pubspec.
  - Оставить `dart test` для домена и `flutter test` для виджетов — два прогона и два набора правил вместо одного.
- **Consequences:** `dart test` заменён на `flutter test` (домен-тесты идут через Flutter-раннер); созданы `android/` и `ios/`; `environment.sdk = ">=3.13.0 <4.0.0"`, минимальный Dart 3.13.7; анализатор Flutter строже — четыре линта отключены (см. ADR-007).
- **Open questions:** CI matrix (Phase 6), сборка APK/IPA (Phase 6).

---

### ADR-007: Package versions at Phase 2a
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** Проверка pub.dev на 2026-11-04 показала мажоры выше спеки: `flutter_riverpod` 3.4.3 (спека: 2.6), `go_router` 18.1.3 (14), `flutter_local_notifications` 22.3.3 (18), `flutter_lints` 6.0.0 (5). Пакет `sqlite3_flutter_libs` отдаёт `0.6.0+eol` с описанием «Not used anymore, update to version 3.x of package:sqlite3 instead».
- **Decision:** `flutter_riverpod ^3.4.3`, `drift ^2.35.3`, `drift_flutter ^0.3.1` (вместо `sqlite3_flutter_libs`), `go_router ^18.1.3`, `flutter_local_notifications ^22.3.3`, `flutter_tts ^4.2.5`, `meta ^1.19.0`, `path ^1.9.1`, `very_good_analysis ^11.0.0`, `build_runner ^2.16.1`, `drift_dev ^2.35.2`, `test ^1.31.1`. `flutter_lints` удалён (VGA достаточно). `environment.flutter` не указан.
- **Alternatives considered:**
  - Взять версии из спеки (`riverpod 2.6`, `go_router 14`, `fln 18`) — устаревшие мажоры без причины, кода на этих API ещё нет.
  - `sqlite3_flutter_libs ^0.5.0` — EOL-пакет.
  - `test ^1.33.0` — несовместим: требует `test_api 0.7.15`, Flutter 3.47.9 пинит `0.7.12`; у `1.31.1` ровно `0.7.12`.
  - `build_runner ^2.17.1` — требует `analyzer ^14.3.0`, что конфликтует с `test 1.31.1`; 2.16.1 совместим.
- **Consequences:** `riverpod_generator`/`riverpod_annotation` отложены до 2a.3 (BL-26); миграция Riverpod 2→3 не нужна, кода нет; анализатор Dart 3.13.7 включил четыре новых линта на уже написанном домене — они отключены в `analysis_options.yaml`, механическая уборка вынесена в BL-28.
- **Lint exceptions (временно, см. BL-28):**
  - `unnecessary_type_name_in_constructor` — стилистическое; автофикс заменяет `const Foo(...)` на `const new(...)`, то есть переводит код на новый синтаксис конструкторов Dart 3.13.
  - `prefer_initializing_formals` — **аудит 2a.0c: имена параметров НЕ ломаются.** Автофикс превращает `{required Repo stats} : _stats = stats` в `{required this._stats}`, а вызов `UseCase(stats: …)` остаётся валидным (проверено в изолированном пакете: `dart analyze` чист). 24 срабатывания в 5 файлах `lib/domain/usecases/`. Достаточно `dart fix`, ревью диффа.
  - `use_null_aware_elements` — стилистическое.
  - `unnecessary_const_in_enum_constructor` — стилистическое.
  Правила возвращаются после механической уборки (BL-28).
- **Open questions:** версия `riverpod_annotation` — 2a.3; снять ли отключённые линты после BL-28.

### ADR-008: Generated files committed
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** `build_runner` генерирует `lib/data/db/app_database.g.dart` (147K). Нужно решить, живёт ли он в репозитории или собирается на месте.
- **Decision:** Сгенерированные файлы коммитятся в репозиторий.
- **Alternatives considered:**
  - (A) Commit — принято: solo-разработка, diff сгенерированного кода ревьюится вместе с исходником, не требует одинаковой версии `build_runner` у всех и в CI.
  - (B) Генерация в CI — отклонено: сложнее отладка в VS Code (локально файла нет), CI должен фиксировать `build_runner 2.16.1` бит-в-бит.
  - (C) `.gitignore` для `*.g.dart` — отклонено: проект не соберётся без локального запуска `build_runner`.
- **Consequences:** `.g.dart` попадает в историю git; при обновлении `build_runner`/`drift_dev` возможны крупные diff'ы в сгенерированном коде; `dart fix` на сгенерированных файлах не применяется.
- **Open questions:** проверка «generated актуален» в CI — Phase 6 (BL-27).

### ADR-009: ReviewLogId generation
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** `ReviewLog.id` обязателен в домене. `RecordReview` принимает `ReviewLogId Function() nextLogId`, а при DI нужно, чтобы идентификаторы не повторялись после рестарта и не конфликтовали с уже существующими логами.
- **Decision:** В БД `review_logs.id` — обычный primary key без `autoIncrement`. При старте приложения читается `SELECT MAX(id)`, создаётся `NextReviewLogIdGenerator(max + 1)`, и провайдер отдаёт его метод `next` как `ReviewLogId Function()`.
- **Alternatives considered:**
  - (A) `autoIncrement` в БД + nullable `id` в домене — отклонено: тянет изменение контракта домена.
  - (B) id на основе timestamp — отклонено: риск коллизий при быстрых последовательных вставках.
  - (C) `max + 1` при каждой записи — отклонено: race condition и лишний запрос на каждый ответ.
- **Consequences:** после импорта логов с большими id счётчик нужно пересоздать (`max + 1`), иначе новые записи конфликтуют; рестарт приложения пересчитывает `max` автоматически. Пока пересчёт не автоматизирован — см. open questions.
- **Open questions:** при `ImportProgress` инвалидировать/пересоздавать генератор (listener на журнал) — 2a.3.

### ADR-010: Undo semantics
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** В сессии нужен откат последнего ответа. Журнал append-only, а состояние карточки после ответа уже изменено; откат требует и удаления записи, и восстановления `CardState`.
- **Decision:** Undo — компенсирующее действие: удаление последней записи журнала плюс восстановление `CardState` из её `previousCardState`. Доступно только в активной сессии, до экрана итогов. Реализация — `UndoLastReview` + `ReviewLogRepository.delete(ReviewLogId)` как явное исключение из append-only.
- **Alternatives considered:**
  - (A) Компенсирующий лог с обратным состоянием — отклонено: удваивает историю ради временного действия, усложняет выборку «последний ответ».
  - (B) Только удаление лога без восстановления прогресса — отклонено: карточка осталась бы в состоянии, которого не было.
- **Consequences:** `ReviewLogRepository` получает второй метод-исключение (`delete`); долгосрочная история остаётся нетронутой, потому что undo живёт только внутри сессии. Статистика (`DailyStats`) и XP не откатываются: задним числом XP не отзывается.
- **Open questions:** атомарность двух репозиториев (delete + upsert) — Phase 5 (BL-34).

### ADR-011: RecordReview returns outcome
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** UI показывал «+10 XP», но `RecordReview` возвращал только `CardState`. Правила XP дублировались в экране и в use case — при изменении правил они разъезжались (BL-37).
- **Decision:** `RecordReview` возвращает `ReviewOutcome` (`newCardState`, `xpGained`, `isCorrect`). Правила XP и «верно/неверно» централизованы в `XpRules`: hard → 5, good → 10, easy → 15, again → 0. `XpRules` используют и `RecordReview`, и `UndoLastReview`.
- **Alternatives considered:**
  - Оставить `CardState` и считать XP в UI — отклонено: дублирование уже привело к расхождению.
  - Возвращать `DailyStats` целиком — избыточно: экрану нужны только XP и признак верного ответа.
- **Consequences:** контракт `RecordReview` меняется (breaking для тестов и вызовов); `SessionSummary` берёт XP из накопленных `ReviewOutcome`, а не из `correct * 10`; `UndoLastReview` вычитает из `DailyStats` те же значения, что начислил `RecordReview`.
- **Open questions:** XP за streak/freeze — Phase 5.

### ADR-012: TTS and notifications architecture
- **Status:** Accepted
- **Date:** 2026-11-04
- **Context:** TTS и локальные уведомления — платформенные сервисы. `flutter_local_notifications` 22.3.3 требует `compileSdk 37`, AGP 9.1.1 и core library desugaring, а Android SDK в среде отсутствует — сборку проверить нельзя.
- **Decision:** Сейчас подключается только TTS: `TtsService` (интерфейс) + `SttsTtsService` (обёртка над `stts`, до ADR-018 — `FlutterTtsService` над `flutter_tts`), в манифест добавлен `<queries>` с `android.intent.action.TTS_SERVICE`. Уведомления отложены до Phase 5 (BL-38).
- **Alternatives considered:**
  - Подключить notifications сейчас на 22.3.3 — отклонено: `compileSdk 37` + AGP 9.1.1 + desugaring невозможно проверить без Android SDK, правки ушли бы «вслепую».
  - Взять старую версию плагина под текущий toolchain — отклонено: откат на устаревший мажор ради непроверяемой функции.
  - Не добавлять `<queries>` — отклонено: без него TTS не работает на Android 11+.
- **Consequences:** TTS изолирован в одном файле и тестируется через `FakeTtsService`; `ProfileScreen` содержит настройки TTS, блок напоминаний отключён с подсказкой «Появится в Phase 5». Notifications потребуют отдельного шага с подъёмом `compileSdk`/AGP и настройкой iOS (`AppDelegate`, `Podfile`).
- **Open questions:** проверка TTS на реальном устройстве (Phase 6); подъём `compileSdk 37` и AGP 9.1.1 (Phase 5).

### ADR-013: Reset progress semantics
- **Status:** Accepted
- **Date:** 2026-11-05
- **Context:** Нужна danger-zone «начать заново». Возможные сценарии: (A) сбросить прогресс, оставив словарь; (B) удалить всё и пересеять; (C) удалить только добавленные вручную слова. Словарь — самый ценный ресурс пользователя: его потеря означает повторный seed (или ручной ввод, если seed недоступен). MVP не имеет ни file-picker, ни сетевой синхронизации, поэтому необратимое удаление словаря нельзя предложить.
- **Decision:** MVP реализует (A). Удаляются `WordProgress`, `ReviewLog`, `DailyStats`; `Word` и `UserSettings` сохраняются. Исполнение — `ResetProgress` (порядок: прогресс → логи → статистика, чтобы не оставить логи на удалённые карточки), UI — подтверждающий диалог в `ProfileScreen`. (B) и (C) — Phase 5+.
- **Consequences:** После сброса серия = 0, дневная цель = 0 из суммы лимитов, все слова снова «новое», `dueAt = CardState.initial`. `ProfileScreen` инвалидирует `computeStreakProvider`, `getTodayQueueProvider`, `dailyGoalProvider`, `dictionaryEntriesProvider` — иначе экраны показали бы старые числа. Отмена сброса невозможна: бэкап надо делать через экспорт (**ADR-014**) заранее.
- **Open questions:** (B) «удалить всё и пересеять» — Phase 5; (C) «только пользовательские слова» — Phase 5, требует признака источника у `Word`.

### ADR-014: Export/Import MVP via clipboard
- **Status:** Accepted
- **Date:** 2026-11-05
- **Context:** Экспорт/импорт JSON уже реализован в домене (`ExportProgress`/`ImportProgress`, ADR-005), но у него нет UI. Файловый сценарий требует `file_selector` и `share_plus` — двух пакетов, разрешений платформ и iOS entitlements, а также проверки на устройстве, которой в среде нет. Снимок словаря на сотни слов — это единицы-десятки килобайт JSON, что помещается в буфер обмена.
- **Decision:** MVP работает через clipboard, без внешних пакетов: экспорт копирует JSON схемы v1 в буфер (`Clipboard.setData`), импорт принимает вставленный текст в многострочном поле, проверяет JSON и версию схемы, запрашивает подтверждение и вызывает `ImportProgress` (REPLACE). Сериализация — `ExportPayloadCodec` в data-слое, экраны получают его через `payloadCodecProvider`, чтобы presentation не импортировал data.
- **Consequences:** Ноль новых зависимостей и разрешений. Импорт необратимо заменяет состояние — отсюда обязательный диалог подтверждения; ошибки разбора показываются внутри диалога, а не в `SnackBar`, который перекрыт модальным окном. Пользователь должен сам позаботиться о сохранении текста (мессенджер, заметки).
- **Open questions:** файловый экспорт/импорт через `file_selector` + `share_plus` — Phase 5 (**BL-44**); слияние вместо замены — Phase 5.

### ADR-015: Streak freeze semantics
- **Status:** Accepted
- **Date:** 2026-11-05
- **Context:** Пропущенный день обрывает серию, хотя пользователь мог заболеть или не иметь доступа к телефону. Жёсткий сброс наказывает за разовую осечку и обесценивает длинную серию. Нужен механизм «заморозки», но он требует хранения состояния: `StreakInfo` — чистая производная от `DailyStats` и ничего не помнит.
- **Decision:**
  - Хранилище — таблица `frozen_days` (`dateEpochDays` PK, `consumedAtUtc`, `reason`); схема `schemaVersion 1 → 2`, миграция только добавляет таблицу (`onUpgrade`, без пересоздания v1).
  - `StreakInfo` расширяется: `+int frozenAvailable`, `+Set<LocalDate> frozenDates`; оба поля участвуют в `==`/`hashCode`.
  - Freeze начисляется за вехи: 1 за серию 7 дней, ещё 1 за 30 (максимум 2 доступных) — `StreakRule.frozenEarnedFor` + `StreakRule.maxAvailable`.
  - `ComputeStreak` при пропуске проверяет `frozenDates`: если день заморожен, серия продолжается и день входит в счёт; `frozenAvailable = clamp(earned(count) - frozen.length, 0, 2)`.
  - Расход заморозки — `MarkMissedDay`, вызывается из `bootstrapApp` для вчерашнего дня; условие — серия на конец дня перед пропуском уже заработала заморозку, и она не потрачена.
  - UI: `StreakCard` показывает остаток (`frozenAvailable`) и бейдж «Freeze использован», если заморозка израсходована за последние 7 дней.
- **Alternatives considered:** JSON-набор дат в `UserSettings` — отклонено: пришлось бы расширять формат экспорта ради одного поля, а `UserSettings` стал бы частично учебным состоянием.
- **Consequences:** Миграция схемы v1→v2 покрыта тестом (данные v1 переживают `onUpgrade`). Заморозки **не входят** в export/import формата v1 и не очищаются `ResetProgress` — BL-51. Полная логика непрерывности и защита от ручного добавления заморозок — BL-50.
- **Open questions:** сколько дней подряд можно морозить; попадут ли заморозки в формат экспорта v2; откат миграции при даунгрейде приложения.

### ADR-016: Sentry crash reporting
- **Status:** Accepted
- **Date:** 2026-11-06
- **Context:** Без crash reporting бета слепая: сбои видны только если пользователь сам пришлёт лог. Учебный цикл offline-first, поэтому сеть допустима только для телеметрии сбоев и не должна попадать в критический путь.
- **Decision:**
  - `sentry_flutter ^10.3.0` — единственный внешний сервис сбоев.
  - DSN только через `--dart-define=SENTRY_DSN=...`; в коде, pubspec, ассетах и git его быть не может.
  - Пустой DSN → `NoOpCrashReporter`: приложение работает, сбои уходят в `Logger`.
  - `sampleRate`: 1.0 в debug, 0.2 в release.
  - `tracesSampleRate: 0` — performance-трейсы в MVP выключены (BL-47).
  - `sendDefaultPii: false`, `attachStacktrace: true`.
  - iOS: `sentry_flutter` 10.x удалил CocoaPods и требует SPM; Flutter 3.47 включает SPM по умолчанию. `Podfile` не создаём.
  - Android: `minSdk 26` (требование `sentry_flutter` 10.x), `compileSdk`/`targetSdk`/`ndkVersion` не меняются.
- **Alternatives considered:**
  - `sentry_flutter` 9.x с CocoaPods — отклонено: устаревшая ветка, SPM уже default в Flutter 3.47.
  - Firebase Crashlytics — отклонено: зависимость от Google-сервисов, хуже для privacy.
  - Rollbar/Bugsnag — отклонено: меньше опыта в Flutter-экосистеме.
- **Consequences:**
  - Release-сборка требует `--dart-define` с DSN, иначе crash reporting молча выключен.
  - `minSdk` поднят 24 → 26 (Android 8.0): устройства на Android 7 больше не поддерживаются.
  - Тесты не поднимают нативный SDK: `bootstrapApp` принимает `sentryInit`, тесты передают no-op.
  - `presentation` зависит от `CrashReporter`, а не от Sentry: смена провайдера сбоев не затрагивает экраны.
- **Open questions:**
  - IP-адрес: `sendDefaultPii: false` не отключает сбор IP на стороне Sentry — это настройка проекта (Project Settings → Security & Privacy). Инструкция в README.
  - Performance traces — BL-47 (нужен ADR и спайк на устройстве).
  - Совместимость `jni`/`ndkVersion 28.2.13676358` с `sentry_flutter` 10.3 — BL-48, проверяется на первой APK-сборке.

### ADR-017: Local notifications
- **Status:** Accepted
- **Date:** 2026-11-06
- **Context:** Напоминания критичны для retention. Существующий Android-таргет: `compileSdk 36`, AGP 9.1.0, `minSdk 26`, Gradle 9.3.1, JDK 25 — всё это уже удовлетворяет `flutter_local_notifications` 22.3.3 (требуется `compileSdk 35+`, AGP 8.11.1+, десугаринг и `multiDex`).
- **Decision:**
  - `flutter_local_notifications ^22.3.3`, `timezone ^0.11.2`, `flutter_timezone ^5.1.1`.
  - `compileSdk = 36` литералом (не `flutter.compileSdkVersion`), AGP 9.1.0 без изменений.
  - Desugaring: `isCoreLibraryDesugaringEnabled = true` + `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`.
  - `multiDexEnabled = true`.
  - `AndroidScheduleMode.inexactAllowWhileIdle`; `SCHEDULE_EXACT_ALARM` **не** запрашивается.
  - Manifest: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `ScheduledNotificationReceiver` и `ScheduledNotificationBootReceiver` (`exported="false"`, 4 action из README пакета).
  - Провайдер `notificationServiceProvider` (override в `main`); `NotificationService` — `requestPermission`, `scheduleDailyReminder`, `cancelAll`.
  - Разрешение запрашивается при первом включении напоминаний в `ProfileScreen`, а не на старте.
- **Alternatives considered:**
  - `exact` + `SCHEDULE_EXACT_ALARM` — отклонено для MVP: Android 14+ не выдаёт разрешение автоматически, Play ограничивает его использование. BL-53 на будущее.
  - `workmanager` с ручной логикой — отклонено: избыточно для одного ежедневного напоминания.
  - `firebase_messaging` — отклонено: это push, а не локальные уведомления; сеть в offline-first MVP не нужна.
- **Consequences:**
  - Срабатывание «плавает» на ±5–15 минут (inexact alarm).
  - `compileSdk` зафиксирован литералом: смена дефолта во Flutter не меняет таргет молча.
  - iOS delegate (`AppDelegate`) не настроен — Phase 6c (нужен macOS).
  - В тестах плагин не поднимается: `bootstrapApp` принимает `notificationServiceBuilder`, `ProfileScreen` берёт сервис из DI.
  - TTS: `stts 1.3.4`, без Kotlin Gradle Plugin — предупреждение сборки, которое давал `flutter_tts`, устранено (ADR-018).
- **Open questions:** реальное срабатывание на устройстве (Phase 6c); точные будильники (BL-53); iOS delegate.

### ADR-018: TTS migration to stts
- **Status:** Accepted
- **Date:** 2026-11-06
- **Context:** `flutter_tts 4.2.5` применяет Kotlin Gradle Plugin. Сборка Flutter 3.47.9 предупреждает, что будущие версии Flutter перестанут собирать такие плагины («plugins that apply KGP»), то есть зависимость — отложенная поломка сборки. `stts 1.3.4` даёт TTS (и STT) без применения KGP, поддерживает текущий Flutter (>=3.44.0) и требует `minSdk 21`.
- **Decision:** Заменить `flutter_tts` на `stts ^1.3.4`; `FlutterTtsService` → `SttsTtsService`; `ttsProvider` → `SttsTtsService(Tts())`. Интерфейс `TtsService` (`speak`, `stop`) не меняется. Скорость пересчитывается ×2 из шкалы приложения `0.1..1.0` в rate платформы `0.1..10.0`.
- **Alternatives considered:**
  - Оставить `flutter_tts` и ждать версию с Built-in Kotlin — отклонено: поломка наступит при обновлении Flutter, а обновление неизбежно.
  - `flutter_tts` со своим форком — отклонено: поддержка форка на нашей стороне не оправдана.
- **Consequences:**
  - Размер APK немного больше: `stts` содержит и STT-код, который мы не используем.
  - `setVoice` не перенесён: выбор голоса остаётся через `setLanguage` (BCP-47), конкретный голос — Phase 8.
  - AGP не пришлось поднимать: несмотря на `classpath 9.2.1` в модуле `stts`, сборка на AGP 9.1.0 и Gradle 9.3.1 прошла. Предупреждение KGP исчезло.
- **Open questions:** выбор конкретного голоса (Phase 8); проверка звука на реальном устройстве (Phase 6c).

### ADR-019: AI associations via proxy
- **Status:** Accepted
- **Date:** 2026-11-06
- **Context:** Пользователю нужна мнемоническая ассоциация к слову. Прямой вызов провайдера модели из приложения означал бы ключ в APK (запрещено), поэтому развёрнут прокси `https://english-edu-ai.forses17.workers.dev/`. Учебный цикл остаётся offline-first: без сети урок, повторение и прогресс работают как раньше.
- **Decision:**
  - `AiClient` (`lib/data/ai/ai_client.dart`) поверх `http.Client`: `POST` JSON `{"word": ...}` на прокси, таймаут 10 с, ответ `{"association": ...}`.
  - Ошибки — типизированный `AiException` (статус, невалидный JSON, пустая ассоциация); таймаут — `TimeoutException`. UI показывает SnackBar, карточка остаётся рабочей.
  - Запрос только по явному нажатию «Подсказка» и только после раскрытия карточки: до ответа подсказка выдавала бы перевод.
  - Ключ провайдера живёт только на прокси; в клиенте, `.env`, ассетах и git его нет.
  - `aiClientProvider` создаётся в DI, тесты подменяют его `MockClient`.
- **Alternatives considered:**
  - Прямой вызов DeepSeek из приложения — отклонено: ключ попадал бы в артефакт, и его нельзя отозвать без релиза.
  - Локальная модель в MVP — отклонено: размер, батарея, качество.
  - Без AI вовсе — отклонено владельцем: подсказка нужна в бете.
- **Consequences:**
  - Нажатие «Подсказка» отправляет **одно слово** на прокси — это учебные данные, но действие явное и точечное. Ни прогресс, ни ответы, ни статистика не уходят.
  - Без сети подсказка недоступна (SnackBar), остальное приложение работает.
  - Прокси — внешняя зависимость: его падение не ломает урок, но и подсказок не будет.
  - Локальный кэш в `word_hints` (schema v4): повторное нажатие не ходит в сеть. Инвалидация по `term` — при редактировании слова кэш перезапрашивается. Ошибки AI не кэшируются.
- **Open questions:** TTL для кэша (сейчас запись вечная) — BL-58; rate limiting на прокси; что показывать при 429; отправка контекста (перевод/пример) для более точной ассоциации.

### ADR-020: Error Hunter contract
- **Status:** Accepted
- **Date:** 2026-11-06
- **Context:** Прокси `error_hunter` обновлён (systemPrompt + fallback на воркере) и теперь всегда возвращает `correctWord`. Проверено запросами к живому эндпоинту: `{"sentence":"She have sent the invoice…","wrongWord":"have","correctWord":"has","options":["have","has","had"]}` — поле есть во всех трёх пробах (`book`, `invoice`, `server`). До этого клиент выводил ответ как первый вариант ≠ `wrongWord`, то есть порядок `options` фактически был контрактом.
- **Decision:** `correctWord` — обязательное поле ответа. Порядок `options` контрактом **не** является: правильный вариант определяется только по `correctWord`.
- **Alternatives considered:**
  - Оставить вывод по порядку `options` — отклонено: любое перемешивание вариантов на сервере ломало бы проверку ответа.
  - Хардкодить правильный ответ в приложении — невозможно: задание генерируется на лету.
- **Consequences:**
  - BL-59 закрыт: клиент читает `correctWord` напрямую (`ErrorHunterTask.fromJson`).
  - Клиентский fallback («первый вариант ≠ `wrongWord`») остаётся как защита от старых версий прокси, но при новом контракте не используется.
  - Прокси валидирует `wrongWord` и `correctWord` до одного слова (`split(' ')[0]` + системный промпт): клиент ожидает ровно одно слово, потому что сравнивает его с отдельными словами предложения. **BL-60 закрыт** (правка на воркере, клиент не менялся).
- **Open questions:** нормализовать ли `wrongWord` на воркере (всегда одно слово) или научить клиент искать фразу в предложении — BL-60.

### ADR-021: Analytics — read-only dashboard
- **Status:** Accepted
- **Date:** 2026-11-06
- **Context:** Пользователю нужен обзор прогресса: сколько слов выучено, как шли последние дни, что даётся тяжело и когда ждать полного mastery. Все данные уже есть в `words`, `word_progresses` и `daily_stats` — писать нечего, нужен только срез.
- **Decision:**
  - `GetAnalytics` (domain) собирает `Analytics`: счётчики по статусам, топ-5 слов по `lapses`, статистику за 7 дней и прогноз даты mastery. Только чтение, ничего не сохраняет.
  - Слова без записи в `WordProgress` считаются новыми — та же семантика, что в `GetTodayQueue`.
  - Прогноз — `LocalDate?`: скорость = `mastered / дни с первого показа`; при `mastered == 0` или отсутствии остатка прогноз не строится (null), а не выдаётся из нуля.
  - `analyticsProvider` — `FutureProvider`, данные приходят в `AnalyticsSection` на `ProfileScreen`.
- **Alternatives considered:**
  - Считать в виджете — отклонено: правила запрещают доменную логику в presentation, и это ломало бы тестируемость.
  - Хранить агрегаты в БД — отклонено: избыточно, источники уже есть, а кэш пришлось бы инвалидировать на каждом ответе.
  - Линейная регрессия по дням — отклонено для MVP: истории mastery по дням нет, оценка была бы необоснованной.
- **Consequences:**
  - Три чтения БД (`getAll` слов, `getAll` прогресса, `getRange` за 7 дней) на открытие секции; при росте словаря — BL-55 (SQL-агрегация).
  - Прогноз — эвристика: при нерегулярных занятиях дата сдвигается, и это честно показывается как оценка.
  - Окно графика — ровно 7 дней, включая сегодня (пустые дни дают минимальный столбец).
- **Open questions:** нужен ли фильтр по периоду (30 дней); показывать ли XP; агрегировать ли в SQL при росте словаря.

### ADR-022: Cloud sync via Supabase (optional, manual)
- **Status:** Accepted
- **Date:** 2026-11-06
- **Context:** Прогресс живёт только в локальной Drift-базе: смена устройства или потеря телефона означает потерю всей истории повторений. Нужен бэкап и перенос между устройствами, при этом учебный цикл обязан оставаться офлайновым.
- **Decision:**
  - Источник истины — локальная БД. Облако (Supabase) хранит копию `WordProgress` в таблице `user_progress` с составным ключом `(user_id, word_id)`.
  - Контракты в domain: `CloudSyncService` (`push`/`pull`/`sync`) и `CloudAuthService`; Supabase-реализации — в `lib/data/sync/`. Presentation не импортирует Supabase.
  - Транспорт отделён интерфейсом `RemoteProgressStore`: слияние тестируется без сети и без SDK.
  - Конфликты разрешаются по `updated_at_utc` (для записи это `lastReviewedAt ?? firstSeenAt`): побеждает более поздняя строка, равные метки не перезаписываются, чтобы повторный `pull` не писал в БД без причины.
  - Время в облаке — UTC-миллисекунды epoch (`bigint`), как и в остальной системе: строки не зависят от часового пояса устройства.
  - Синхронизация ручная (кнопка в профиле). Фонового обмена нет: офлайн-цикл не должен зависеть от сети, а фоновая синхронизация потребовала бы планировщика и разрешений.
  - Конфигурация только через `--dart-define=SUPABASE_URL` и `--dart-define=SUPABASE_ANON_KEY`. Пустые значения → `isCloudConfigured == false`, провайдеры отдают заглушки (`UnavailableCloudAuthService`, `UnavailableCloudSyncService`), профиль показывает «недоступна».
  - Вход — magic link (`signInWithOtp`), возврат по схеме `io.supabase.englishedu://login-callback/`, объявленной в `AndroidManifest.xml`; SDK перехватывает ссылку сам.
  - RLS: пользователь читает и пишет только строки со своим `auth.uid()`; `user_id` подставляет клиент из текущей сессии, без сессии операция падает `CloudSyncException`.
- **Alternatives considered:**
  - Firebase — отклонено: Firestore потребовал бы другой модели данных и не дал бы SQL/RLS-контроля над прогрессом.
  - Собственный бэкенд — отклонено: вне scope MVP, требует хостинга и своей аутентификации.
  - Автоматическая фоновая синхронизация — отклонено на этом этапе: планировщик, разрешения и разрешение конфликтов в фоне дают больше рисков, чем пользы, пока синхронизация ручная и предсказуемая.
  - Last-write-wins по времени устройства — отклонено: часы устройств не синхронизированы, поэтому метка берётся из доменного события ответа, а не из `now()` в момент отправки.
- **Consequences:**
  - Прогресс переносится между устройствами, но не автоматически: пользователь нажимает кнопку и видит счётчики «отправлено / получено».
  - Удаление прогресса локально (сброс) не удаляет строки в облаке: следующий `pull` вернёт их. Это осознанно — облако работает как бэкап; полноценное удаление — отдельная задача.
  - `user_progress` не хранит `Word`-контент: слова приходят из seed и `words`; при расхождении словарей строка прогресса для отсутствующего слова остаётся невидимой, но не теряется.
  - anon key передаётся флагом сборки: он публичный по дизайну Supabase, но привязан к проекту и в репозиторий не попадает.
  - Синхронизируются только `WordProgress`; `review_logs`, `daily_stats`, настройки и заморозки — нет (см. Open questions).
- **Open questions:** синхронизировать ли `review_logs` и `frozen_days` (сейчас состояние выводимо из прогресса лишь частично); нужен ли инкрементальный `pull` по `updated_at_utc > since`; как показывать удаление прогресса в облаке; нужна ли автопроверка конфликта версий схемы облака.

### ADR-023: CEFR level (A0–C2) for words and for the user
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Словарь рос без градации сложности: новичок получал в уроке `ubiquitous` наравне с `cat`, а грубые метки вида «beginner/intermediate» не дают ни фильтра, ни осмысленного подбора. Нужна шкала, которую знают пользователи и в которую можно раскладывать контент.
- **Decision:**
  - `CefrLevel` (domain, `lib/domain/value_objects/cefr_level.dart`) — enum `a0…c2` с `label` (`A0`…`C2`) и `description`; порядок значений задаёт шкалу, поэтому сравнение идёт через `index`. `A0` — Pre-A1, которого нет в оригинальном CEFR, но он нужен для слов до первого уровня.
  - `Word.level` (default `a1`) и `UserSettings.preferredLevel` (default `a1`). Оба non-nullable: «нет уровня» и «A1» вели бы себя одинаково, а nullable-поле пришлось бы обрабатывать в каждом фильтре.
  - `newWords` в `GetTodayQueue` фильтруются по `word.level.index <= settings.preferredLevel.index`. Причина: слово выше уровня пользователь разберёт грамматически неверно и только закрепит ошибку.
  - `dueWords` не фильтруются: если пользователь уже начал учить слово (добавил вручную или уровень понизили), расписание SM-2 важнее фильтра — иначе прогресс по нему замирает навсегда.
  - Словарь даёт фильтр по уровню как отдельный UI-фильтр, который складывается по AND с категорией и вкладкой. Фильтр словаря не влияет на очередь: это инструмент просмотра, а не настройка обучения.
  - В БД уровень хранится меткой в нижнем регистре (`a0`…`c2`), а не индексом enum: индексы привязаны к порядку в коде, а метка — к смыслу. DDL-дефолт `'a1'` совпадает с регистром записываемых значений; чтение (`CefrLevel.fromLabel`) регистр не учитывает.
  - Seed без поля `level` даёт `A1`: контент не переписывается в этой задаче (Phase 13b).
- **Alternatives considered:**
  - «beginner / intermediate / advanced» — отклонено: три ступени не дают ни фильтра, ни предсказуемого порядка, и расходятся с тем, как уровни называют в учебниках и на экзаменах.
  - Индекс enum в БД — отклонено: перестановка значений в коде сделала бы старые строки неоднозначными.
  - Фильтр очереди по уровню и для `dueWords` — отклонено: пользователь теряет доступ к уже начатым словам.
  - Автоматическое определение уровня по ответам (адаптивный тест) — отклонено для MVP: нет калиброванных данных, а ложное определение молча спрятало бы половину словаря.
- **Consequences:**
  - Миграция **v5 → v6**: `words.level` и `user_settings.preferred_level` с `DEFAULT 'a1'`; старые строки получают A1 без потери данных (тест `migration v5 to v6 adds level and preferred_level columns`).
  - Онбординг вырос до четырёх страниц: выбор уровня спрашивается до первого урока, иначе очередь на первом запуске фильтруется по A1 по умолчанию.
  - Смена уровня в профиле инвалидирует `getTodayQueueProvider` и `dailyGoalProvider`: иначе до перезапуска показывался бы план по старому уровню.
  - Уровень перенесён в export: `Word.level` — схема снимка v4 (ADR-005, **BL-67** Done), `UserSettings.preferredLevel` — v5 (**BL-68** Done). Снимки v1–v4 читаются с `preferredLevel = A1`.
  - Слова без метки в seed — все A1: пока контент не размечен, фильтр по B1+ в словаре даёт пусто (BL-65).
- **Open questions:** насыщение словаря по уровням — Phase 13b (BL-65); нужен ли отдельный «сложный режим» (слова выше уровня по явному запросу); учитывать ли уровень в `AddWordDialog`.

### ADR-024: Duplicate prevention
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Пользователь может добавить `apple` и `Apple` — это две карточки на одно слово, каждая со своим прогрессом SM-2. Тот же эффект даёт импорт снимка, собранного до слияния словаря или правленного руками. Дубликаты ломают очередь дня (одно слово показывается дважды) и статистику (mastery считается по карточкам, а не по словам).
- **Decision:**
  - `WordRepository.findByTerm` — точный поиск по нормализованному `term` (`trim().toLowerCase()`), сравнение в SQL по индексированной колонке. Подстроки не совпадают: `apple` не блокирует добавление `apple pie`.
  - `AddWordDialog` перед вставкой проверяет `findByTerm` и при совпадении показывает диалог «Слово уже есть: «apple» — яблоко. Перейти к нему?» с кнопками «Отмена» / «Перейти». Дубликат не сохраняется ни при каком ответе: «Перейти» закрывает форму и возвращает `AddWordOutcome.duplicate`, «Отмена» оставляет форму открытой для правки.
  - `DictionaryScreen` различает исходы: `added` — инвалидация списка и SnackBar «Добавлено», `duplicate` — SnackBar «Слово уже есть в словаре».
  - `ExportPayloadCodec.decode` дедуплицирует слова по `term.trim().toLowerCase()`, оставляя первое вхождение. Прогресс отброшенных слов тоже удаляется — иначе внешний ключ `word_progresses → words` не даст импорт; журнал ответов остаётся (он append-only и без FK, ADR-005). Отчёт уходит в лог: `import: skipped N duplicates, M progress rows`.
  - Нормализация одна на всех: `trim` + нижний регистр. Хранение `term` уже нормализовано (seed и `AddWordDialog`), поэтому поиск и сравнение совпадают.
- **Alternatives considered:**
  - UNIQUE-индекс по `term` в БД — отклонено на этом этапе: миграция v6 → v7 и падение вставки вместо диалога; пользователю нужно объяснение, а не исключение. Кандидат на Phase 14 вместе с гомонимами.
  - Поиск через `search` + сравнение в Dart — отклонено: `search` ищет подстроку по term И translation и нашёл бы лишнее; на каждый ввод читалась бы вся таблица.
  - Молча пропускать дубликат при добавлении — отклонено: пользователь не понимает, почему слово не появилось.
  - Слияние прогресса дубликатов при импорте (максимум из двух) — отклонено: два прогресса на один `wordId` дают конфликт первичного ключа, а правило «какой из них главнее» пришлось бы угадывать.
- **Consequences:**
  - Одно слово — одна карточка: повторный ввод в любом регистре и с пробелами по краям даёт диалог, а не вторую строку.
  - Гомонимы (`apple` — яблоко, `Apple` — компания) теперь невозможно завести двумя словами: нужен `Word.senses`, это BL-69.
  - Импорт старого снимка с дублями проходит, но теряет прогресс отброшенных записей. Предупреждение в логе — единственный след; UI об этом не сообщает.
  - Проверка перед вставкой не атомарна: два параллельных добавления одного слова теоретически могут пройти оба. Практически ввод идёт через модальный диалог, но надёжная гарантия — UNIQUE-индекс (BL-69/Phase 14).
- **Open questions:** гомонимы и senses (BL-69); UNIQUE-индекс по `term` с миграцией; сообщать ли пользователю о пропущенных прогрессах при импорте.

### ADR-025: Cloze Test architecture
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Нужна вторая мини-игра, которая проверяет не узнавание перевода, а активное воспроизведение слова в контексте. Прокси уже отдаёт задание по `{type: "cloze_test", word}`; генерация стоит денег и времени, а словарь пользователя повторяется — значит задание имеет смысл кэшировать.
- **Decision:**
  - `ClozeTask` (VO) — `sentence` с пропуском `___` и `answer`; `fromJson` живёт в domain рядом с VO (как у `ErrorHunterTask`), `dart:convert` туда не протекает.
  - Контракт `ClozeGenerator` в domain, реализация — `AiClient.generateCloze` (data): presentation не знает про HTTP, прямой доступ к провайдеру модели запрещён (ADR-019).
  - Кэш — таблица `cloze_tasks` (schema **v6 → v7**): `wordId` PK → `words.id` ON DELETE CASCADE, `sentence`, `answer`, `createdAtUtc`. Одна запись на слово, `insertOnConflictUpdate`.
  - `GetClozeTask` — кэш → генерация → кэш. Ошибка генератора **не** кэшируется: офлайн-экран показывает «не удалось», задание появится, когда появится сеть.
  - Время создания приходит из домена (`clock`), data-слой системные часы не читает — иначе тесты недетерминированы.
  - Экран `ClozeTestScreen` берёт **случайное** слово из словаря, а не из очереди дня: игра не должна тратить дневной лимит новых слов и портить расписание SM-2.
  - Сравнение ответа — `trim` + нижний регистр + удаление непечатаемых символов; верный ответ закрывает ввод и открывает «Следующее задание», неверный оставляет попытку.
  - Кэш заданий не входит в export/import: это производные данные, которые можно сгенерировать заново; сброс прогресса их не трогает.
- **Alternatives considered:**
  - Хранить только `sentence` и выводить ответ из пропуска в словаре — отклонено: прокси присылает `answer`, а угадывание формы слова (время, число) давало бы ложные проверки.
  - Генерировать задание каждый показ — отклонено: сеть в учебном цикле и оплата каждого повтора; кэш даёт мгновенный второй показ.
  - Брать слово из `TodayQueue` — отклонено: игра шла бы по тем же карточкам, что урок, и раскрывала бы ответы дня.
  - Отдельная таблица со всеми вариантами ответа — избыточно для MVP.
- **Consequences:**
  - Миграция **v6 → v7** — только `m.createTable(clozeTasks)`, существующие данные не пересоздаются (тест `migration v6 to v7 creates the cloze_tasks table`).
  - Кэш растёт на одну строку на слово; при удалении слова задание уходит каскадом.
  - Задание не инвалидируется при редактировании термина: кэш ключуется по `wordId`, а не по `term` — в отличие от подсказок (ADR-019). Для игры это приемлемо: пропуск остаётся валидным для смысла слова; при необходимости — `term` в таблицу.
  - Первый показ слова требует сети: экран честно показывает ошибку с «Повторить» вместо пустого задания.
  - Игра не влияет на `DailyStats` и XP: это развлечение, а не учебная сессия.
  - **Phase 26b:** ввод текста заменён выбором из 5 вариантов (тап). `ClozeTask` хранит `correctWord` + `options`; валидация `fromJson`: ровно 5, содержит correctWord без учёта регистра. Кэш: колонка `options` TEXT nullable (**schema v15 → v16**, JSON-массив); записи до v16 (null) инвалидируются на чтении → перегенерация через AI. Колонка `answer` в БД сохранена (маппер `row.answer ↔ correctWord`). ErrorHelperButton (ADR-042) сохранён при неверном выборе.
- **Open questions:** инвалидировать ли кэш по `term`; показывать ли подсказку-перевод после двух ошибок; добавить ли cloze-задания в очередь повторения как отдельный тип карточки.

### ADR-026: Weak words review
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** SRS показывает слово ровно тогда, когда созрело `dueAt`, и это правильно для долговременной памяти. Но проблемные карточки — те, что пользователь уже проваливал (`lapses > 0`) или чей ease-фактор просел ниже 2.0 — всплывают по расписанию слишком редко: за неделю `again` по слову успевает забыться. Нужен способ «добить» их по своей воле, не ломая расписание.
- **Decision:**
  - `GetWeakWordsQueue` (domain): фильтр `lapses > 0 || ease < 2.0`, сортировка — сначала больше провалов, при равенстве — меньше ease. `newWords` пуст: это повторение, а не изучение.
  - Порог ease — **2.0**, а не стартовые 2.5: 2.5 — норма новой карточки, поэтому «ниже 2.0» ловит просевшие, а не все подряд.
  - Прогресс без слова (слово удалили) пропускается; статус (`learning`/`mastered`) не фильтр — провал возвращает в повторение и выученное слово.
  - `LessonMode` (`normal` / `weak`) + `LessonScreen({mode})`: один экран на два сценария, различие — источник очереди и заголовок. Дублировать экран ради другого провайдера значило бы разъезжаться в поведении карточки, отката и `PopScope`.
  - В weak-режиме заголовок — «Сложные слова» вместо счётчика карточек: счётчик остаётся в обычном уроке, где он и есть основной ориентир.
  - Кнопка «Повторить сложные (N)» на главном экране появляется только при `N > 0`; при нуле — `SizedBox.shrink()`, чтобы не вести на пустой экран.
  - Провайдеры: `getWeakWordsQueueProvider` (use case), `weakWordsQueueProvider` (`FutureProvider<TodayQueue>`, читается уроком), `weakWordsCountProvider` (`FutureProvider<int>`, бейдж).
- **Deviates from the task text:** в задании сказано «после weak-сессии home providers не инвалидировать, weak не влияет на daily goal». Это неверно для текущего кода: ответ в weak-режиме идёт через тот же `RecordReview`, который поднимает `DailyStats` (XP, ответы, серия) — значит дневная цель и серия **меняются**, и оставлять их устаревшими нельзя. Инвалидация выполняется в обоих режимах, плюс сбрасывается `weakWordsQueueProvider`: после ответов ease и `lapses` изменились, и бейдж должен пересчитаться.
- **Alternatives considered:**
  - Отдельный экран под weak-режим — отклонено: копия 300 строк с риском разъехаться в откате и подтверждении выхода.
  - Менять `GetTodayQueue` флагом — отклонено: очередь дня — контракт главного экрана, режим повторения не должен его касаться.
  - Показывать кнопку всегда (с нулём) — отклонено: пустой экран после нажатия.
  - Считать weak-ответы «не настоящими» (не писать в `DailyStats`) — отклонено: это меняет SRS/статистику, что запрещено рамками задачи, и обесценивает работу пользователя.
- **Consequences:**
  - Пользователь может явно повторить проблемные слова. Это **не** замена SRS: `dueAt` по-прежнему определяет обычную очередь, weak-сессия лишь даёт дополнительный проход.
  - Weak-сессия влияет на прогресс и дневную статистику (XP, серия) — так же, как обычный урок.
  - Порог `lapses > 0` включает любое слово, проваленное хотя бы раз: после `again` карточка попадёт в «сложные» до первого уверенного ответа.
  - Бейдж считает по всей базе (`getAll` прогресса) — при росте словаря до десятков тысяч нужен SQL-фильтр (BL-55).
- **Open questions:** Smart review — алгоритм сам выбирает, что повторить (пропущенные, трудные, давно не виденные) — BL-70; нужен ли отдельный порог `lapses >= 2` для «совсем плохих».

### ADR-027: Word Scramble
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Нужна тренировка орфографии: узнавание перевода (урок) и вставка слова в предложение (cloze, ADR-025) не проверяют, помнит ли пользователь, как слово пишется. AI для этого не нужен — слова и переводы уже в локальном словаре, поэтому игра работает офлайн.
- **Decision:**
  - `ScramblePuzzle` (VO): `word`, `translation`, `scrambled` (буквы в случайном порядке), `solution` (lowercase). Порядок букв входит в равенство — это часть задания, а не деталь реализации.
  - `GenerateScramblePuzzles` (domain): случайные `count` слов словаря (по умолчанию 10), буквы перемешиваются до тех пор, пока `scrambled != solution` (до 10 попыток).
  - `Random` инжектится: тесты подставляют `Random(seed)` и получают детерминированный результат, приложение — несеяный.
  - Слова короче двух букв отбрасываются: у `a` и `i` нет нетривиальной перестановки, гарантия `scrambled != solution` для них физически недостижима.
  - Автопроверка при полном ответе: пользователь не нажимает «Проверить», сравнение идёт по `solution` после последней буквы.
  - Неверный ответ: `shakeX` поля, красные плашки, `heavyImpact`, через 800 мс ответ сбрасывается. Верный: `scaleXY`-пульс, `mediumImpact`, SnackBar, через 800 мс следующая карточка.
  - Пока идёт пауза после ответа, ввод заблокирован (`_waiting`): иначе двойной тап перескочил бы карточку.
  - После последней карточки — диалог «Сессия завершена» с итогом и выбором «Ещё раз» / «Готово».
  - Прогресс SRS игра **не** пишет: это развлечение, а не повторение (BL-71).
- **Alternatives considered:**
  - Проверка по кнопке «Проверить» — отклонено: лишний тап на каждой карточке, автопроверка по длине слова очевидна пользователю.
  - Генерация через AI (как cloze) — отклонено: усложняет и требует сети ради данных, которые уже есть локально.
  - Хранить задания в БД — отклонено: перемешивание детерминировано из слова, кэш ничего не экономит (в отличие от cloze).
  - Записывать `RecordReview` — отложено (BL-71): сейчас ответы в игре не влияют на `dueAt`, иначе игра начала бы менять расписание урока.
- **Consequences:**
  - Игра работает без сети и без ключей — единственная из трёх, полностью офлайновая.
  - Порядок слов в сессии случайный: два запуска подряд дают разные наборы (дубли между сессиями возможны).
  - Односложные слова в игру не попадают — пользователь их там и не ждёт.
  - Схема БД не меняется: новых таблиц нет, миграции нет.
- **Open questions:** записывать ли `RecordReview` после раунда (BL-71); нужен ли режим «только проблемные слова» через `GetWeakWordsQueue`; стоит ли давать подсказку-первую букву после двух ошибок.

### ADR-028: Listening Dictation + SRS integration
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Узнавание перевода и орфография уже тренируются, но слух — нет: пользователь читает слово, а не слышит его, хотя в разговоре опознать слово на слух важнее. Кроме того, мини-игры были изолированы от SRS (BL-71): ответы в них не влияли на расписание, то есть игра не помогала запоминанию.
- **Decision:**
  - `GenerateDictationQueue` (domain) — до 10 случайных слов словаря; `Random` инжектится, тесты детерминированы.
  - TTS читает слово; голос и скорость берутся из `UserSettings`, сервис — через `ttsProvider` (ADR-012/018), а не напрямую из плагина.
  - Диктант пишет прогресс в SRS: верный ответ — `ReviewGrade.good`, ошибка — `ReviewGrade.again`, через тот же `RecordReview`, что и урок.
  - `Word Scramble` тоже пишет SRS (BL-71 закрыт): `good` за верный ответ, `again` — только когда слово не собралось с трёх попыток. Одна опечатка не должна портить расписание.
  - **Запись не больше одного раза на слово за сессию** (`Set<WordId> _recorded`): в диктанте Enter можно нажать несколько раз, в scramble слово можно пересобрать — повторная запись перезаписала бы прогресс «угадыванием».
  - После записи инвалидируются кэши главного экрана (серия, очередь, дневная цель, бейдж слабых слов) — ответ меняет статистику так же, как в уроке.
  - Правильный ответ в диктанте показывается только после ошибки: иначе это была бы не проверка слуха, а чтение.
- **Alternatives considered:**
  - Не писать SRS из игр — отклонено (это и был BL-71): игра без влияния на прогресс не помогает запоминанию.
  - Писать `again` за любую ошибку в scramble — отклонено: перестановка букв лояльна к случайным опечаткам, `again` должен означать «слово не знаю».
  - Отдельная таблица прогресса игр — отклонено: два источника истины по одному слову разъедутся.
  - `ReviewGrade.easy` за быстрый верный ответ — отклонено для MVP: измерение времени добавило бы состояние и таймеры без доказанной пользы.
- **Consequences:**
  - Ответы в диктанте и scramble влияют на `dueAt`; SRS остаётся единственным источником прогресса.
  - Схема БД не меняется: новых таблиц нет, миграции нет.
  - Диктант требует озвучки: без TTS слово не услышать, поэтому падение плагина показывается SnackBar, а слово остаётся доступным по памяти.
  - Сбой записи в SRS не обрывает сессию: ошибка уходит в лог, ответ просто не попадает в прогресс.
  - Error Hunter по-прежнему не пишет в SRS: он про грамматику, а не про запоминание слов (BL-72).
- **Open questions:** записывать ли Error Hunter (BL-72); давать ли `easy` за верный ответ без ошибок и быстро; показывать ли пользователю, что игра пишет прогресс.

### ADR-029: UI dependencies
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** В `pubspec.yaml` появились `google_fonts`, `flutter_animate` и `smooth_page_indicator` без записи в DECISIONS.md — нарушение правила `40-forbidden.md` п.11 («новая зависимость без ADR»). Пакеты уже используются: типографика Inter, анимации карточек и индикатор страниц онбординга. Оставлять решение незафиксированным нельзя, а удалять работающий UI ради формы — дороже, чем записать решение.
- **Decision:**
  - `google_fonts` — статические TTF (Inter) в `assets/google_fonts/`, runtime fetching отключён (`GoogleFonts.config.allowRuntimeFetching = false` в `main`). Из сети шрифты не качаются: offline-first не нарушается ни на первом запуске, ни в тестах.
  - `flutter_animate` — анимации (`fadeIn`, `slideY`, `shakeX`, `scaleXY`) на интерактивных экранах и в играх.
  - `smooth_page_indicator` — индикатор страниц в онбординге.
  - Все три пакета живут только в presentation; domain и data их не импортируют.
- **Alternatives considered:**
  - Не фиксировать ADR (оставить как есть) — отклонено: прямое нарушение правила, и следующая зависимость добавилась бы так же молча.
  - Убрать пакеты и написать вручную — отклонено: анимации и индикатор уже работают; ручная реализация даст больше кода без выгоды для пользователя.
  - `flutter_animate` → `AnimationController` вручную — отклонено: тот же объём поведения дороже в поддержке.
  - Шрифт из сети (поведение `google_fonts` по умолчанию) — отклонено: первый кадр без сети показывал бы системный шрифт.
- **Consequences:** три пакета в `pubspec.yaml` (версии — см. `pubspec.yaml`; источник правды по факту — `pubspec.lock`, ADR-007); presentation зависит от них, domain/data — нет; сетевой загрузки шрифтов нет, офлайн-цикл не затронут; размер ассетов растёт на файлы Inter.
- **Open questions:** альтернативы для сложных анимаций (Lottie: confetti при завершении сессии, переходы между экранами) — BL-74.

### ADR-030: Daily Challenge
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Retention — главный KPI беты: пользователь забывает про приложение через три дня, а SRS сам по себе не даёт причины открыть его сегодня. Нужна ежедневная цель, которая заметна на главном экране и награждается.
- **Decision:**
  - Отдельная таблица `daily_challenges` (**schema v7 → v8**), одна запись на локальный день (`dateEpochDays` PK). Тип хранится именем значения enum, а не индексом: порядок значений в коде может измениться.
  - Четыре типа (`DailyChallengeType`): `review20` (20 повторов, 50 XP), `streak10` (10 верных подряд, 30 XP), `new5` (5 новых слов, 40 XP), `noMistakes` (10 без ошибок, 60 XP). Цель и награда — поля самого значения, поэтому расхождение между ними невозможно.
  - Тип выбирается случайно **один раз за день** при первом обращении и дальше живёт в БД: иначе цель «переизбиралась» бы до удобной.
  - Прогресс двигается внутри `RecordReview` (`required UpdateChallengeProgress challengeProgress`), то есть на всех путях ответа — урок, слабые слова, диктант, scramble. Альтернатива «из экрана» оставила бы игры без прогресса (нарушение ADR-028).
  - Ошибка шага задания **не откатывает** ответ: `UpdateChallengeProgress` глушит её внутри (`catch` → `return`), `RecordReview` не знает о сбое. Задание — вспомогательный слой, SRS первичен.
  - Награду выдаёт use case `ClaimDailyChallenge`, а не виджет: XP пишется в `DailyStats`, а presentation не имеет права ходить в репозитории (`40-forbidden.md` п.16, `20-code-style.md` п.21). Повторное нажатие возвращает 0 и не начисляет XP дважды.
  - `noMistakes`: `hard` нейтрален (ни +1, ни сброс) — трудный ответ не считается чистым, но и не обнуляет серию.
  - Карточка `DailyChallengeCard` стоит после `DailyGoalCard` (Streak → DailyGoal → Challenge): задание необязательно, а серия и план — первичны.
- **Alternatives considered:**
  - Проверка выполнения в экране урока — отклонено: диктант и scramble шли бы через тот же `RecordReview`, но не двигали бы задание.
  - XP прямо из виджета (`DailyStats.xpGained +=`) — отклонено: прямой доступ к данным из presentation.
  - `const` конструктор `DailyChallenge` — отклонено: `completedAt`/`claimedAt` проверяются на UTC в runtime, `assert` в release вырезан (как у `WordProgress`).
  - Пять разных таблиц под каждый тип — отклонено: одна таблица с полем типа проще и не требует миграции при добавлении типа.
- **Consequences:** миграция v8 покрыта тестом (`migration v7 to v8 creates the daily_challenges table`); 671 тест. Прогресс серийных заданий может **уменьшаться** (`again` сбрасывает), поэтому индикатор на карточке ходит назад — это ожидаемое поведение типа, а не сбой. Челлендж не входит в export/import: снимок переносит прогресс слов, а задание привязано к конкретному дню устройства. Двойное начисление XP (ответ + награда) суммируется в `DailyStats.xpGained`.
- **Open questions:** серия выполненных челленджей — BL-75; кастомные типы заданий — Phase 16; показывать ли челлендж в статистике (`GetAnalytics`).

### ADR-031: Homonyms via duplicate terms
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Английский полон гомонимов: `bank` — банк и берег, `apple` — фрукт и компания. Блокировка дублей (ADR-024) не давала завести второе значение: пользователь видел «Слово уже есть» и не мог сохранить другой смысл. При этом две карточки на один термин — это ровно то, что нужно SRS: значения запоминаются независимо.
- **Decision:**
  - Разные `Word` с одинаковым нормализованным `term` и **разными** `id` — это разные senses. Ограничение «одно слово — одна карточка» снимается.
  - `WordRepository.findAllByTerm` возвращает все senses одного термина; `findByTerm` **не меняется** и остаётся проверкой seed/import.
  - `AddWordDialog` при непустом результате показывает диалог «Добавить ещё одно значение?» со списком существующих переводов и частью речи; «Добавить как новое» создаёт карточку с новым `id` (его даёт `nextId()`), «Отмена» оставляет форму открытой.
  - `partOfSpeech` выводится рядом с переводом в словаре и в диалоге: это единственное, что отличает senses визуально («яблоко (noun)» против «компания (noun)»).
  - SRS: каждая sense — отдельная карточка со своим `WordProgress`, `dueAt` и статистикой. Ошибка в одной не влияет на другую.
  - **Схема БД не меняется** (остаётся v8): ограничения UNIQUE по `term` нет, поэтому новые типы не нужны.
  - `AddWordOutcome.duplicate` удалён: исход «такое уже есть» стал недостижим, а мёртвый код запрещён DoD. Отмена выражается `null`.
- **Alternatives considered:**
  - (A) `Word.senses: List<Translation>` — отложено (BL-76): требует миграции v8→v9, переделки всех экранов и объединения senses в одной SRS-карточке; для MVP дороже, чем даёт.
  - (B) UNIQUE-индекс по `term` с падением вставки — отклонено: пользователю нужно объяснение и выбор, а не исключение.
  - Молча разрешать дубли без диалога — отклонено: пользователь не понимает, почему в словаре две одинаковые строки.
- **Consequences:** одна sense — одна карточка SRS: `apple` (фрукт) и `apple` (компания) считаются в статистике отдельно, а mastery и `lapses` у них независимы. В словаре гомонимы стоят рядом (сортировка по `term`), различаются переводом и частью речи. Импорт старого снимка с дублями по-прежнему схлопывает их (`ExportPayloadCodec.decode` дедуплицирует по term) — это осознанная асимметрия: снимок переносит словарь, а не смыслы, и `BL-76` её уберёт.
- **Open questions:** объединение senses в одной SRS-карточке и перенос senses в export/import — BL-76; нужен ли выбор смысла при показе карточки урока.

### ADR-032: Challenge Streak
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Daily Challenge (ADR-030) даёт причину открыть приложение сегодня, но не даёт причины открыть его завтра: выполнил задание — и всё. Основная серия дней (ADR-015) считает любую активность, поэтому не различает «зашёл и полистал» и «выполнил задание». Нужен второй контур мотивации, привязанный именно к выполнению задания.
- **Decision:**
  - Отдельная таблица `challenge_streaks` (**schema v8 → v9**), строка одна — `CHECK (id = 1)`, как у `user_settings`.
  - Поля: `currentStreak`, `bestStreak`, `lastCompletedDateEpochDays` (nullable), `updatedAtUtc`. Истории дней в таблице нет: она выводима из `daily_challenges`.
  - Серия обновляется при выдаче награды (`ClaimDailyChallenge`) — то есть только за **выполненное и забранное** задание, а не за открытие экрана.
  - Пропуск дня не обнуляет счётчик в ноль, а начинает новую серию с 1: один выполненный челлендж — уже результат, и «0» обесценивал бы возвращение.
  - `bestStreak` только растёт и не сбрасывается никогда.
  - Шаг идемпотентен по дню (`lastCompletedDate == today` → без изменений и без записи), поэтому его можно безопасно повторить при сбое.
  - Серия обновляется **до** записи награды: если шаг упадёт, пользователь увидит ошибку и не получит XP без отмеченного дня; повтор ничего не задвоит.
  - Бейдж `Серия: N дней · Лучший: M` встроен в карточку задания (отдельный виджет не понадобился). Ошибка чтения серии не ломает карточку — бейдж просто не рисуется.
- **Alternatives considered:**
  - (A) Три поля в `UserSettings` + `CHECK` — отклонено: `UserSettings` стал бы частично игровым состоянием, а миграция всё равно нужна.
  - (B) Считать из `DailyStats` — отклонено: разные сущности, понадобился бы диапазон дат и полный проход, а «забран ли челлендж» в статистике не отражён.
  - Считать из `daily_challenges` на лету — отклонено: нужен `getRange`, который уже есть в BL-75-критерии, но `best` всё равно пришлось бы хранить (он переживает сброс текущей серии).
  - `current = 0` при пропуске — отклонено по смыслу: обнуление обесценивает одинокое возвращение.
- **Consequences:** два независимых счётчика: основная серия (активность) и серия челленджей (выполнение). Обе видны на главном, обе не мешают друг другу. Единственный источник истины по дню — `lastCompletedDate`: редактировать серию вручную из UI нельзя. Серия не входит в export/import и не очищается `ResetProgress` — это открытый вопрос ниже.
- **Open questions:** достижения за серию 7/30/100 — BL-77; очищать ли серию челленджей при `ResetProgress`; входит ли серия в export/import (сейчас нет — как и `frozen_days` до v2).

### ADR-033: Smart Review
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Weak Words (ADR-026) просто фильтрует `lapses > 0 || ease < 2.0` и сортирует по числу провалов. Проблема шире: слово может быть лёгким, но не виденным месяц (давность — главный враг памяти), или иметь просевший ease без единого провала. Фильтр «проваливал / не проваливал» не умеет ранжировать: он либо показывает слово, либо нет.
- **Decision:**
  - `SmartReviewItem` (VO): слово + прогресс + `priorityScore` + `reason` для UI.
  - Score = `lapses * 10 + daysSinceReview + (2.5 - ease) * 20`, где `daysSinceReview` считается от `lastReviewedAt`, а если ответов не было — от `firstSeenAt`. Давность учитывается только свыше 7 дней.
  - Веса выбраны так, что один провал (10) весит больше девяти дней давности (9), а просадка ease на 0.1 даёт 2 балла. Это делает `lapses` доминирующим фактором, но не отменяет остальные.
  - `reason` — первая сработавшая причина в порядке «трудное → давность», иначе «Низкий ease»: у просевшего ease своей причины нет, и называть его «трудным» было бы неправдой.
  - Сортировка по `priorityScore` desc, `maxItems = 20` — защита от бесконечной сессии (очередь строится из всей базы, а не из дневного лимита).
  - `mastered` исключается: выученное слово не нужно поднимать вручную. Слова без прогресса тоже не входят — для них есть SRS.
  - Отдельный `LessonMode.smart` в том же `LessonScreen`: различие снова сведено к источнику очереди и заголовку (как в ADR-026).
  - Use case только читает: ничего не пишет в БД, поэтому его можно звать на каждом открытии главной.
- **Alternatives considered:**
  - (A) ML-модель по истории ответов — отклонено: оверкилл для MVP, данных для обучения почти нет, а объяснить пользователю решение было бы нечем.
  - (B) Оставить только `lapses` — уже есть в Weak Words, не решает проблему давности.
  - (C) Учитывать `grade` из review log (last grade = again → boost) — отложено (BL-78): нужен join с `review_logs`, а use case тогда перестаёт быть чисто read-only по двум таблицам.
  - Считать score в виджете — отклонено: правила должны быть тестируемы без Flutter.
- **Consequences:** пользователь видит слова, важные именно сегодня, а не всё подряд. Две похожие кнопки на главной («Повторить сложные» и «Умное повторение») — осознанная цена: первая показывает всё проблемное, вторая — топ-20 по важности. Порог 7 дней и веса — эвристика; при жалобах на качество подбора менять здесь, а не в UI.
- **Open questions:** учитывать `grade` из review log — BL-78; нужен ли фильтр по уровню CEFR (сейчас нет); показывать ли `reason` на карточке урока, а не только в очереди.

### ADR-034: Custom categories
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Категории слов были жёстко зашиты в константу `wordCategories` (Бизнес, IT, Путешествия, Быт). Пользователь не может завести свою, а фильтр словаря и диалог добавления берут список из кода — расширить его без релиза невозможно.
- **Decision:**
  - Таблица `user_categories` (**schema v9 → v10**): `id` (autoIncrement), `name` (`UNIQUE`), `color_hex` (nullable), `created_at_utc`.
  - Миграция вставляет четыре базовые категории в порядке 1..4; по этому признаку они защищены от удаления (`isBuiltIn`).
  - `Word.category` **не меняется**: остаётся `text` nullable, без FK. Старые слова и снимки export/import работают без миграции.
  - `CreateUserCategory` проверяет пустое имя (`ArgumentError`) и дубль без учёта регистра (`StateError`); `UNIQUE` в БД — последняя линия обороны, а не основной механизм.
  - `CreateCategoryDialog` — имя, палитра из восьми цветов, валидация и сообщение при дубле.
  - `AddWordDialog` берёт список из `userCategoriesProvider`; последний пункт — «+ Создать категорию…» (сентинел `__create__`, потому что `null` уже занят значением «без категории»).
  - Фильтр словаря получает имена из того же провайдера, но с fallback на базовый список, пока БД читается: фильтр не должен исчезать при открытии экрана.
  - Профиль получает пункт «Управление категориями» (создание категории).
- **Alternatives considered:**
  - FK `words.category_id` → `user_categories.id` — отклонено: требует миграции данных и ломает обратную совместимость снимков; для одной строки без неё достаточно.
  - Хранить категории в `UserSettings` как JSON — отклонено: `UserSettings` стал бы частично словарём, а поиск по имени пришлось бы писать руками.
  - Разрешить удаление базовых категорий — отклонено: слова с ними остались бы без фильтра.
- **Consequences:** пользователь создаёт свои категории, старые слова продолжают работать. Дубль по имени ловится и в use case, и `UNIQUE`-индексом. Удаление категории **не** трогает слова с ней: они станут «без категории» только по имени, а строка категории исчезнет из фильтра — поэтому UI пока предупреждает, а не удаляет.
- **Open questions:** расширенный color picker (wheel) вместо восьми кружков — BL-80; удаление категории из словаря (иконка X на чипе) не реализовано — BL-80; нужен ли фильтр «без категории» отдельным чипом.

### ADR-035: Achievements
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Мотивация — критичный фактор retention, но одной серии дней мало: она отвечает на «зайти сегодня», а не на «расти месяцами». Нужны долгосрочные цели, которые видно всегда и которые не зависят от ежедневного темпа.
- **Decision:**
  - Девять достижений (`AchievementType`): серия 7/30/100, слов 100/500/1000, верных подряд 10/50, челленджей 7.
  - Таблица `achievements` (**schema v10 → v11**): `id` = `AchievementType.key`, `progress`, `unlockedAtUtc`, `lastUpdatedAtUtc`.
  - `CheckAchievements` пересчитывает метрики из существующих источников: серия — `ComputeStreak`, выученные слова — `WordStatus.mastered`, верные подряд — журнал ответов, челленджи — `ChallengeStreak`.
  - Вызывается после `RecordReview`; результат приходит в `ReviewOutcome.newlyUnlockedAchievements`, чтобы UI показал тост только за новые.
  - В `RecordReview` зависимость **опциональна** (`CheckAchievements?`): достижения вспомогательные, их отсутствие или сбой не должны менять исход ответа.
  - Полностью офлайн: никаких сетевых вызовов и никаких серверных достижений.
- **Alternatives considered:**
  - Хранить только счётчики в `UserSettings` — отклонено: девять порогов и моменты открытия в настройках сделали бы их свалкой.
  - Считать на лету без таблицы — отклонено: `unlockedAt` нужен для показа даты и не выводится из метрик.
  - Тост через `SnackBar` — отклонено: SnackBar перекрывает нижние кнопки урока; нужен Overlay.
- **Consequences:** пользователь видит долгосрочный прогресс и дату открытия. Метрика `perfect` считается по журналу ответов одним проходом — при десятках тысяч записей это станет заметно (BL-81). Расширено до 30 в Phase 26d (BL-82 Done).
- **Open questions:** расширить до 20–30 достижений — BL-81; тост в уроке не реализован (данные уже прокинуты через `ReviewOutcome`).

### ADR-036: Word Match (memory game)
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Нужна короткая игра на 2–3 минуты — пауза между серьёзными сессиями, когда полный урок начинать не хочется. Memory — проверенная механика (Duolingo, LingQ): правила понятны без обучения, а узнавание пары EN↔RU тренирует связь «слово — перевод» без SRS-нагрузки.
- **Decision:**
  - `MemoryCard` + `MemoryCardState` (`hidden` / `flipped` / `matched`) и `MemoryGame` (карточки, открытые id, ходы, флаг победы). Enum назван `MemoryCardState`, а не `CardState`: имя `CardState` уже занято VO расписания SM-2.
  - `GenerateMemoryGame` — случайные N пар (по умолчанию 8), инжектированный `Random`; при нехватке слов берётся сколько есть, пустой словарь даёт пустую партию (экран показывает «Добавьте слова»).
  - `FlipMemoryCard` — чистая функция: открыть карточку, проверить пару, отметить `matched`, посчитать ход. Отдельный `resetFlipped` закрывает несовпавшие.
  - UI держит задержку 800 мс перед сбросом и таймер отменяет в `dispose`: домен о времени не знает.
  - Сетка 4×4, 16 карточек; победа — диалог «Победа!» с числом ходов и кнопками «Заново» / «Выйти».
  - Полностью офлайн, схема БД не меняется (v11): рекорды не сохраняются.
- **Alternatives considered:**
  - 10 пар — отклонено: на телефоне 20 карточек мелкие, игра превращается в разглядывание.
  - Cross-word (пересечение слов) — отклонено: слишком сложно для 2-минутной паузы.
  - Хранить рекорды сразу — отложено (BL-84): нужна ещё одна таблица и решение по формату.
- **Consequences:** на главной теперь пять тренировок; игра не влияет на `DailyStats`, XP и SRS — это развлечение, а не учебная сессия (как Cloze, ADR-025).
- **Open questions:** адаптивное число пар по уровню CEFR — BL-83; рекорды (лучшее время/ходы) — BL-84.

### ADR-037: Typing Speed
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Все мини-игры проверяют узнавание (перевод → слово), подстановку (cloze) или слух (диктант), но ни одна не тренирует **воспроизведение с клавиатуры** — навык, который нужен в реальной переписке. Нужна короткая игра с измеримым результатом, чтобы был виден прогресс.
- **Decision:**
  - `TypingSession` (VO): 10 случайных слов, индекс, число верных; `next(wasCorrect:)` двигает сессию.
  - `GenerateTypingSession` — случайные слова, инжектированный `Random`, fallback при нехватке слов.
  - `SubmitTypingAnswer` — чистая функция: сравнение `trim` + нижний регистр, чтобы регистр и лишний пробел не считались ошибкой.
  - `SaveTypingRecord` — WPM = `верные * 60 / секунды`, точность = доля верных, очки = `wpm * accuracy / 100`. Сессия короче секунды считается секундой: иначе WPM был бы бесконечным.
  - Таблица `typing_records` (**schema v11 → v12**): каждая сессия — отдельная строка, поэтому виден топ-10 и лучший результат, а история не теряется.
  - Экран `/typing-speed`: перевод крупным шрифтом, ввод с клавиатуры, живой WPM раз в секунду (`Timer.periodic`), зелёный/красный SnackBar с правильным ответом, диалог итогов с «Ещё раз» / «Выйти».
  - Полностью офлайн; игра не влияет на `DailyStats`, XP и SRS — это тренировка, а не учебная сессия.
- **Alternatives considered:**
  - WPM по символам (`chars / 5 / минуты`) — отклонено: на коротких словах расходится с ощущением игрока, а сравнивать сессии между собой проще по словам.
  - Хранить только лучший результат — отклонено: пропадает история и топ-10.
  - Таймер на всё упражнение (60 с) — отложено (BL-85): это другой режим, а не замена.
- **Consequences:** шестая тренировка на главной, сетка переведена на три колонки. Рекорды копятся локально, без сети.
- **Open questions:** режим «60 секунд» — BL-85; показывать ли топ-10 в UI (репозиторий уже умеет).

### ADR-038: Phrasebook
- **Status:** Accepted
- **Date:** 2026-11-07
- **Context:** Словарь учит отдельным словам, но в поездке и переписке нужны готовые конструкции («Где выход на посадку?»). Заводить их словами нельзя: у фразы нет SM-2-прогресса и статуса, а `term` из нескольких слов сломал бы очередь дня и статистику.
- **Decision:**
  - Отдельная таблица `phrases` (**schema v12 → v13**): `phrase`, `translation`, `category`, `level`, `createdAtUtc`.
  - Контент — ассет `assets/seed/phrases_v1.json`, загружается лениво: `phrasesProvider` наполняет таблицу при первом открытии экрана (`PhraseSeedLoader` идемпотентен). Bootstrap не трогаем: разговорник не нужен для старта и не должен его задерживать.
  - Контракт `PhraseRepository` только на чтение (`getAll`, `getByCategory`, `count`, `insertMany`): пользователь контент не правит.
  - Экран `/phrasebook`: вкладки строятся из категорий в данных (новая тема в контенте = новая вкладка), поиск по фразе и переводу.
  - `tools/generate_phrases.dart` — dev-инструмент: генерирует фразы через DeepSeek в отдельный файл, ассеты автоматически не перезаписываются (машинный перевод требует ручной проверки).
  - Полностью офлайн; фразы не влияют на SRS, XP и статистику.
- **Alternatives considered:**
  - Хранить фразы в `words` с многословным `term` — отклонено: ломает очередь, дедупликацию и поиск.
  - Грузить фразы в bootstrap — отклонено: лишняя работа на старте ради экрана, который открывают редко.
  - Отдельный экран без вкладок — отклонено: тем становится много, список превращается в свалку.
- **Consequences:** седьмая тренировка на главной (сетка три колонки). Контент расширяется скриптом и ревью, без релиза приложения — только пересборкой ассета.
- **Open questions:** озвучка фраз через TTS; избранное и повторение фраз; связь фраз с уровнем пользователя (сейчас просто метка).

### ADR-039: Reading Mode
- **Status:** Accepted
- **Date:** 2026-11-12
- **Context:** Нужна механика погружения (implicit learning): короткие рассказы на уровне пользователя дают естественное повторение уже известных слов и контекст для новых. Карточки учат слова изолированно; связный текст показывает, как они живут в речи.
- **Decision:**
  - Сущность `Story` (id, title, text, translation, level: `CefrLevel`) и таблица `stories` (**schema v13 → v14**) — отдельно от `words` и `phrases`.
  - Ленивый `StorySeedLoader`: наполняет таблицу из `assets/seed/stories_v1.json` при первом открытии экрана, не при старте.
  - `ExtractUnknownWords`: очистка текста регекспом + сравнение со словарём; незнакомые слова добавляются в словарь с `translation: '?'` — пользователь редактирует вручную.
  - Экраны `/reading` (список с CEFR-фильтром A1–C1, дефолт — `preferredLevel`) и `/reading/:id` (текст, перевод по кнопке, диалог незнакомых слов).
  - Контент генерируется dev-скриптом `tools/generate_stories.dart` (DeepSeek) и сливается `tools/merge_stories.dart`; в APK попадает только проверенный `stories_v1.json`.
- **Alternatives considered:**
  - (A) Вставить рассказы в `words` (term = весь текст) — отклонено: сломает SM-2, дубли и mastery.
  - (B) Генерировать рассказы на лету через AI — отклонено: оффлайн-требование учебного цикла.
- **Consequences:**
  - Восьмая карточка на главной («Чтение»); чтение не влияет на SRS, XP и статистику.
  - Демо-рассказы в seed: 4, плюс 30 сгенерированных через tools/generate_stories.dart (итого 34: A1×11, A2×12, B1×11). Уровни добавлены вручную после ревью. Пользователь расширяет через generate_stories.dart + merge_stories.dart.
  - Добавленные незнакомые слова попадают в очередь дня как новые (уровень рассказа).
- **Open questions:** озвучка рассказа через TTS (BL-87).

### ADR-041: Chat with AI bot
- **Status:** Accepted
- **Date:** 2026-11-13
- **Context:** Нужен интерактивный помощник для вопросов про английский. Приложение ходит через прокси (ADR-019), ключ модели живёт на сервере. История сообщений — локально (Drift), в облако не синхронизируется.
- **Decision:**
  - Таблица `chat_messages` (**schema v14 → v15**): `id` autoIncrement, `role` ('user' | 'assistant'), `content`, `createdAtUtc`; индекс `idx_chat_messages_created` по `createdAtUtc`.
  - `SendChatMessage` (domain): сохраняет сообщение пользователя, берёт последние 10 сообщений (включая новое) как контекст, отправляет через доменный контракт `ChatGenerator`, сохраняет ответ. Пустое сообщение — `ArgumentError`.
  - `AiClient.sendChat` (data) реализует `ChatGenerator` (паттерн ADR-019): POST `{"type":"chat","messages":[...],"word":level}` на прокси, таймаут 30 с, ответ `{"message":...}`, `AiException` при ошибке.
  - UI: `ChatScreen` (`/chat`, slide-up) + FAB «Помощник» на Home + ListTile в Profile. Приветствие — заглушка UI, в БД не сохраняется. Очистка истории — с подтверждением.
  - Уровень пользователя (`preferredLevel.label`) передаётся в поле `word` для правильного тона ответа.
  - История хранится локально и НЕ синхронизируется в облако (приватность); при ошибке AI сообщение пользователя остаётся в истории.
- **Alternatives considered:**
  - (A) Отдельный сервис (ChatGPT API) — отклонено: два провайдера, второй ключ и второй прокси.
  - (B) Локальная модель — отклонено: качество и размер приложения.
- **Consequences:** +1 таблица. Токены DeepSeek тратятся на чат (~$0.0002/обмен). Лимит 10 сообщений — экономия токенов. Содержимое переписки уходит на прокси только по явной отправке; privacy policy обновлена.
- **Open questions:** rate limiting (BL-89), оффлайн-кэш ответов (BL-90).

### ADR-042: Error Helper
- **Status:** Accepted
- **Date:** 2026-11-13
- **Context:** Пользователь ошибается в игре, но не понимает почему. Нужна контекстная помощь через AI, не блокирующая игру.
- **Decision:**
  - `ErrorExplainer` — доменный контракт объяснения ошибки (паттерн ADR-019).
  - `AiClient.explain` через прокси: POST `{"type":"explain_error","word":context}` → `{"explanation":...}`, таймаут 30 с, `AiException` при ошибке.
  - `ExplainError` (domain) добавляет уровень пользователя в контекст для тона объяснения.
  - `ErrorHelperButton` — переиспользуемый виджет: иконка робота, loading, нижний лист с объяснением и кнопкой «Понятно».
  - Показ в 5 играх: Cloze, Error Hunter, Scramble, Listening, Typing.
  - Иконка только после неверного ответа; игра не блокируется. В Cloze/Scramble/Listening SnackBar «Неверно» заменён persistent-карточкой (SnackBar исчезает, а объяснение нужно позже); в Error Hunter карточка живёт в листе вариантов, в Typing — до следующего ответа без паузы заезда.
- **Alternatives considered:**
  - (A) Отдельный экран — отклонено: лишний клик.
  - (B) Напоминание в начале игры — отклонено: отвлекает.
- **Consequences:** +1 AI-тип в прокси (уже готов), новой таблицы нет. Токены ~$0.0003 на объяснение. По явному тапу на прокси уходят предложение/слово, ответ пользователя и правильный ответ; до тапа ничего не отправляется. Privacy Policy обновлена (EN + RU).
- **Open questions:** rate limit (BL-92).

---

### ADR-043: Localization strategy
- **Status:** Accepted
- **Date:** 2026-11-14
- **Context:** Интерфейс только на русском; англоязычный пользователь не может пользоваться приложением. Полноценный l10n (`flutter_localizations` + ARB + `intl`) тянет кодоген и новые зависимости ради ~200 строк. Учебный контент уже на английском и в переводе не нуждается.
- **Decision:**
  - `AppLanguage` (ru/en) — enum в domain; поле `UserSettings.language` хранится в БД (**schema v17**, дефолт 'ru') и в export-снимке (**v6**; v1–v5 читаются с ru).
  - Строки — класс `S` (`lib/core/localization/strings.dart`): ключ → {ru, en}; неизвестный ключ возвращается как есть (fallback для отладки). Новых зависимостей нет.
  - Язык UI — `languageProvider` (FutureProvider); переключатель в AppBar главной (`PopupMenuButton` слева от шестерёнки), сохранение в настройки + инвалидация кэшей строк.
  - Локализованы: главная, профиль, настройки, словарь, урок и их виджеты/диалоги (streak, daily goal, challenge, analytics, word card, error helper, session summary, achievement toast, add word, export/import, create category).
  - Метки доменных VO (`AchievementType`, `DailyChallengeType`) переводятся через `S` по ключу; сами VO не меняются. Контент (слова/фразы/рассказы) не переводится.
- **Alternatives considered:**
  - `flutter_localizations` + ARB + `intl` — отклонено для MVP: кодоген, новые зависимости и отдельный build-step ради плоской карты «ключ → строка».
  - Хранить язык отдельно от настроек — отклонено: язык — пользовательская настройка, место рядом с остальными и в export.
- **Consequences:** новая строка требует перевода на оба языка (полнота проверяется тестами `strings_test`). Переход на ARB в будущем возможен: ключи уже отделены от UI. Экраны игр, чата, онбординга, чтения и достижений локализованы в Phase 31 (BL-94 Done).
- CEFR labels (label/description) не локализуются — это стандарт: `CefrLevel.description` остаётся английским при любом языке UI.
- **Open questions:** — (Accepted по решению владельца в Phase 33; BL-94 закрыт).

### ADR-044: User profile customization
- **Status:** Accepted
- **Date:** 2026-11-14
- **Context:** Пользователь хочет персонализировать профиль: загружать свой аватар и менять никнейм (фидбек: «рядом с именем в профиле кнопка Карандаш»). Аватар — приватные данные; облако в приложении opt-in, учебный цикл офлайновый.
- **Decision:**
  - `nickname` и `avatarPath` — nullable-поля `UserSettings` (**schema v18**, миграция с PRAGMA-guard). Ник по умолчанию null, в UI fallback «Learner»; `copyWith` очищает оба поля явным null (sentinel, паттерн `Word.copyWith`) — иначе «Удалить фото» не обнулит путь.
  - `image_picker` — выбор фото из галереи; `AvatarStorage` (`lib/core/avatar/avatar_storage.dart`) копирует файл в `appDocuments/avatars/{timestamp}.jpg`, в БД хранится только путь. Старый файл удаляется после успешной замены; отсутствующий файл (например, после импорта снимка) даёт fallback-иконку, а не ошибку.
  - В export/import (**снимок v7**) сохраняются `nickname` и `avatarPath` (путь), но не сам файл: файлы не переносятся между устройствами.
  - UI профиля: карандаш на аватаре → лист «Галерея / Удалить фото (если есть) / Отмена»; карандаш у ника → диалог TextField (max 30 символов, пустая строка очищает ник).
- **Alternatives considered:**
  - (A) Аватар в облаке (Supabase Storage) — отклонено: облако opt-in, аватар должен работать офлайн; синхронизация — BL-97.
  - (B) Хранить изображение в БД (BLOB) — отклонено: раздувает базу и export-снимок.
- **Consequences:** +2 зависимости: `image_picker`, `path_provider` (для appDocuments). +2 колонки `user_settings`. Файлы аватаров не попадают в бэкап: после импорта путь может указывать на несуществующий файл — UI показывает иконку.
- **Open questions:** облачная синхронизация аватара (BL-97).

### ADR-045: Seed content versioning and reseed on upgrade
- **Status:** Proposed
- **Date:** 2026-11-18
- **Context:** Seed загружался только в пустую БД (`loadIfEmpty`): на устройствах с уже засеянной базой новый APK с обновлённым контентом (категории Phase 39b, новые слова) не доезжал до таблицы `words` — фильтры категорий в словаре были пусты. Нужен механизм доставки seed-обновлений существующим установкам без потери пользовательских слов и прогресса SRS.
- **Decision:**
  - Таблица `app_meta` (key/value, **schema v22**) — внутренние метаданные устройства; не экспортируется и не синхронизируется.
  - `JsonSeedLoader.syncSeed()` (переименован из `loadIfEmpty`): быстрый путь — БД не пуста и `seed_version` в `app_meta` совпадает с текущей (`_seedVersion = '2'`) → 0, JSON не читается. Пустая БД → `insertMany`; устаревшая → `upsertMany` по id в одной транзакции. Версия пишется только после успеха: падение повторяется при следующем старте (best-effort bootstrap).
  - Reseed трогает только seed-статьи: батч содержит id из JSON, пользовательские слова (id вне батча) и `word_progress` не изменяются; id стабильны → FK и история SRS сохраняются. Слова, удалённые из seed, остаются в БД (защита прогресса).
  - `WordRepository.upsertMany` — батч `insertOnConflictUpdate`; `AppMetaRepository` — доменный контракт + Drift-реализация.
  - При изменении seed-файла `_seedVersion` поднимается вручную.
- **Alternatives considered:**
  - (A) Reseed при каждом старте — отклонено: воскрешает удалённые пользователем seed-слова, лишняя работа.
  - (B) Эвристика «в БД нет категорий → reseed» — отклонено: неявно и не работает для будущих обновлений.
  - (C) shared_preferences для версии — отклонено: новая зависимость, метаданные место в БД.
- **Consequences:** +1 таблица (v22, миграция протестирована), разовый upsert 7415 слов при первом старте после обновления (~0.5–2 с в bootstrap). Пользовательское слово с тем же term, что и новое seed-слово, станет гомонимом (ADR-031 это допускает).
- **Open questions:** нет.

### ADR-046: Chat sessions (history drawer)
- **Status:** Proposed
- **Date:** 2026-11-19
- **Context:** Единая история чата (ADR-041) не масштабируется: все сообщения в одной куче, нельзя начать новый диалог не теряя старый, нельзя вернуться к прошлому разговору. Запрос владельца — история чатов в стиле DeepSeek: группировка по времени, закрепление, переименование, удаление. Заодно фикс аватара пользователя в пузырях (была заглушка `Icons.person`).
- **Decision:**
  - Таблица `chat_sessions` (**schema v22 → v23**): `id` autoIncrement, `title`, `is_pinned` (DEFAULT 0), `created_at_utc`, `updated_at_utc` (INTEGER ms UTC — конвенция проекта). В `chat_messages` — `session_id` (FK → `chat_sessions.id`, ON DELETE CASCADE) + индекс `idx_chat_messages_session`.
  - Миграция v23: `m.createTable(chatSessions)` (идемпотентен, `CREATE TABLE IF NOT EXISTS`); если `chat_messages` существует без `session_id` — raw `ALTER TABLE ADD COLUMN session_id INTEGER REFERENCES …` (nullable: SQLite запрещает NOT NULL без DEFAULT на непустой таблице) + backfill. При непустой истории создаётся дефолтная сессия: title — первые 30 символов первого user-сообщения (`ChatSession.titleFromMessage`), createdAt/updatedAt — min/max времени сообщений. Пустая история — дефолтная сессия не создаётся. PRAGMA-guard по паттерну v16–v18.
  - `ChatSession` (domain, @immutable, ручная equality, runtime UTC-валидация), `ChatSessionRepository`: `getAll` (закреплённые первые, затем updatedAt по убыванию), `getMostRecent`, `create`, `delete`, `rename`, `togglePin`, `touch`. Rename и pin не меняют updatedAt — список не пересортировывается.
  - `ChatMessage.sessionId` — обязательное поле (ломающее изменение контракта). `ChatRepository`: +`getBySession`, `getLastN(n, sessionId:)`, `clear(sessionId)`; `getAll()` остаётся глобальным — `CheckAchievements` считает сообщения всех сессий (chat_10/50/100).
  - `SendChatMessage.call(text, {sessionId})`: null — автосоздание сессии с автозаголовком (30 символов); `touch` после каждого сохранённого сообщения; контекст AI — последние 10 сообщений только активной сессии. Ответ несёт `sessionId` диалога экрану.
  - UI: `ChatHistoryDrawer` в `ChatScreen` (гамбургер AppBar): «Новый чат», группы Закреплённые/Сегодня/Вчера/Последние 7 дней/Старые (локальная TZ, `ChatSessionGroup` + `LocalDate`), long-press и «три точки» → bottom sheet (Переименовать/Закрепить/Удалить с подтверждением). При открытии экрана восстанавливается последняя сессия (`getMostRecent`); `initialContext` от карточки слова начинает новый чат. Удаление активной сессии сбрасывает экран в новый чат. «Новый чат» — пустое состояние: сессия создаётся при первой отправке, пустые сессии в БД не хранятся. Меню «Очистить историю» чистит только активную сессию.
  - Phase 43 (полировка): скругление плиток radius 12 (`ListTile.shape` → `InkWell.customBorder`, цвет выделения клиппится по форме; `clipBehavior` у ListTile отсутствует в Flutter 3.47.9); multi-select по long-press вместо bottom sheet (лист действий — только по «трём точкам»): хедер «Выбрано: N» + отмена + корзина, тап переключает выделение (check_circle/radio_button_unchecked), bulk-удаление с подтверждением и плюрализацией, «Новый чат» скрыт в режиме выбора; удаление активной сессии в наборе → новый чат. Bulk-закрепление отложено.
  - Phase 44 (фиксы UI + ребрендинг): SafeArea вынесен наружу Drawer — панель целиком ниже системного статус-бара (внутренний SafeArea отступал только контент); явный вход в multi-select — иконка checklist в хедере (пустой набор, корзина после первого выделения); AppBar ChatScreen без аватара бота (Hero-полёт с главной прекращён — нет принимающего Hero; маскот остаётся в пузырях и приветствии). Бот переименован в «Маффин»/«Muffin» (продуктовое решение владельца): ключи assistant, explain, helper.ask, aiHelper.title, chat.greeting (приветствие представляется); все строки через S.
  - Phase 47 (выравнивание): contentPadding плитки `EdgeInsets.only(left: 16, top: 4, right: 4, bottom: 4)`, trailing-меню — `VisualDensity.compact`; иконка режима выбора в `SizedBox.square(40)` + Center — одинаковое выравнивание в обоих режимах, меню прижато к правому краю скругления.
  - Аватар пользователя: `UserAvatar` — файл профиля (`settingsProvider` + `AvatarStorage`, ADR-044), иначе инициалы никнейма (первые буквы до 2 слов), иначе `Icons.person`.
  - При ошибке AI в новом чате экран подхватывает созданную сессию через `getMostRecent`: следующая отправка не создаёт дубль диалога.
  - Сессии и сообщения не синхронизируются в облако и не входят в export-снимок (приватность, ADR-041).
- **Alternatives considered:**
  - (A) NOT NULL колонка через пересоздание таблицы (12-step procedure) — отклонено: избыточно для аддитивной миграции, риск для данных.
  - (B) Пустая сессия в БД по кнопке «Новый чат» — отклонено: засоряет список пустыми диалогами.
  - (C) Всегда открывать пустой чат — отклонено владельцем: восстановление последнего диалога (DeepSeek-style).
- **Consequences:** +1 таблица, +1 колонка, +1 индекс. На мигрированной БД `session_id` формально nullable (ограничение SQLite ALTER), но NULL невозможен: backfill всех строк + все insert передают sessionId. Роутер не меняется: выбор сессии — состояние экрана.
- **Open questions:** персистентность активной сессии между навигациями (сейчас — последняя по updatedAt).

### ADR-047: Markdown rendering of assistant responses
- **Status:** Proposed
- **Date:** 2026-11-19
- **Context:** Ответы ассистента приходят от DeepSeek в Markdown (жирный, списки, блоки кода, таблицы), но выводились сплошным `Text` — сырые звёзды и бэктики. Нужен рендеринг как в DeepSeek.
- **Decision:**
  - Пакет `flutter_markdown_plus ^1.0.12` (поддерживаемый форк flutter_markdown; проверено по pub.dev API: sdk ^3.4.0, flutter >=3.27.1 — совместим с Flutter 3.47.9 / Dart 3.13.7). Лёгкое дерево: +только `markdown 7.3.1` (meta/path уже в проекте).
  - `AssistantMarkdown` (presentation/widgets): `MarkdownBody` + `MarkdownStyleSheet` из темы — текст `onSurface`, блоки кода `surfaceContainerHighest` + radius 12 + рамка `outlineVariant` (пузырь того же цвета — рамка отделяет блок), `listIndent` 24, `blockSpacing` 8, таблицы с рамкой `outlineVariant`, inline-код monospace.
  - `_MessageBubble`: user — обычный `Text` (`onPrimary`), assistant — `AssistantMarkdown`. Приветствие-заглушка не меняется (это не ответ ИИ).
  - Длинные строки кода: горизонтальный `SingleChildScrollView` внутри блока (builder пакета) — без переполнения пузыря (под тестом).
  - Ссылки инертны: `onTapLink` не задан — пакет не открывает URL сам (url_launcher не подключён); открытие ссылок потребовало бы новой зависимости и вне scope задачи.
  - GitHub Flavored Markdown (дефолтный extensionSet пакета): таблицы, зачёркивание, task-листы.
  - Phase 46: системный промт «Всегда форматируй свои ответы с помощью Markdown…» — именованная константа в `AiClient` (транспортная деталь провайдера, домен о ней не знает), передаётся первым сообщением (`role: system`) в каждом запросе чата; в БД не сохраняется и в лимит 10 сообщений контекста не входит. Код Cloudflare Worker вне репозитория: предполагается проброс messages как есть (контракт ADR-041, DeepSeek поддерживает system); если Worker подменяет system — правка на стороне владельца.
  - Phase 47 (полировка цветов): strong — `primary` + `FontWeight.w600` (мягкий брендовый акцент вместо «токсичного» bold); фон блоков и inline-кода — `surfaceContainerLow` (отличим от пузыря `surfaceContainerHighest` в обеих темах, без альфа-смешивания), скругление 12 и рамка `outlineVariant` сохранены; текст кода — `onSurface`.
  - Phase 48: strong — мягкий фиолетовый по brightness темы (dark `0xFFD0BCFF`, light `0xFF6750A4`), `FontWeight.w600` сохранён: зелёный primary сливался с пузырём, фиксированный светлый фиолетовый был бы нечитаем в светлой теме. Приветствие Маффина — краткое с 🍏 (RU/EN). Унификация AI-иконок: все `Icons.smart_toy` (кнопка и лист Error Helper, кнопка/слово/лист AI Word Helper, ListTile «Маффин» в профиле) заменены на `CircleAvatar(radius: 12, AssetImage(aiAvatarAsset))` с ключами для тестов; в InkWell слова радиус = `iconSize / 2`. `Icons.auto_awesome` челленджа и Smart Review — не AI, оставлены; словарь и FAB уже с маскотом (Phase 41).
- **Alternatives considered:**
  - (A) `gpt_markdown 1.4.1` — первая рекомендация владельца, совместим (sdk >=3.12, flutter >=3.44), но тянет flutter_svg/LaTeX/highlight/material_ui — избыточный вес для базового Markdown; владелец выбрал лёгкий вариант.
  - (B) Рендеринг в domain/data — отклонено: отображение — ответственность presentation.
- **Consequences:** +2 зависимости (flutter_markdown_plus, markdown), небольшой рост APK. Markdown в пользовательских сообщениях не рендерится (осознанно). Листы Error Hunter и word helper остаются обычным Text (вне scope).
- **Open questions:** открытие ссылок (url_launcher) — отдельная задача при необходимости.

### ADR-048: Confirmed word add with learning status
- **Status:** Proposed
- **Date:** 2026-11-20
- **Context:** Слова из игр и ИИ-помощника добавлялись в словарь мгновенно по одному тапу и без прогресса — попадали в раздел «Новое», засоряя словарь (фидбек пользователя). Нужен шаг подтверждения и правильный начальный статус.
- **Decision:**
  - Кнопка AI-потока переименована: «Разобрать слово»/«Parse word» (ключ `aiHelper.add`). Массовое добавление сохраняет «Добавить в словарь»/«Add to dictionary» через отдельный ключ `bulk.addToDictionary` (cloze bulk-кнопка, `bulk_dictionary_sheet`) — другая семантика, общий ключ разделён.
  - Тап «+» в листе перевода открывает шторку подтверждения `_ConfirmAddWordSheet` (ai_word_helper.dart): слово крупно, транскрипция, часть речи (chip), перевод, AI-пример в блоке; FAB «+» (`confirm-add-word`, tooltip `aiHelper.confirmAdd`) и «Отмена» (`confirm-add-cancel`) / свайп. До подтверждения записи в БД нет.
  - Подтверждение: `WordRepository.upsert` + `UpdateWordStatus(WordId, learning)` (ADR-004: статус в WordProgress, use case Phase 39e) — слово не попадает в «Новое». Лист перевода остаётся открытым, кнопка обновляется через `findByTerm` и становится «удалить», SnackBar «Слово добавлено в «Изучаю»» / 'Word added to "Learning"' (`dictionary.addedToLearning`).
  - Ошибка сохранения: logger.warn + SnackBar `wordSaveFailed`, шторка остаётся открытой (можно повторить).
  - Ручной `AddWordDialog` (FAB словаря) и массовое добавление не меняются; `error_helper_button` слова не добавляет — не тронут.
- **Alternatives considered:**
  - (A) Мгновенное добавление + SnackBar с «Отменить» — отклонено: пользователь хочет явный шаг подтверждения с разбором слова.
  - (B) Статус newWord при добавлении — отклонено: слово из игры/ИИ уже изучается, «Новое» — для непросмотренных.
- **Consequences:** +1 тап до добавления (осознанность вместо мусора), без изменений схемы БД и зависимостей. Две шторки: confirmation поверх листа перевода.
- **Open questions:** нет.
- **Phase 50 (фиксы критических багов реального UX):**
  - Баг 1 (старый текст кнопки): AI-поток уже использовал «Разобрать слово» (Phase 49); пользователь видел bulk-кнопку Cloze «Добавить в словарь» — она переведена на `S.addToDictionary` («Разобрать слово»), унификация всех входов разбора в играх. Tooltip'ы действий добавления (bulk-лист, FAB подтверждения) остаются «Добавить в словарь».
  - Баг 2 (корзина вместо плюса): слова игр — seed и уже есть в словаре, `findByTerm` находил их и показывал только корзину. Теперь у существующего слова оба действия: «+» (tooltip `S.addToLearning`, переиспользован ключ Phase 39e) и корзина. Подтверждение для существующего слова делает только `UpdateWordStatus(existing.id, learning)` — без upsert (seed-данные не перезаписываются, дубликат не создаётся); mastered → learning допустим (явное действие).
  - Баг 3 (слово не во вкладке «Изучаю»): фильтр вкладки и invalidate были корректны; причина — активные фильтры словаря (поиск/уровень/категория применяются по AND в `dictionaryEntriesProvider` до вкладки): новое слово с `level = preferredLevel` и `category = null` отфильтровывалось. После успешного добавления фильтры сбрасываются (поиск '', уровень null, категория all) + invalidate — слово гарантированно видно.
  - Интеграционный тест `test/integration/word_add_flow_test.dart`: реальная in-memory БД + реальные Drift-репозитории + реальный UpdateWordStatus + реальный dictionaryEntriesProvider (фейк только переводчик): новое слово с активными фильтрами → «+» → вкладка «Изучаю»; seed-слово mastered → обе кнопки → «+» → learning без дубликата → вкладка «Изучаю».
  - Наблюдение (вне scope): bulk-лист массового добавления имеет ту же проблему «только корзина для существующих» — не менялся.

### ADR-049: Word parse UX — single sheet, status-driven action, POS glossary
- **Status:** Proposed
- **Date:** 2026-11-20
- **Context:** После Phase 49/50 разбор слова открывал две шторки (перевод + подтверждение), у существующих слов показывались две кнопки; пример приходил на одном языке, часть речи была простым текстом без пояснения. Фидбек: один вход, одна кнопка, визуальная иерархия, пример EN/RU, пояснения частей речи глобально.
- **Decision:**
  - Единая шторка разбора `_WordTranslationSheet`: слово 30px bold → транскрипция bodySmall серым → `PartOfSpeechChip` → перевод отдельным блоком (surfaceContainerHighest, w600) → пример блоком surfaceContainerLow («EN: …» bodyMedium + «RU: …» bodySmall серым при наличии) → ровно одна кнопка действия внизу (`FloatingActionButton.extended`). `_ConfirmAddWordSheet` удалён — второй шторки нет.
  - Кнопка `_WordActionButton` — по статусу прогресса (ADR-004): не learning → «+» («Добавить в изучение»): upsert если новое + `UpdateWordStatus(learning)` + сброс фильтров словаря (Phase 50) + SnackBar «Слово добавлено в «Изучаю»»; learning → корзина («Удалить из изучения»): `progress.deleteByWordId` (слово остаётся в словаре как «Новое», кастомные не удаляются) + SnackBar «Слово убрано из «Изучаю»». Двух кнопок одновременно не бывает; состояние перечитывается после каждого действия.
  - `WordTranslation.exampleRu` (nullable): `AiClient.translate` парсит поле `exampleRu` ответа прокси; `example` — EN-пример. Не кэшируется в `word_translations` (без миграции схемы): при cache-hit RU-пример отсутствует. Промпт Worker («Всегда возвращай пример на английском и его перевод на русский») обновляется на стороне владельца.
  - Seed: `exampleSentence` только EN (SEED_FORMAT), RU-перевода нет — WordListItem показывает «EN: …» в SnackBar по тапу; RU-строка только при наличии данных. Персист RU-примера (схема v24 + export) отложен отдельной задачей.
  - `PartOfSpeechChip` + `PartOfSpeechGlossary` (`lib/core/grammar/`, чистый Dart): 10 частей речи (noun…numeral), EN/RU названия, определения (1–2 предложения), примеры слов; тап → bottom sheet с пояснением на языке приложения; неизвестная POS → обычный Chip без тапа. Заменяет текст части речи в `_WordTranslationSheet` и WordListItem (meta-строка → Row: IPA + чип с отступами).
  - Reading: шторки разбора слова нет (inline-перевод рассказа) — правила не применялись.
- **Alternatives considered:**
  - (A) Сохранить шторку подтверждения — отклонено: два окна путают пользователя (фидбек).
  - (B) Персист RU-примера (схема v24 + export-изменения) — отложено: отдельная задача.
  - (C) Пояснения POS через ключи S — отклонено: глоссарий — данные (core/grammar), не UI-строки.
- **Consequences:** одна шторка, одна кнопка; SnackBar временно перекрывает низ шторки (стандартное поведение Material, автозакрытие 4 с). Без изменений схемы БД и зависимостей.
- **Open questions:** персист RU-примера (схема v24) — отдельная задача.

### ADR-050: Economy foundation — coins wallet, inventory, shop catalog, rewards
- **Status:** Proposed
- **Date:** 2026-12-08
- **Context:** Приложению нужна внутриигровая валюта («Монеты»/Coins) и магазин кастомизации (рамки аватара, темы, шрифты, цвета текста). Phase 57a закладывает фундамент: схема БД, доменные контракты, начисление за учебные события и отображение баланса. Витрина магазина, покупка и экипировка — следующая фаза (57b).
- **Decision:**
  - **Схема v23 → v24** (две таблицы, 21 таблица всего): `user_wallet` — синглтон `CHECK (id = 1)` (паттерн `user_settings`), `coins INTEGER DEFAULT 0` + `CHECK (coins >= 0)`; `user_inventory` — `itemId` TEXT PK (ключ из `ShopCatalog`), `isEquipped` BOOL DEFAULT false, `purchasedAtUtc` INTEGER (мс UTC — правило проекта «время в БД только UTC», вместо DateTime-колонки). Миграция `from < 24`: createTable обеих + `INSERT OR IGNORE` кошелька (id 1, coins 50). `onCreate` тоже создаёт кошелёк с 50 монетами. Стартовый бонус 50 получают и новые, и существующие пользователи (кошелёк создаётся впервые). OR IGNORE — идемпотентность: тесты миграций воссоздают старые схемы из текущей, строка может уже существовать.
  - **Домен:** `ShopItemType` (avatarFrame/appTheme/font/textColor), `ShopItem` VO (@immutable, const, assert на непустые поля и price > 0, ручная equality), `ShopCatalog` — статический реестр из 11 товаров (3 рамки 40/60/100, 3 темы 150, 2 шрифта 120, 3 цвета текста 50; data — hex-цвет или имя шрифта). Имена товаров — продуктовые названия на английском; локализация имён — вопрос витрины 57b. `WalletRepository` (getCoins/watchCoins/addCoins), `AwardCoins(amount, reason)` — ArgumentError при amount ≤ 0 или пустом reason; reason валидируется, но не персистится (аудит начислений — отдельная задача).
  - **Данные:** `DriftWalletRepository` — addCoins атомарным `UPDATE coins = coins + ?` с `updates: {userWallet}` (без updates drift не уведомляет watch-потоки); watchCoins — `watchSingleOrNull().map(coins ?? 0)`.
  - **Начисления (интеграция на экранах, не в Use Cases игр):** +1 за верный ответ в Cloze (`cloze_correct`), Scramble (`scramble_correct`), Typing Speed (`typing_correct`); +5 за завершение SRS-сессии в уроке (`srs_session_complete`, один раз за сессию экрана — guard `_sessionRewarded`). Начисление fire-and-forget (`unawaited`) в try/catch: сбой кошелька логируется и не ломает игру/урок (паттерн опциональных достижений ADR-035). Суммы и причины — именованные константы экранов.
  - **DI:** `walletRepositoryProvider`, `awardCoinsProvider`, `userWalletProvider` (`StreamProvider<int>` — реактивный баланс без ручного invalidate).
  - **UI:** бейдж монет в шапке профиля (`_CoinsBadge`: Icons.monetization_on amber + баланс, surfaceContainerHighest, radius 20, Tooltip «Монеты»); кнопка «Магазин» (Card/ListTile, key `profile-shop-button`) → маршрут `/shop` → `ShopScreen`-заглушка (иконка storefront + «Магазин скоро откроется — копите монеты!»). Ключи S: `shop`, `shop.comingSoon`, `shop.coins` (ru/en).
  - **Инвентарь без репозитория:** таблица создаётся заранее, чтобы схема не менялась дважды; CRUD инвентаря и списание монет — 57b.
- **Alternatives considered:**
  - (A) Начисление внутри Use Cases игр (SubmitTypingAnswer/RecordReview) — отклонено: изменило бы доменные контракты и все фейки ради вспомогательной механики; экраны завершения уже владеют моментом «верно/финиш».
  - (B) Хранение баланса в `user_settings` — отклонено: настройки синхронизируются/экспортируются, кошелёк — отдельная сущность со своей жизненной циклом; смешение усложнило бы export/import.
  - (C) DateTime-колонка Drift для purchasedAt — отклонено: правило проекта — целые мс UTC во всех таблицах (ADR-002).
  - (D) Отдельная таблица аудита начислений — отложено: reason передаётся, но не персистится; аудит — отдельная задача.
- **Consequences:** схема v24 (21 таблица); кошелёк не входит в ExportPayload (v7 не меняется) и не синхронизируется с облаком; ResetProgress не трогает кошелёк и инвентарь (экономика не учебный прогресс). Слот v24, упомянутый в ADR-049 для персиста RU-примеров, занят экономикой по задаче владельца — RU-примеры получат v25.
- **Open questions:** экспорт/импорт и облачная синхронизация кошелька; аудит начислений (reason); применение купленных тем/шрифтов/цветов (57b); локализация имён товаров.

### ADR-051: Shop storefront — inventory repository, purchase flow, equip
- **Status:** Proposed
- **Date:** 2026-12-08
- **Context:** Фундамент экономики готов (57a, ADR-050): кошелёк, инвентарь, каталог, начисления. Нужна витрина магазина в профиле: просмотр товаров по типам, покупка за монеты, экипировка (один активный предмет на тип).
- **Decision:**
  - `InventoryRepository`: `getAllPurchased`/`purchase`/`equip`/`getEquipped(type)` + `watchAllPurchased`/`watchEquipped` для StreamProvider. Тип предмета не хранится в БД — выводится из `ShopCatalog` по `itemId`. `equip` — транзакция «снять isEquipped со всех предметов того же типа → установить на выбранный»; экипировка некупленного или неизвестного предмета — ArgumentError. `purchase` пишет `purchasedAtUtc` из внедрённых часов.
  - `WalletRepository.trySpendCoins(amount)` — атомарный условный `UPDATE coins = coins - ? WHERE id = 1 AND coins >= ?`: проверка и списание одним запросом, параллельные покупки не уводят баланс в минус; false при нехватке (баланс не меняется). CHECK (coins >= 0) остаётся страховкой.
  - `PurchaseShopItem(itemId)` → `PurchaseResult` (success/alreadyOwned/insufficientFunds): бизнес-отказы — значения, не исключения. Порядок: каталог (ArgumentError вне каталога) → владение → предпроверка баланса → trySpendCoins → inventory.purchase. При сбое записи инвентаря после списания — компенсация `addCoins(price)` и rethrow: транзакция поверх двух репозиториев на уровне домена недоступна (домен не знает о Drift).
  - Провайдеры: `inventoryRepositoryProvider`, `purchaseShopItemProvider`, `inventoryProvider` (`StreamProvider<List<String>>`), `equippedItemsProvider` (`StreamProvider<Map<ShopItemType, String>>`).
  - `ShopScreen`: бейдж баланса (surfaceContainerHighest, монета, число), TabBar ×4 («Рамки»/«Темы»/«Шрифты»/«Цвет текста»), GridView `maxCrossAxisExtent: 220` (2 колонки на телефоне, больше на широких экранах), aspect 0.8. Карточка: иконка типа (crop_square/palette/text_fields/format_color_text), имя, цена с монетой; состояния: «Купить» (зелёная FilledButton) / disabled + «Не хватает N» / «Применить» (OutlinedButton) / «Активно» (галочка, disabled); надетый предмет — рамка `AppColors.accentPurple`. SnackBar: «Куплено!»/«Уже куплено»/«Недостаточно монет»/«Применено». Витрина обновляется потоками drift без ручного invalidate (invalidate StreamProvider дал бы flicker loading-состояния).
  - Ключи S +12 (вкладки, кнопки, подписи, SnackBar); мёртвый `shopComingSoon` удалён.
- **Alternatives considered:**
  - (A) Списание через `addCoins(-price)` — отклонено: нет атомарной проверки баланса, отрицательные начисления запрещены AwardCoins.
  - (B) Транзакция покупки внутри репозитория (инвентарь с доступом к кошельку) — отклонено: смешение контрактов; компенсация в use case проще и тестируется фейками.
  - (C) Фиксированные 2 колонки GridView — отклонено: на широких экранах карточки раздуваются и не помещаются по высоте (проверено тестом).
- **Consequences:** купленные предметы пока не применяются к UI приложения (рамка аватара, тема, шрифт, цвет текста — отдельная задача); кошелёк и инвентарь по-прежнему вне export/import и облака.
- **Open questions:** применение экипированных предметов к UI; картинки товаров; локализация имён товаров; аудит покупок.

### ADR-052: Applying shop customization — theme, font, text color, avatar frame
- **Status:** Proposed
- **Date:** 2026-12-08
- **Context:** Покупки магазина (57b) не влияли на интерфейс. Нужно, чтобы экипированные предметы реально применялись: тема приложения, шрифт, цвет текста и рамка аватара.
- **Decision:**
  - `equippedItemsProvider` теперь `StreamProvider<Map<ShopItemType, ShopItem>>`: itemId из инвентаря разрешается через `ShopCatalog.byId` (неизвестные id пропускаются). Витрина магазина сравнивает `equipped[type]?.id`.
  - `appThemeProvider` / `appDarkThemeProvider` (`Provider<ThemeData>`): watch потока экипировки → `buildLightTheme({equipped})` / `buildDarkTheme({equipped})`. `EnglishEduApp` получает тему через `ref.watch` — покупка/экипировка меняет тему сразу, без перезапуска. Тёмная тема кастомизируется так же (иначе покупки работали бы только в светлой).
  - `presentation/theme.dart`: базовый seed `Colors.teal` сохраняется; appTheme меняет seed на hex из `ShopItem.data`; font — `TextTheme.apply(fontFamily: data)` ('serif'/'monospace' — системные семейства, новые ассеты не нужны); textColor — цвет только `bodyMedium`/`bodyLarge` (заголовки и кнопки сохраняют контраст из scheme). Inter остаётся базовым шрифтом (офлайн-ассеты).
  - `AppColors.fromHex('#RRGGBB')` — единый парсер hex-данных товаров; FormatException на неверном формате.
  - `AvatarFrame` (shared-виджет): Container с `Border.all(color: hex, width: 3)`, `padding: 3` (аватар сохраняет размер), круглая форма и мягкое свечение boxShadow. Оборачивает аватар профиля и `UserAvatar` (пузыри чата) — все места показа аватара пользователя. Без экипированной рамки ребёнок возвращается как есть.
  - `core/di/providers.dart` импортирует `presentation/theme.dart`: композиционный корень собирает ThemeData из доменного каталога и presentation-строителя тем (первый core→presentation импорт; правило слоёв про domain не нарушено).
- **Alternatives considered:**
  - (A) textColor на все стили TextTheme — отклонено: заголовки/кнопки потеряли бы контраст scheme.
  - (B) Рамка только в профиле — отклонено: задача требует все места показа аватара пользователя (чат включён).
  - (C) Отдельный провайдер «экипированные товары» рядом с id-провайдером — отклонено: два потока одного смысла; тип изменён у существующего.
- **Consequences:** экипировка мгновенно меняет тему всего приложения (поток drift); рамка в чате увеличивает аватар пузыря на 12px (3 padding + 3 border с двух сторон); кастомизация переживает перезапуск (инвентарь в БД). Тесты: appThemeProvider через `container.listen` + `tester.pump` (await `.future` в FakeAsync не прокачивает таймеры Riverpod — зависание проверено); google_fonts именует ассет-шрифт 'Inter_regular' — проверка по префиксу.
- **Open questions:** валидация контраста пользовательских цветов (accessibility); картинки товаров вместо иконок; локализация имён товаров.

### ADR-053: Achievement economy — rewards, game sessions, totalEarned, theme mode
- **Status:** Proposed
- **Date:** 2026-12-08
- **Context:** 30 достижений не были связаны с экономикой. Нужно: 10 новых достижений по фичам 57a–57c, награды монетами при открытии (один раз), экран достижений с фильтром/наградами. Часть метрик не имела источников: заработок (баланс уменьшается при тратах, стартовый бонус 50 тривиально открывал бы «Первую монету»), факт игры в 12 игр, сессия SRS на B1, Cloze без ошибок, явная тёмная тема.
- **Decision:**
  - **Схема v24 → v25 (22 таблицы):** `user_wallet.total_earned` (растёт при начислении, не уменьшается при тратах; миграция оценивает заработок существующих пользователей по балансу); `game_sessions` (gameType, completedAtUtc, accuracyPercent?, level?) — журнал сессий; `user_settings.theme_mode` ('system'/'light'/'dark'). Колонки добавляются с PRAGMA-guard; блок v25 терпит отсутствие user_wallet (from < 24 создаст её сразу с total_earned).
  - **Каталог:** `AchievementType.rewardCoins` у всех 40 достижений (существующие 30 получили 5–300, новые 10: firstCoin 10, shopaholic 25, stylish 15, darkSide 10, polyglotB1 30, speedster 25, muffinFan 20, collector 50, perfectionist 25, champion 100). «Маффин-фанат» (50 сообщений) пересекается с chat50 — оба открываются вместе, награды разные (по задаче владельца).
  - **Метрики:** firstCoin — totalEarned ≥ 1 (бонус не заработок); shopaholic — покупки инвентаря; stylish — экипированная рамка; darkSide — settings.appThemeMode == dark; polyglotB1 — сессия lesson с level b1; speedster — typing_records со 100%; muffinFan — chatCount; collector — баланс ≥ 500; perfectionist — сессия cloze со 100%; champion — 12 разных gameType.
  - **Награды:** `CheckAchievements` при переходе locked → unlocked вызывает `AwardCoins(rewardCoins, 'achievement_<key>')`; уже открытые пропускаются до начисления (once-only); сбой награды не откатывает открытие. Награды сами считаются заработком (могут открыть firstCoin — каскад покрыт тестом).
  - **Запись сессий (12 игр):** lesson (финиш, level из preferredLevel), cloze (решение, accuracy по _revealed), scramble/dictation/listeningV2/sentenceBuilder (финиш сессии), typing (финиш заезда), memory (победа), errorHunter (решение), chat (отправка), reading/phrasebook (участие — финала нет). Хелперы `recordGameSession`/`checkAndShowAchievements` (presentation/achievement_events.dart): сбой логируется, игру не ломает; SnackBar «Достижение: X! +N монет» на каждое открытие.
  - **Тема:** `AppThemeMode` в настройках, переключатель в SettingsScreen (RadioGroup-лист, паттерн голоса), `MaterialApp.themeMode` из settingsProvider. «Тёмная сторона» — по явному выбору, не по системной теме.
  - **Экран достижений:** фильтр ChoiceChip Все/Разблокированные/Заблокированные, список карточек: иконка (серая у закрытых), название, описание, прогресс, дата открытия (локальная TZ на границе отображения), награда «+N монет».
- **Alternatives considered:**
  - (A) firstCoin по балансу — отклонено: стартовый бонус 50 открывал бы достиждение без заработка.
  - (B) Отдельный ledger начислений — отклонено: totalEarned в кошельке дешевле, аудит — отдельная задача.
  - (C) Champion по факту открытия экранов — отклонено для игр с финалом; для reading/phrasebook участие — единственный осмысленный факт.
- **Consequences:** схема v25; журнал сессий растёт append-only (объём мал); кошелёк/инвентарь/сессии по-прежнему вне export/import и облака; ResetProgress не трогает экономику. Тесты: миграция v24→v25, once-only награды, каскад firstCoin, 10 новых метрик, экран достижений (фильтры/награды/даты/40 слотов), тема в настройках.
- **Open questions:** аудит начислений; применение купленных предметов к UI (57c закрыта); локализация имён товаров; экспорт экономики.

### ADR-054: Achievement catalog expansion to 120
- **Status:** Proposed
- **Date:** 2026-12-08
- **Context:** 40 достижений (57d) покрывали базовые метрики. Нужно расширить каталог до 120 (80 новых) по 6 группам, сохранив архитектуру (enum + CheckAchievements + награды монетами).
- **Decision:**
  - **80 новых достижений, 6 групп:** SRS/Уроки (20: стрики 3/21/90/180, повторения 10–10000, верные 1000/5000, серии 25/200, уроки 10/50/100, идеальные уроки 5/20, категории food/animals по 20); Игры (20: по 2–3 на игру — cloze/scramble/typing/memory/dictation/listening/errorHunter/sentenceBuilder, «Спринтер» <30с, идеальные заезды, 25 идеальных игр, 100 сессий); Словарь/Чтение (15: слова 50–3000, 100 в процессе, кастомные 10/50/100, рассказы 5/15/все 34, разговорник 10, категории 3/6); Экономика/Магазин (10: баланс 1000/2500, заработок 500/2000/5000, покупки 10, все темы/рамки, полный сет, весь магазин); ИИ/Чат (10: сообщения 25/200/500/1000, разбор слов 10/50/100, разбор предложений 5/20/50); Профиль/Социум (5: аватар, никнейм, 10/50 достижений, 10 за день). Награды новых — 10–200 монет.
  - **Резолв метрик — map:** `CheckAchievements._metricFor` (switch на 40) заменён на `Map<AchievementType, int>` (120 записей) — чище при таком объёме, контракт use case не изменился.
  - **Новые источники:** `WordRepository` (категории выученных слов, кастомные слова по `seed_max_id`), `WordTranslationRepository.count()` (разбор слов = кэш переводов), `AppMetaRepository` (seed_max_id). Сессии — из `game_sessions` (57d). Разбор предложений записывается как сессия `sentenceAnalysis` (кнопка в Cloze); урок теперь пишет `accuracyPercent` (для идеальных уроков).
  - **Прокси-метрики (честные описания):** «Все рассказы» = 34 сессии чтения (в сиде 34 рассказа, отдельных id прочитанного нет); «10 за день» — максимум открытий за локальную дату; кастомные слова = id > seed_max_id.
  - **Каскад наград:** награды считаются заработком и могут открыть другие достижения (firstCoin, earned500) — покрыто тестами; once-only сохраняется (открытые пропускаются до начисления).
- **Alternatives considered:**
  - (A) Оставить switch и добавить 80 case — отклонено: 120 case + ~35 параметров нечитаемы; map эквивалентен по поведению.
  - (B) Хранить счётчики разборов/игр отдельно — отклонено: задача требует существующие метрики; game_sessions и кэш переводов уже персистентны.
  - (C) «Все рассказы» по distinct story id — отклонено: game_sessions не хранит id рассказа; прокси по числу сессий документирован.
- **Consequences:** каталог 120; CheckAchievements читает words.getAll() на каждый вызов (нагрузка приемлема, оптимизация — отдельная задача при росте); схема БД не менялась (v25). Тесты: каталог 120/уникальность/награды 10–200, 14 новых метрик, once-only и каскад; счётчики UI обновлены (0/120, 120 слотов).
- **Open questions:** оптимизация CheckAchievements (кэш words.getAll()); distinct-учёт прочитанных рассказов; локализация имён товаров.

### ADR-055: Shop catalog expansion to 40 items (10 per category)
- **Status:** Proposed
- **Date:** 2026-12-08
- **Context:** В магазине было 11 товаров (3 рамки, 3 темы, 2 шрифта, 3 цвета). Нужно по 10 позиций в каждой из 4 категорий (итого 40) для разнообразия кастомизации.
- **Decision:**
  - **+29 товаров:** рамки +7 (neon #39FF14, blood #8B0000, azure, violet, rose, ice, obsidian), темы +7 (cyberpunk #9C27B0, midnight #1A237E, crimson, sakura, amber, arctic, monochrome), шрифты +8 (cursive, Inter, RobotoSlab, Merriweather, Oswald, Lato, Montserrat, PlayfairDisplay), цвета текста +7 (green, blue, neon, amber, rose, ice, slate). Данные рамок/тем/цветов — HEX; шрифтов — fontFamily.
  - **Цены** новых товаров 50–500 монет (существующие сохранены, включая стартовый frame_bronze 40).
  - **Шрифты:** системные семейства (serif/monospace/cursive) и Inter (ассет в assets/google_fonts) рендерятся офлайн; имена Google Fonts указаны как fontFamily без новых ассетов (по задаче) — офлайн дают фолбэк на базовый шрифт. Тема применяет fontFamily через `TextTheme.apply` (57c), без изменений.
  - **Градиентный текст пропущен:** архитектура textColor — сплошной цвет (`bodyMedium/bodyLarge.color`); градиент потребовал бы ShaderMask и отдельного механизма. Вместо text_gradient добавлен text_slate.
  - **Совместимость:** достижения allThemes/allFrames/purchasesAll/fullSet работают от каталога динамически (ownsAll по типу) — тест allThemes обновлён на все 10 тем из каталога. Схема БД не менялась (v25); инвентарь хранит itemId, новые товары покупаются без миграции.
- **Alternatives considered:**
  - (A) Градиентный текст через ShaderMask — отклонено: вне scope (каталог), отдельный механизм применения.
  - (B) Скачать ассеты Google Fonts — отклонено по задаче (offline-first, без новых ассетов); имена указаны как fontFamily.
  - (C) Нормализовать frame_bronze 40→50 — отклонено: сломало бы тесты покупок/витрины; стартовый товар сохранён.
- **Consequences:** каталог 40; витрина показывает по 10 карточек на вкладку (GridView адаптируется); purchasesAll требует 40 покупок. Тесты: каталог 40/10 на категорию/уникальность/цены новых 50–500; витрина и allThemes обновлены.
- **Open questions:** локализация имён товаров; реальные ассеты Google Fonts для рендера не-системных шрифтов; градиентный текст.

### ADR-056: Shop item preview ("Осмотр") with temporary try-on
- **Status:** Proposed
- **Date:** 2026-12-08
- **Context:** Пользователь должен видеть, как предмет выглядит, до покупки. Тап по карточке товара (не по кнопке) открывает шторку с превью; некупленный предмет можно «Попробовать» — временно применить ко всему приложению без записи в БД, с откатом при закрытии.
- **Decision:**
  - **Шторка `ShopItemPreviewSheet`** (AppBottomSheet): превью по типу — рамка: `UserAvatar` (аватар/инициалы пользователя) в рамке цвета предмета; тема: мини-макет `Card+ListTile` в `Theme(buildLightTheme(equipped:{appTheme:item}))`; шрифт: панграмма «The quick brown fox…» с `fontFamily` предмета; цвет текста: та же панграмма цветом предмета. Внизу: «Купить» (не куплен) / «Применить» (куплен, не надет) / «Активно» (надет); для некупленного — «Попробовать».
  - **Временное превью:** `shopPreviewProvider` (`NotifierProvider<ShopPreviewNotifier, ShopItem?>`, сеттер `preview` + геттер). `appThemeProvider`/`appDarkThemeProvider` подмешивают превью в карту экипировки (предмет своего типа), `AvatarFrame` использует превью-рамку поверх экипированной. Запись в БД не идёт.
  - **Откат:** тап по карточке открывает шторку через `AppBottomSheet.show`; после её закрытия (любым способом) `ShopScreen._openPreview` вызывает `shopPreviewProvider.clear()` — возврат к текущей кастомизации. «Купить»/«Применить» внутри шторки персистят действие и закрывают шторку; превью-оверрайд снимается тем же clear().
  - **Тап по карточке:** `GestureDetector(behavior: opaque)` вокруг карточки; кнопки внутри перехватывают свои тапы (арена жестов), тап по остальной области открывает осмотр.
  - Ключ S: `shop.try` («Попробовать»/«Try it»).
- **Alternatives considered:**
  - (A) Превью только статичное в шторке без применения к приложению — отклонено: задача требует «Попробовать» с временным применением.
  - (B) Хранить превью в инвентаре с флагом temporary — отклонено: лишняя запись в БД и риск утечки состояния; in-memory notifier проще и откатывается детерминированно.
  - (C) Отдельный route вместо шторки — отклонено: AppBottomSheet — единый стиль шторок (53a).
- **Consequences:** превью живёт только в памяти (сброс при закрытии); тема/рамка/шрифт/цвет применяются мгновенно через существующие провайдеры. Тесты: шторка открывается по тапу карточки, превью шрифта (панграмма), «Попробовать» включает превью и закрытие откатывает, «Применить» для купленного.
- **Open questions:** превью темы в тёмном режиме (макет всегда светлый); индикатор активного временного превью на витрине.

### ADR-057: Local-only shop preview (supersedes ADR-056 try-on mechanism)
- **Status:** Proposed
- **Date:** 2026-12-12
- **Context:** Глобальное превью (ADR-056, `shopPreviewProvider`) меняло всё приложение при «Попробовать»: рамки накладывались на экипированную (`UserAvatar` рисует `AvatarFrame` внутри), а превью темы выглядело как `Card+ListTile` с иконкой. Решение владельца: превью должно жить только в окне осмотра и не трогать глобальный UI.
- **Decision:**
  - `shopPreviewProvider`/`ShopPreviewNotifier` удалены; `appThemeProvider`/`appDarkThemeProvider` и `AvatarFrame` читают только экипировку. Закрытие шторки не требует отката.
  - `ShopItemPreviewSheet` — `ConsumerStatefulWidget` с локальным `bool _isTrying`: true — выбранный предмет, false — текущий экипированный. Кнопка «Попробовать» ↔ «Сбросить» (ключ `shop.reset`, ru/en), переключение через `setState`, без записи в БД.
  - Рамка: при `_isTrying` — `UserAvatar(showFrame: false)` в рамке цвета предмета (экипированная игнорируется, двойных рамок нет); иначе — обычный `UserAvatar` с экипированной рамкой. `UserAvatar.showFrame` (default true) отключает внутренний `AvatarFrame`.
  - Тема: мини-макет главного экрана — Container с `scaffoldBackgroundColor`, полоска AppBar (`primary`), карточка (`primaryContainer`), текст (`onSurface`); обёрнут в `Theme(buildLightTheme(equipped:{appTheme:item}))` — цвета применяются только к макету. Шрифт/цвет текста: при `_isTrying` — предмет, иначе текущий из `textTheme.bodyMedium`.
  - Витрина: карточки рамок — Container 40×40 с border цвета предмета (width 3, radius 12) вместо `Icons.crop_square`; карточки тем — кружок 40×40 seed-цвета вместо `Icons.palette`; шрифт/цвет текста — иконки сохранены.
- **Alternatives considered:**
  - (A) Оставить глобальный провайдер и чинить наложение рамок — отклонено владельцем: превью не должно менять приложение.
  - (B) Оверрайд рамки параметром в `AvatarFrame` — отклонено: превью-рамку рисует сама шторка, `UserAvatar` достаточно уметь не рисовать экипированную.
- **Consequences:** состояние превью умирает вместе со шторкой; глобальная тема стабильна. Supersedes ADR-056 в части механизма временного превью (шторка, тап по карточке, кнопки покупки/применения остаются). Тесты: toggle локального превью и неизменность глобальной темы, одинарная рамка в превью, цвета мини-макета темы, цвета карточек витрины, `showFrame` у `UserAvatar`.
- **Open questions:** нет.

### ADR-058: Chat-style preview for font and text color items
- **Status:** Proposed
- **Date:** 2026-12-12
- **Context:** После ADR-057 превью шрифта/цвета в шторке показывало панграмму, а «Попробовать» лишь переключал её стиль — пользователь не видел предмет в контексте реального чата. Карточки витрины для всех шрифтов/цветов выглядели одинаково (иконки). Решение владельца: уникальный вид карточек и анимированный макет чата по «Попробовать».
- **Decision:**
  - **Витрина:** карточки «Шрифты» — `Text('Aa', fontFamily: item.data)` (реальный вид шрифта), «Цвет текста» — `Text('Aa', color: hex)` в слоте 40×40; иконки text_fields/format_color_text убраны.
  - **Шторка:** панграмма удалена; превью шрифта/цвета — статичный образец «Aa» в стиле предмета (ключи `shop-preview-font`/`shop-preview-color` сохранены). Открытие карточки не меняет тему приложения.
  - **`ShopChatPreviewDialog`** (новый виджет): «Попробовать» для шрифта/цвета открывает `showGeneralDialog` поверх экрана — `BackdropFilter(ImageFilter.blur(5,5))` + barrier `Colors.black54`. Центральная карточка — макет чата: сообщение пользователя (справа, зелёный пузырь, `shop.chatPreviewUser`) появляется после первого кадра, ответ Маффина (слева, тёмный пузырь + `AiAvatar(animated:false)`, `shop.chatPreviewBot`) — через 1 с (`Timer`, cancel в dispose); появление — `AnimatedOpacity`+`AnimatedSlide` (250 мс). Шрифт/цвет предмета применяется только к тексту макета. Кнопка «Закрыть» (`S.close`), barrierDismissible. После закрытия приложение не меняется.
  - «Попробовать» для рамки/темы сохраняет локальный toggle ADR-057; `_isTrying` для шрифта/цвета не используется.
  - Ключи S: `shop.chatPreviewUser` (ru «Привет, как дела?» / en «Hi, how are you?»), `shop.chatPreviewBot` (оба «I'm fine, and you?» — учебный английский образец).
- **Alternatives considered:**
  - (A) Оставить панграмму с toggle — отклонено владельцем: нужен контекст реального чата и осмысленная кнопка.
  - (B) Применять шрифт ко всему приложению на время диалога — отклонено: превью не должно менять глобальный UI (ADR-057).
- **Consequences:** стиль предмета виден в контексте чата, глобальная тема стабильна; таймер ответа отменяется в dispose (без утечек в тестах). Тесты: образец «Aa» без панграммы и неизменность шрифта приложения при открытии, уникальные образцы карточек, анимация чата (пользователь → бот через 1 с) и fontFamily только в макете, цвет только в макете.
- **Open questions:** нет.

### ADR-059: Fullscreen theme preview dialog and dialog-wide font styling
- **Status:** Proposed
- **Date:** 2026-12-12
- **Context:** Мини-макет темы внутри шторки (ADR-057) слишком мал, чтобы оценить тему «премиально»; в чат-диалоге (ADR-058) шрифт/цвет не доходил до кнопки «Закрыть». Решение владельца: полноэкранное превью темы по аналогии с чат-диалогом и стиль предмета во всём тексте диалога.
- **Decision:**
  - **`ShopThemePreviewDialog`** (новый виджет): «Попробовать» на теме открывает `showGeneralDialog` — `BackdropFilter(ImageFilter.blur(5,5))` + barrier `Colors.black54` (паттерн ShopChatPreviewDialog). Внутри — почти полноэкранный макет Главного экрана: `Scaffold` (AppBar с `primary`/`onPrimary`, заголовок `S.home`), приветствие `shop.themePreviewHello` («Привет»/«Hello») цветом `onSurface`, карточка слова (`surface`, apple/яблоко), кнопка «Начать урок» (`FilledButton`, primary). Всё в `Theme(data: buildLightTheme(equipped:{appTheme:item}))`; макет неинтерактивен (`IgnorePointer`, кнопка с no-op onPressed чтобы не гаснуть в disabled). Кнопка «Закрыть» (`S.close`) под макетом, barrierDismissible.
  - **Шторка:** мини-макет `_themePreview` и его константы удалены; для темы превью-зона пустая (`SizedBox.shrink`) — остаются заголовок, цена и кнопки. `_isTrying` toggle сохранён только для рамок.
  - **Чат-диалог:** стиль предмета применяется ко всему тексту — пузыри (как в 60b) и кнопка «Закрыть» (`_buttonTextStyle`: fontFamily для шрифта, color для цвета текста; размер/вес кнопки сохраняются).
  - Глобальное применение (57c) не менялось: «Применить» купленный шрифт меняет fontFamily всего приложения через `appThemeProvider` — проверено новым тестом.
- **Alternatives considered:**
  - (A) Оставить мини-макет и увеличить его — отклонено владельцем: нужен полноэкранный диалог с размытием, как у шрифтов.
  - (B) Интерактивный макет (рабочая кнопка урока) — отклонено: это превью, а не навигация; IgnorePointer исключает случайные тапы.
- **Consequences:** тема оценивается в контексте целого экрана; глобальная тема стабильна (диалог ничего не персистит). Ключ `shop-preview-theme` удалён (потребитель — обновлённый тест). Тесты: диалог темы с blur и цветами scaffold/AppBar/card/hello из темы предмета + неизменность глобальной темы, шрифт/цвет кнопки «Закрыть» в чат-диалоге, глобальное применение шрифта после «Применить».
- **Open questions:** макет всегда светлый (buildLightTheme) — превью тёмной темы отдельный вопрос, как в ADR-056/057.

### ADR-060: Working system fonts in shop catalog and font data format
- **Status:** Proposed
- **Date:** 2026-12-12
- **Context:** Шесть из десяти шрифтов каталога (ADR-055) были именами Google Fonts (RobotoSlab, Merriweather, Oswald, Lato, Montserrat, PlayfairDisplay) без ассетов: офлайн они падали в дефолтный шрифт и визуально не отличались. В превью чата это выглядело как «шрифт не применяется» (включая пузырь пользователя). Решение владельца: только реально работающие, сильно отличающиеся системные варианты.
- **Decision:**
  - **Каталог:** 6 мёртвых Google-имён заменены системными алиасами Android: `font_roboto_slab` → `sans-serif` (Classic Font), `font_merriweather` → `sans-serif-light` (Light Font), `font_oswald` → `sans-serif-condensed` (Condensed Font), `font_lato` → `sans-serif-black` (Heavy Font), `font_montserrat` → `fantasy` (Fantasy Font), `font_playfair` → `serif|italic` (Elegant Font). Inter (ассет), serif, monospace, cursive сохранены. **id товаров не менялись**: инвентарь хранит id, переименование сломало бы купленные предметы; меняются только name/data.
  - **Формат data шрифта:** `'family'` или `'family|italic'`; разбор — публичный `shopFontOf` в `presentation/theme.dart` (record `({String family, FontStyle? style})`). Вес/ширина — через системные алиасы (`sans-serif-light/black/condensed`), поля в `ShopItem` не добавлялись (domain не знает про Flutter-типы).
  - **Применение:** `_buildTheme` — `textTheme.apply(fontFamily)` + `_withFontStyle` (наклон всех 15 стилей, `TextTheme.apply` не умеет fontStyle). Все потребители (карточка витрины, образец в шторке, пузыри и кнопка «Закрыть» чат-диалога) используют `shopFontOf` — стиль един для приложения и превью.
  - **Превью чата:** стиль предмета подтверждён тестами для всех трёх текстов (пользователь, бот, «Закрыть»), включая наклон Elegant Font.
- **Alternatives considered:**
  - (A) Ассеты Google Fonts (скачать TTF) — отклонено: новые ассеты и вес APK ради 6 шрифтов; системные алиасы работают офлайн из коробки.
  - (B) Поля fontStyle/fontWeight в `ShopItem` — отклонено: расширение доменного VO ради presentation-конcern; формат data + парсер проще и не трогает контракт.
  - (C) Переименовать id под новые имена — отклонено: сломало бы инвентарь существующих пользователей.
- **Consequences:** все 10 шрифтов реально различаются офлайн на Android; купленные предметы продолжают работать (id прежние). `fantasy` на части устройств рендерится как cursive (ограничение платформы). Тесты: валидность системных семейств и уникальность 10 спецификаций, Classic → sans-serif, Elegant → serif+italic во всём textTheme, italic во всех текстах чат-диалога.
- **Open questions:** визуальная проверка на устройстве (эмулятор/железо) — как обычно, за владельцем.

### ADR-061: Custom TTF fonts from assets and shop UI fixes
- **Status:** Proposed
- **Date:** 2026-12-13
- **Context:** Владелец добавил 18 zip-архивов со шрифтами в `assets/google_fonts/` (при этом случайно удалив Inter-файлы — восстановлены из git). Системные алиасы 62c не везде различимы; нужны реальные кастомные шрифты с кириллицей. Плюс три UI-бага: мерцание аватара при смене рамки (фикс 62a не помог), обрезка табов, меняющийся стиль кнопки «Закрыть» в чат-превью.
- **Decision:**
  - **Шрифты:** zip распакованы в `assets/fonts/`; `tools/check_fonts.dart` (Dart-парсер cmap 0/4/6/12) проверяет покрытие: критерий — полный русский алфавит А-я (64) и латинские буквы A-Z/a-z (52); пунктуация 0x5B–0x60 в критерий не входит. В каталог отобраны 9 кастомных TTF (Faust Antiqua, XYZKonpyuta-Regular, SheAlwaysWalksAlone, Helvetsia+Bold, Sorbonne Zirkular, Blanchard, Burlington BlackC, Allegro Deco, Ronaldson-Italic) + Inter. Семейства в pubspec совпадают с именами файлов. id товаров сохранены (инвентарь). siddhanta (10 вариантов) проверку прошли, но исключены из отбора: ~11 МБ и назначение (тибетский/санскрит). Lisova-Bold прошёл по буквам (нет только '`'), не вошёл в отбор из-за лимита 10 слотов.
  - **Inter объявлен в pubspec явно** (4 начертания из существующих ассетов): fontFamily 'Inter' работает без runtime-загрузки google_fonts.
  - **Мерцание аватара:** корневая причина — смена `showFrame` меняла глубину дерева (`AvatarFrame(child:)` ↔ голый child), FutureBuilder пересоздавался. `AvatarFrame` теперь всегда рендерит Padding+DecoratedBox (параметр `enabled` гасит рамку), `UserAvatar` всегда возвращает одну структуру; `Image.file(gaplessPlayback: true)` вынесен в отдельный `_AvatarImage` (ClipOval).
  - **Табы:** `TabBar(isScrollable: true, tabAlignment: TabAlignment.center)` — откат нескроллимого режима 62a по решению владельца, длинные подписи не обрезаются.
  - **Кнопка «Закрыть» чат-превью:** стандартный стиль темы (`_buttonTextStyle` удалён); шрифт/цвет предмета — только в пузырях. Откат части ADR-058/060 по решению владельца.
- **Alternatives considered:**
  - (A) Оставить системные алиасы — отклонено владельцем: нужны уникальные кастомные шрифты.
  - (B) Критерий «полный диапазон 0x41–0x7A включая пунктуацию» — отклонён: SheAlwaysWalksAlone/Lisova не имеют только `[\]^_``, буквы все на месте; для учебного приложения важны буквы.
  - (C) Чинить мерцание только кэшем Future (62a) — недостаточно: пересоздание поддерева сбрасывало состояние.
- **Consequences:** каталог шрифтов реально различим офлайн; кириллица проверена инструментом (повторяемо: `dart run tools/check_fonts.dart`). Тесты: семейства каталога читаются из pubspec, italic-формат парсера покрыт прямым тестом, avatar-frame — DecoratedBox с пустой декорацией вместо отсутствия. Долг: ProfileScreen._avatar имеет тот же паттерн (Future на каждый build + FileImage) — BL-142.
- **Open questions:** zip-архивы (~7.8 МБ) остались в `assets/google_fonts/` и бандлятся в APK — перенос из assets требует подтверждения владельца; визуальная проверка шрифтов на устройстве — за владельцем.

### ADR-062: Word-wrapping code blocks in assistant markdown
- **Status:** Proposed
- **Date:** 2026-12-13
- **Context:** Длинные английские предложения в примерах (код-блоки Markdown) не помещались на экран: flutter_markdown_plus по умолчанию оборачивает `pre` в горизонтальный SingleChildScrollView (builder.dart:351–363), требуя прокрутки. Пользователь хочет перенос по словам.
- **Decision:**
  - Кастомный `_WrappingCodeBuilder extends MarkdownElementBuilder` регистрируется через документированный параметр `MarkdownBody.builders: {'pre': ...}`: `visitText` возвращает `Padding(codeblockPadding) + SizedBox(width: double.infinity) + Text(softWrap: true)` с code-стилем. Горизонтальный скролл пакета не создаётся; декорацию (фон/рамка/скругление) пакет применяет сам в `visitElementAfter` (builder.dart:476–481).
  - Нюанс API (проверено по исходникам 1.0.12): `preferredStyle` для 'pre' — стиль абзаца (`styles['pre'] = p`), поэтому code-стиль передаётся в builder явно из AssistantMarkdown; хвостовой `\n` обрезается как в пакетном `formatText`.
  - **Зависимость:** `markdown: ^7.3.1` добавлена в pubspec как прямая (тип `md.Text` в override; линт depend_on_referenced_packages). Пакет уже был транзитивным через flutter_markdown_plus с той же версией в lock — новых пакетов в дереве нет.
- **Alternatives considered:**
  - (A) Оставить горизонтальный скролл — отклонено владельцем: примеры должны читаться без прокрутки.
  - (B) Патч/форк пакета — отклонено: builders — штатная точка расширения, форк не нужен.
  - (C) Перенос неразрывных строк посимвольно — не реализуется стандартным Text; случай пользователя — предложения с пробелами, переносятся по словам.
- **Consequences:** код-блоки шириной 100% переносятся по словам; inline-код и остальные элементы не затронуты. Тесты: длинное предложение (300+ символов) без горизонтального скролла внутри AssistantMarkdown и без overflow; softWrap true и ширина 100%.
- **Open questions:** нет.

### ADR-063: TTS voices shop and return to flutter_tts
- **Status:** Proposed
- **Date:** 2026-12-13
- **Context:** Владелец хочет менять голос озвучки в «Аудио-диктанте» и «Аудио-предложениях» и покупать голоса в магазине (Phase 65d). `stts` (ADR-018) не управляет высотой голоса (pitch) и не отдаёт список системных голосов; `flutter_tts` даёт `setPitch`/`getVoices`. Актуальная версия flutter_tts — 4.2.5 (проверено по pub.dev API), та же, что ADR-018 отклонил из-за KGP-предупреждения.
- **Decision:**
  - Зависимость: `flutter_tts ^4.2.5` вместо `stts` (решение владельца; stts удалён — после переключения потребителей нет).
  - Интерфейс `TtsService` расширен: `speak(text, {voice, speed, pitch})` и `availableVoices()`; реализация `FlutterTtsService` (API проверен по исходникам 4.2.5: setLanguage/setSpeechRate/setPitch/speak/stop/getVoices, MethodChannel 'flutter_tts').
  - Скорость — шкала приложения 0.1..1.0 (0.5 — нормальная речь): Android ×2 (норма платформы 1.0), iOS как есть (норма 0.5); флаг `isAndroid` внедряется в конструктор, чтобы юнит-тесты не зависели от хостовой платформы. Pitch 0.5..2.0 передаётся напрямую с clamp.
  - `ShopItemType.ttsVoice`; 5 голосов в каталоге, data — строка `lang:en-US,pitch:1.0,rate:0.5`; разбор — VO `TtsVoiceParams.parse` (FormatException на битых парах/значениях, неизвестные ключи игнорируются). Standard бесплатный: assert `ShopItem.price` ослаблен до `>= 0` (изменение контракта).
  - Применение: `ttsParamsProvider` — экипированный предмет ttsVoice важнее `UserSettings.ttsVoice/ttsSpeed`; экраны прослушивания читают параметры только через него.
  - Превью: кнопка «Прослушать» в `ShopItemPreviewSheet` озвучивает "Hello! This is how I sound." с параметрами предмета через `ttsProvider`.
- **Alternatives considered:**
  - (A) Остаться на stts и эмулировать pitch — отклонено: плагин не поддерживает pitch, кастомизация голоса невозможна.
  - (B) Держать оба плагина — отклонено: два TTS-движка в APK, у stts после переключения нет потребителей.
- **Consequences:** KGP-предупреждение ADR-018 возвращается (flutter_tts 4.2.5 применяет Kotlin Gradle Plugin): сборка на Flutter 3.47.9 проходит с предупреждением, будущее обновление Flutter может сломать сборку — слежение BL-154. `<queries>` TTS_SERVICE в AndroidManifest уже есть (ADR-018), minSdk 21 выполнен. Достижение purchasesAll теперь требует 45 предметов.
- **Open questions:** реальное звучание голосов на устройстве (системный TTS) не проверено в среде разработки.

### ADR-064: Offline neural TTS (Kokoro) with embedded voices
- **Status:** Proposed
- **Date:** 2026-12-13
- **Context:** Владелец хочет «живые» нейросетевые голоса вместо системного TTS, полностью офлайн, встроенные в APK (Phase 66). Разведка pub.dev + исходников: `neural_tts 0.4.1` — download-centric (dio, `downloader.getEngineDir`), не соответствует критерию «только локальные ассеты»; `kokoro_tts_flutter 0.2.0+1` — `KokoroConfig(modelPath, voicesPath, isInt8)`, модель и голоса через `rootBundle`, фонемизация malsami (Dart G2P, словари в пакете) — данные espeak-ng не нужны.
- **Decision:**
  - Зависимости: `kokoro_tts_flutter ^0.2.0+1` + `just_audio ^0.10.6` (воспроизведение WAV: пакет синтезирует PCM, плеера не содержит); `flutter_tts` удалён (выбор движка ADR-063 заменён).
  - Ассеты: `assets/tts/kokoro/kokoro-v1.0.int8.onnx` (92 МБ; fp32 325 МБ отклонён по размеру) + `voices.json` — подмножество 5 голосов из `voices-v1.0.bin` (конвертация numpy по README пакета); `assets/tokenizer_vocab.json` и `assets/lexicon.json` — обязательны: пакет читает их по фиксированным путям `assets/` (не `packages/`).
  - `KokoroTtsService implements TtsService`: ленивая инициализация при первом speak (модель копируется во временный файл — требование flutter_onnxruntime), `createTTS` асинхронный (нативный инференс, UI не блокируется), скорость приложения 0.1..1.0 ×2 → шкала Kokoro 0.5..2.0 с clamp, PCM16 → WAV → just_audio. `pitch` удалён из интерфейса: Kokoro не управляет высотой.
  - Магазин: data формата `voice:<kokoro_id>`; id и цены сохранены (инвентарь хранит id): voice_standard→af_heart (бесплатный), voice_deep→am_adam, voice_fast→af_bella, voice_british→bf_emma, voice_slow→af_sarah. VO `TtsVoice.parse` заменяет `TtsVoiceParams` (65d).
  - `equippedVoiceProvider` (`FutureProvider<String>`): экипированный голос, иначе af_heart; паттерн 65d — одноразовый `getEquipped` + watch потока для инвалидации. Все потребители TTS (оба диктанта, word_card, тестовая кнопка настроек, превью магазина) озвучивают экипированным голосом.
- **Alternatives considered:**
  - (A) neural_tts — отклонён: требует скачивания моделей, критерий владельца «локальные ассеты» не выполнен.
  - (B) sherpa_onnx — отклонён: требует espeak-ng-data и ручной реализации воспроизведения, интеграция тяжелее при том же результате.
  - (C) fp32-модель — отклонена: 325 МБ против 92 МБ int8 при сопоставимом качестве для учебных фраз.
- **Consequences:** APK растёт на ~100+ МБ (модель, голоса, нативные библиотеки ORT); первая инициализация копирует 92 МБ во временный файл (разово на процесс); выбор голоса в настройках (`ttsVoice`, BCP-47) больше не влияет на озвучку — долг BL-156; KGP-предупреждение теперь от flutter_onnxruntime (BL-154 обновлён). Реальное звучание на устройстве не проверено в среде разработки.
- **Open questions:** качество int8 против fp32 и задержка синтеза на слабых устройствах — проверка владельцем на устройстве.

### ADR-065: Kokoro engine isolate, idle dispose and OOM mitigations
- **Status:** Proposed
- **Date:** 2026-12-14
- **Context:** После Phase 67 TTS перестал показывать ошибки, но на устройстве «Прослушать» зависает и вылетает. Диагностика по исходникам: (1) вся тяжёлая Dart-работа шла на main-изоляте — jsonDecode 14-МБ voices.json + обработка ~650k значений, словари malsami (~6 МБ JSON + расширение); (2) пик памяти: 92-МБ ByteData в куче main-изолята + нативная сессия ORT (~100+ МБ) + транзиентный мусор JSON; largeHeap не был включён; (3) гонка двойного тапа: две параллельные инициализации (2×92 МБ). Нативный ORT при этом НЕ на main-потоке: flutter_onnxruntime 1.10.0 регистрирует канал с makeBackgroundTaskQueue. Изолятов в пакете нет.
- **Decision:**
  - **Engine-изолят:** `IsolateKokoroEngine` (порт `KokoroEnginePort`) — долгоживущий изолят владеет Kokoro; внутри `BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken)`, поэтому rootBundle/path_provider/каналы плагинов работают там. Вся тяжёлая работа — вне main-изолята; PCM обратно через `TransferableTypedData` без копии; WAV и just_audio — на main. Команды последовательны (очередь в воркере), ошибки пробрасываются текстом.
  - **Dispose-политика (решение владельца):** idle-таймаут 60 с (`_engineIdleTimeout`) после последнего speak → dispose сессии в изоляте; немедленно — при закрытии шторки предпросмотра (dispose виджета, кэш сервиса в поле: ref в dispose небезопасен в Riverpod 3) и при AppLifecycleState.paused/detached (AppLifecycleListener в EnglishEduApp). Повторный speak в пределах 60 с переиспользует живую сессию. НЕ dispose после каждого синтеза (каждый тап = 5–15 с реинициализации).
  - **Guard:** единый in-flight lock на init и speak; повторный тап игнорируется; параллельные speak не пишут в один WAV.
  - **UI busy:** «Прослушать» disabled + CircularProgressIndicator + «Отмена» (S.cancel, существующий ключ). Отмена останавливает воспроизведение и игнорирует результат; нативный инференс не отменяется (ограничение плагина, зафиксировано в dartdoc).
  - **largeHeap:** `android:largeHeap="true"` в AndroidManifest (манифест приложения не перезаписывается плагинами — merger объединяет).
  - **Память:** воркер обнуляет ссылку на Kokoro при dispose — словари malsami и голоса освобождаются GC; 92-МБ ByteData пакета — локальная переменная initialize, после создания сессии недостижима.
- **Alternatives considered:**
  - (A) dispose после каждого синтеза — отклонено владельцем: 5–15 с на каждый тап.
  - (B) Piper (flutter_piper_tts, ~60 МБ) — отложен как fallback: только если OOM останется на устройстве (стоп-условие владельца).
  - (C) sherpa_onnx (FFI, те же Kokoro-модели) — отложен: требует espeak-ng-data, смена движка не нужна если изолят решает проблему.
- **Consequences:** первый тап по-прежнему грузит 92 МБ (в изоляте, UI отзывчив); повторные тапы в пределах 60 с быстрые; остаточная память активной сессии ~100–150 МБ native + ~20–30 МБ куча изолята (словари/голоса), после dispose освобождается. Отмена не прерывает нативный инференс. Проверка на устройстве — за владельцем (стоп-условие: OOM → отчёт с текстом ошибки → обсуждение Piper).
- **Open questions:** реальное поведение на 2-ГБ устройствах с largeHeap; замер времени инициализации на устройстве.

### ADR-066: Worker-isolate ServicesBinding for Kokoro init (rootBundle fix)
- **Status:** Proposed
- **Date:** 2026-12-14
- **Context:** Phase 68 перенесла Kokoro в engine-изолят, но на устройстве инициализация падает: «Ошибка загрузки модели: Exception: Null check operator used on a null value». Цепочка по исходникам: `Kokoro.initialize()` → `Tokenizer._initialize()` → `rootBundle.loadString('packages/malsami/assets/us_gold.json')` (kokoro_tts_flutter tokenizer.dart:64) → `PlatformAssetBundle.load` (asset_bundle.dart:328) → `ServicesBinding.instance` → `BindingBase.checkInstance` → `foundation/binding.dart:403 return instance!;`. В background-изоляте `_instance == null`; в release assert вырезан → голый null-check. `BackgroundIsolateBinaryMessenger.ensureInitialized(token)` только регистрирует изолят и создаёт мессенджер — ServicesBinding не создаёт, rootBundle его не использует.
- **Decision:**
  - Top-level `initKokoroWorkerServices(RootIsolateToken)` в `isolate_kokoro_engine.dart`: идемпотентно создаёт `_WorkerBinding extends BindingBase with SchedulerBinding, ServicesBinding`. SchedulerBinding обязателен по сигнатуре миксина в Flutter 3.47.9 (`mixin ServicesBinding on BindingBase, SchedulerBinding`). Вызов в воркере сразу после `ensureInitialized(token)`; только внутри воркера (main уже имеет binding; BindingBase допускает один binding на изолят). Guard `_workerBinding != null` — изолят-локальный синглтон, паттерн `_instance` самого SDK.
  - `createBinaryMessenger()` (@protected, services/binding.dart:152–155) → `_IsolateMessenger`: `send` делегирует в `BackgroundIsolateBinaryMessenger.instance.send` (rootBundle ходит через `ServicesBinding.instance.defaultBinaryMessenger`); `setMessageHandler` — no-op; `handlePlatformMessage` — UnimplementedError (deprecated, как в SDK).
  - **Уточнение 1 (эксперимент):** `addTimingsCallback` — no-op. Нативный `SetNeedsReportTimings` доступен только root-изоляту («UI actions are only available on root isolate»), а debug/profile-ветка `SchedulerBinding.initInstances` зовёт его через `onReportTimings`. Воркер не рендерит кадры — timings не нужны.
  - **Уточнение 2 (эксперимент):** `initInstances` обёрнут в `try/on UnsupportedError`. В background-изоляте `_findBinaryMessenger()` (platform_channel.dart:176) безусловно резолвит каналы в `BackgroundIsolateBinaryMessenger`, который бросает `UnsupportedError` на `setMessageHandler`; `ServicesBinding.initInstances` обрывается на первой регистрации системного хендлера (`RestorationManager.initChannels`). К этому моменту `_instance = this` и `_defaultBinaryMessenger` уже присвоены — rootBundle работает; входящие хендлеры воркеру не нужны (сообщения платформы всегда идут в root-изолят). Подавление `avoid_catching_errors` обосновано: UnsupportedError — документированный отказ SDK, не баг приложения; catch узкий, только вокруг super.initInstances().
  - **Уточнение 3 (исходники):** `readInitialLifecycleStateFromNativeWindow()` (@protected) — no-op: `platformDispatcher.initialLifecycleState` — late String, заполняемый движком только в root-изоляте; чтение дало бы LateInitializationError.
  - `isInt8: false` и int8-модель не меняются (выход модели FLOAT — доказано в Phase 67); зависимости не добавляются.
- **Alternatives considered:**
  - (A) Split-архитектура (прерванная сессия, сохранена в stash «wip: alternative split-fix from interrupted session»): платформенная работа на main, изолят — чистый Dart (KokoroLanguageEngine), прямая зависимость malsami + implementation_imports OnnxModelRunner — отклонена владельцем: больше scope, новая зависимость, дублирование inference-glue пакета.
  - (B) flutter_kokoro_tts / kokoro_tts_flutter_fixed — отклонены: тот же rootBundle-подход, init не чинят.
  - (C) fp32-модель — отклонена: не лечит binding, +233 МБ.
  - (D) Piper (flutter_piper_tts, ~60 МБ) — остаётся fallback при другой ошибке TTS на устройстве (стоп-условие владельца).
- **Consequences:** rootBundle/path_provider/ORT-каналы работают в воркере через делегат-мессенджер; входящие платформенные сообщения в воркере не обрабатываются (ограничение SDK). Системные хендлеры ServicesBinding в воркере не зарегистрированы (обрыв initInstances) — воркер их не использует. **Ограничение хоста (доказано экспериментом):** flutter_tester не маршрутизирует платформенные сообщения в background-изоляты — чистый `BackgroundIsolateBinaryMessenger.send('flutter/assets', …)` из spawned-изолята без кода приложения зависает (engine error «Callbacks into the Dart VM are currently prohibited», внутренний timeout изолята не срабатывает); в SDK нет host-тестов этого механизма. Регрессионный host-тест поэтому проверяет упавшее выражение: spawn → initKokoroWorkerServices → ServicesBinding.instance доступен + defaultBinaryMessenger — обёртка `_IsolateMessenger` (проверка по имени типа из toString + no-op setMessageHandler); негативный контроль без init падает с «Binding has not yet been initialized» (в release — голый instance!). Полная загрузка ассетов и Kokoro.initialize — QA на устройстве.
- **Open questions:** поведение на устройстве после фикса (стоп-условие: другая ошибка TTS → текст SnackBar → обсуждение Piper); хрупкость порядка присваиваний в ServicesBinding.initInstances при будущих обновлениях Flutter (регрессия ловится host-тестом).

### ADR-067: Piper TTS replaces Kokoro (fast offline synthesis)
- **Status:** Proposed
- **Date:** 2026-12-14
- **Context:** После Phase 69 (фикс null-check) «Прослушать» на устройстве: очень долгая загрузка, звук не воспроизводится. Бенчмарк владельца: RTF Kokoro int8 на Android ~3.48 (синтез дольше воспроизведения), Piper ~0.25. Диагностика кода: тайминги этапов логируются в logcat (DebugLogger), «тихие» пути — in-flight guard (повторный тап молча игнорируется) и отсутствие таймаута синтеза; ошибки этапов в SnackBar не скрываются. Решение владельца: переход на Piper с сохранением инвентаря (5 id) и архитектуры Phase 68, 2 модели ради размера APK.
- **Decision:**
  - Зависимости: `flutter_piper_tts ^0.5.2` (обёртка над `dart_piper_tts 0.2.6`: Rust `ort` + `tinyaudio`, сборка native assets, собственный shared background-изолят; Android/iOS/macOS). Удалены `kokoro_tts_flutter`, `just_audio` (плеер встроен в Piper; `flutter_onnxruntime` ушёл транзитивно). Проверено по pub.dev API и исходникам в pub-кэше, не по памяти.
  - Ассеты: 2 модели medium — `en_US-lessac-medium` (63 201 294 Б) + `en_GB-alba-medium` (63 221 984 Б) + `.onnx.json` в `assets/tts/piper/` (HuggingFace rhasspy/piper-voices). Kokoro-ассеты (102 МБ) и словари malsami/us_*/vocab/lexicon удалены. g2p-фонемизатор (12.6 МБ quantized) встроен в нативную библиотеку пакета — отдельных ассетов не требует.
  - `PiperTtsService implements TtsService` + порт `PiperEnginePort` (loadVoice/speak/stop/disposeAll) + `LocalPiperEngine`: копия модели в application support/piper/ один раз на установку (атомарно tmp+rename), производный конфиг на каждую скорость, кэш ≤1 экземпляра на голос (память), смена скорости пересоздаёт экземпляр. Архитектура Phase 68: ленивая загрузка, единый in-flight guard, idle-dispose 60 с, disposeNow (шторка/фон). Этапы TtsException: loadVoice → init, speak → synthesis (playback внутри движка отдельно не диагностируется).
  - Скорость: API пакета скорость не экспонирует (TODO upstream), но нативный код читает `inference.length_scale` конфига (config.rs/inference.rs — проверено). Сервис переводит ttsSpeed 0.1..1.0 ×2 clamp 0.5..2.0 → length_scale = 1/rate и пишет производный конфиг. Настройка скорости сохраняет смысл.
  - Магазин: 5 id ttsVoice сохранены (инвентарь, purchasesAll/fullSet не осиротели): standard/deep/fast/slow → `voice:en_US-lessac-medium` (алиасы), british → `voice:en_GB-alba-medium`; цены 0/150/120/200/100 не менялись. `TtsVoice.parse`: формат `^[a-z]{2}_[A-Z]{2}-[a-z]+-(low|medium|high)$`, defaultId `en_US-lessac-medium`. Экраны-потребители не менялись (уже говорят экипированным голосом через ttsProvider).
  - Хост-сборка нативной библиотеки требует `libasound2-dev` (alsa-sys через tinyaudio/cpal для Linux); Android использует AAudio — для APK не нужен. Rust 1.95.0 pinned пакетом (rust-toolchain.toml), native assets enabledByDefault в stable 3.47.
  - **ABI и команда сборки (эксперимент):** ort-sys 2.0.0-rc.12 не предоставляет prebuilt ONNX Runtime для `armv7-linux-androideabi` и `x86_64-linux-android` (ошибка build script) — релиз собирается только под arm64: `ANDROID_NDK_HOME=~/Android/Sdk/ndk/28.2.13676358 flutter build apk --release --target-platform android-arm64`. `build.rs` пакета требует `ANDROID_NDK_HOME`/`ANDROID_NDK_ROOT` (ищет libunwind.a). Play требует 64-bit с 2019 — arm64 покрывает Play-совместимые устройства; x86_64-эмуляторы и 32-bit устройства этот APK не поддерживает.
- **Alternatives considered:**
  - (A) Остаться на Kokoro — отклонено владельцем: RTF ~3.48 неприемлем для реального времени.
  - (B) 3 модели (lessac/amy/alba) — отклонено владельцем ради размера APK; 2 модели, остальные id — алиасы.
  - (C) piper_tts 0.0.1 (Mobile-Artificial-Intelligence, 2024) — отклонён: устарел, нет iOS.
  - (D) sherpa_onnx — отклонён: тяжелее интеграция, espeak-ng-data.
- **Consequences:** ожидаемый RTF ~0.25 (QA на устройстве); APK: −102 МБ Kokoro-ассетов − ORT .so (~86 МБ uncompressed) + ~126 МБ Piper-моделей + `libdart_piper_tts_native.so` 37.7 МБ (arm64, g2p+ORT внутри); итоговый APK **187 272 352 Б (187.3 МБ, arm64-only)** — цель <200 МБ достигнута; на 32-bit/x86_64 устройства не установится (мелкие .so других плагинов остались в APK, но движок и Piper — arm64). Модели копируются в application support (~126 МБ на диске устройства, один раз); скорость работает через конфиг; цифры/спецсимволы не фонемизируются, гетеронимы могут читаться неверно (README пакета) — долг BL-161; deep/fast/slow звучат одинаково — долг BL-161. Первая сборка требует Rust + сеть (ort качает prebuilt ONNX Runtime, git-зависимость epitran.rs) и `ANDROID_NDK_HOME`.
- **Open questions:** фактический RTF/качество на устройстве владельца; поддержка x86_64-эмуляторов потребует ort-tract или сборки ORT из исходников (решение владельца, вне scope).

### ADR-068: Distinct Piper voice per shop item (five models)
- **Status:** Proposed
- **Date:** 2026-12-15
- **Context:** Phase 70 оставила deep/fast/slow алиасами lessac (2 модели ради размера APK) — долг BL-161: товары звучали одинаково. Владелец: 5 реально разных голосов. Разведка HuggingFace (CDN content-length + конфиги): «low» в rhasspy/piper-voices не экономит размер — lessac-low = 63 201 294 Б, байт-в-байт как lessac-medium; tier меняет только sample rate (16 кГц low / 22.05 кГц medium). ryan-low/amy-low = 63 104 526 Б против medium 63 221 984 Б (+0.1 МБ). en_US-kristin-low не существует (404); kristin-medium = 63 531 379 Б.
- **Decision:**
  - 5 моделей medium в `assets/tts/piper/`: lessac (Standard, 0), ryan (Adam, 150), amy (Bella, 120), alba (Emma British, 200), kristin (Sarah, 100) — у каждого товара уникальная data `voice:<id>`; id и цены не менялись (инвентарь/purchasesAll целы).
  - medium вместо low: та же цена по размеру, лучше звук (22.05 кГц) — для учебного приложения разборчивость важнее; выбор подтверждён владельцем.
  - `piperVoiceIds` = 5; сервис/VO/экраны не менялись (модель грузится из data через equippedVoiceProvider, regex TtsVoice уже принимает medium). pubspec не менялся (директория ассетов зарегистрирована целиком).
  - kristin-low отсутствует → kristin-medium (первый выбор владельца по голосу).
- **Alternatives considered:**
  - (A) low-версии ryan/amy — отклонены: размер тот же (+0.1 МБ за medium), звук 16 кГц хуже.
  - (B) hfc_female-medium для Sarah — запасной вариант (63 221 984 Б, есть); kristin-medium доступен и предпочтён владельцем.
  - (C) On-demand загрузка голосов / Play Asset Delivery — отклонены в этой фазе: ломают offline-first, отдельный ADR.
  - (D) Оставить 2 модели — отклонено владельцем: товары должны звучать по-разному.
- **Consequences:** APK **362 381 017 Б (362.4 МБ, arm64-only)** против 187.3 МБ в Phase 70 — рост ×1.94 принят владельцем; 5 моделей ≈ 316.4 МБ ассетов; на устройстве до ~316 МБ в application support после использования всех голосов (копия по первому требованию, разово); нативная библиотека та же (37.7 МБ). Для Google Play базовый лимит загрузки ~200 МБ — потребуется Play Asset Delivery (модели как asset packs) или сокращение набора/качества (отдельное решение владельца).
- **Open questions:** фактическое звучание/разборчивость 5 голосов на устройстве — QA владельца; дистрибуция через Play при 362 МБ (PAD или сокращение бюджета, решение владельца).

### ADR-069: Piper configs must have single-char phoneme_id_map keys
- **Status:** Proposed
- **Date:** 2026-12-15
- **Context:** Phase 71 на устройстве: «Ошибка загрузки модели: … invalid value: string "ai", expected a character at line 1 column 1840». Диагноз по исходникам: Rust-ядро dart_piper_tts 0.2.6 (config.rs) `phoneme_id_map: HashMap<char, Vec<i64>>` — ключ строго один Unicode-символ. Конфиги ryan/amy/alba (166 ключей, новое поколение обучения piper) содержат атомарные дифтонги aɪ/aʊ/ɔɪ/eɪ/oʊ → serde падает; «ai» в тексте ошибки = aɪ (ɪ потерялся при цитировании), колонка 1840 = двоеточие после ключа aɪ в производном minified-конфиге (байтовая симуляция jsonEncode + length_scale double). Сломан и British (alba); lessac (154 ключа) и kristin (157) работают. Фонемизатор пакета выдаёт разложенные последовательности (lessac звучит корректно) — модели с атомарными дифтонгами несовместимы и по произношению; правка конфигов (удаление ключей) не лечит. Новых версий пакета нет (0.2.6/0.5.2, 2026-06-23; upstream-репозиторий не обновлялся с релиза).
- **Decision:**
  - **Инвариант ассетов:** каждый bundled-конфиг имеет только односимвольные ключи phoneme_id_map (контракт Rust char) и dataset == имя голоса из id. Закреплён host-тестами (runes.length==1; dataset match) — регрессия ловится до сборки.
  - Замены (скан конфигов HuggingFace, вариант A1 владельца): Adam→`en_US-norman-medium` (63 531 379 Б), Bella→`en_US-ljspeech-medium` (63 531 379 Б), Emma British→`en_GB-southern_english_female-low` (63 104 526 Б, 130 ключей, 16 кГц, женский британский). **Phase 73:** исходный выбор `en_GB-cori-high` (114 219 352 Б) превысил лимит GitHub 100 МБ на файл при пуше; `cori-medium` и все en_GB medium несовместимы (166 ключей, дифтонги; скан всех 9 датасетов), совместимые en_GB low — только alan и southern_english_female. ryan/amy/alba удалены. Standard (lessac) и Sarah (kristin) без изменений. id/цены/имена товаров не менялись (инвентарь цел).
  - `TtsVoice.parse` допускает подчёркивания в имени голоса (`[a-z]+(?:_[a-z]+)*`): southern_english_female (Phase 73).
  - Новые модели: 157-ключевой набор (как у работающего kristin), 22050 Гц; cori — high quality.
- **Alternatives considered:**
  - (A2) bryce-medium в British-слот + переименование товара — отклонено владельцем: теряется британский акцент.
  - (B) Правка конфигов (удаление/разбиение дифтонгов) — отклонено: модели обучены на атомарных дифтонгах, фонемизатор выдаёт разложенные последовательности — произношение ломается.
  - (C) Новый пакет/версия с поддержкой многобуквенных ключей — недоступно: 0.2.6/0.5.2 последние, upstream без фиксов; git-зависимость не проверена.
  - (D) Временные алиасы на lessac/kristin (Phase 70) — отклонено: владелец хочет 5 разных голосов.
  - (E) Git LFS для cori-high (22.05 кГц) — отклонено: меняет workflow репозитория, требует настройки/квоты LFS владельцем.
  - (F) alan-low — отклонено владельцем: вероятный мужской голос под именем «Emma British»; southern_english_female-low сохраняет женский британский.
- **Consequences:** APK **362 562 383 Б (362.6 МБ, arm64-only)**; все файлы <100 МБ — пуш в GitHub разблокирован (незапушенный коммит Phase 72 amend'нут, большой blob не попадает в историю). Британский голос — 16 кГц (low): компромисс качества ради лимита GitHub и совместимости; остальные 4 — 22.05 кГц. Все 5 голосов — разные дикторы: lessac (F US), norman (M US), ljspeech (F US), southern_english_female (F GB), kristin (F US). Версия приложения 1.75.0+75. Произношение новых голосов — QA на устройстве.
- **Open questions:** звучание/разборчивость norman/ljspeech/southern_english_female (16 кГц) на устройстве владельца; дистрибуция Play при ~363 МБ (PAD или сокращение бюджета).

### ADR-070: Sheet close stops playback without engine dispose; voice avatars and male voices
- **Status:** Proposed
- **Date:** 2026-12-15
- **Context:** После Phase 70–73 закрытие шторки предпросмотра звало disposeNow() (политика Phase 68): движок уничтожался, и следующий «Прослушать» заново грузил 63-МБ модель — долгое ожидание. Все голоса в магазине выглядели одинаково (одна иконка record_voice_over). Мужских голосов был 1 из 5.
- **Decision:**
  - **Lifecycle (разворот Phase 68 решением владельца):** dispose() шторки зовёт только stop(); движок освобождается idle-таймаутом 60 с после последнего speak или disposeNow при paused/detached (main.dart). ttsProvider — обычный Provider (keepAlive, не autoDispose): сервис и таймер переживают шторку (тест идентичности инстанса). Повторный speak в пределах idle не переинициализирует движок (кэш LocalPiperEngine по модели).
  - **Аватарки:** VoiceAvatar (presentation/widgets) — CircleAvatar + уникальная Material-иконка + фиксированный цвет по id товара (7 пар + fallback Icons.person); белая иконка контрастна в обеих темах. Вычисление в UI, а не поле в ShopItem: domain не зависит от Flutter. Подключён в карточке ShopScreen и шторке (ключи shop-card-voice-<id>/shop-preview-voice сохранены). Остальные категории уже уникальны по data — не тронуты.
  - **+2 мужских голоса:** voice_bryce «Брайс» 180 → en_US-bryce-medium (157 ключей, 22.05 кГц); voice_danny «Дэнни» 220 → en_US-danny-low (130 ключей, 16 кГц). joe-medium отклонён: 166 ключей с дифтонгами (несовместим, Phase 72). Новые id — инвентарь/purchasesAll не ломаются; каталог 47, piperVoiceIds 7; инвариант односимвольных ключей (ADR-069) проверен тестами для всех 7.
- **Alternatives considered:**
  - (A) Оставить dispose при закрытии — отклонено владельцем: повторная загрузка 63 МБ на каждый «Прослушать».
  - (B) Уменьшить idle до 45 с — не потребовалось: 60 с сохранены.
  - (C) Аватарки-инициалы — отклонено владельцем в пользу иконок+цвета.
  - (D) Поле icon в ShopItem — отклонено: Flutter-тип в domain запрещён.
- **Consequences:** повторный «Прослушать» в пределах 60 с быстрый (модель в памяти); память активной сессии держится до idle/фона (компромисс скорость/память, выбор владельца). APK **479 325 091 Б (479.3 МБ, arm64)**: 7 моделей ~443 МБ ассетов; все файлы <100 МБ — GitHub Release ок; Play ~200 МБ — PAD/AAB позже. purchasesAll требует 47 покупок. danny — 16 кГц.
- **Open questions:** QA на устройстве: скорость повторного «Прослушать», звучание bryce/danny, аватарки в обеих темах.

### ADR-071: Voice input in chat via system speech recognizer (speech_to_text)
- **Status:** Proposed
- **Date:** 2026-12-15
- **Context:** Владелец: диктовка сообщений Маффину вместо набора. Выбор пакета по pub.dev API + исходникам: speech_to_text 7.5.0 (2026-09-14, SDK ^3.12/Flutter >=3.44 — совместим с 3.47.9; Android/iOS/macOS/web/Windows). Системный распознаватель: на Android может использовать Google Speech Services (сеть), на iOS — SFSpeechRecognizer. Чат — онлайн-фича (AI-прокси ADR-019), учебный цикл остаётся офлайн.
- **Decision:**
  - Зависимость `speech_to_text ^7.5.0`. Порт `SpeechInputPort` (core/stt) + адаптер `SpeechToTextEngine` + `speechInputProvider` (обычный Provider, keepAlive) — паттерн TTS: presentation не знает о плагине, тесты подменяют фейк.
  - prepare() = initialize плагина (сам запрашивает разрешение микрофона); false → различение через hasPermission: отказ → SnackBar «в настройках», недоступно → SnackBar «недоступно». listen: dictation, partialResults (дефолт true), cancelOnError; язык — локаль устройства (диктовка вопросов на русском).
  - UI: mic-кнопка рядом с send (idle/listening/error-иконки + tooltip); partial-текст в контроллер (набранная база сохраняется и дописывается), финальный текст редактируем; повторный тап → stop; отправка во время диктовки → stop; dispose → stop + флаг _disposed (колбэки не зовут setState на defunct-элементе: mounted во время dispose ещё true).
  - Android: RECORD_AUDIO + `<queries>` для android.speech.RecognitionService (манифест плагина пуст; при targetSdk ≥ 30 без queries распознаватель не виден). iOS: NSMicrophoneUsageDescription + NSSpeechRecognitionUsageDescription.
- **Alternatives considered:**
  - (A) onDevice: true — отклонено в этой фазе: зависит от устройства/языка, системный дефолт надёжнее; владелец выбрал системный.
  - (B) Whisper/локальные модели — отклонено: вес/скорость/интеграция, системный recognizer уже на устройстве.
  - (C) BLUETOOTH_CONNECT для гарнитур — опционально по README, не добавлено (долг).
- **Consequences:** диктовка работает там, где есть системный распознаватель; на устройствах без Google-сервисов — понятный SnackBar. Сеть возможна (системный сервис) — только в чате, учебный цикл офлайн. Первый запрос разрешения — через initialize; постоянный отказ не переспрашивается (ограничение ОС) → «в настройках». APK 479 325 635 Б (+~0.5 КБ к Phase 74). iOS-сборка не проверялась (macOS, долг Phase 6c).
- **Open questions:** QA на устройстве: запрос разрешения, качество распознавания ru/en, partial-текст; гарнитуры (BLUETOOTH_CONNECT) — при необходимости.

### ADR-072: Image messages in chat via Worker vision (chat_vision)
- **Status:** Proposed
- **Date:** 2026-12-15
- **Context:** Владелец: отправка фото Маффину (Vision через DeepSeek deepseek-flash). Worker уже поддерживает type chat_vision (вход word + imageBase64 data-URL, выход message). image_picker уже зависимость (аватары, ^1.1.0 → 1.2.4) — новые пакеты не добавляются.
- **Decision:**
  - **БД v26:** `chat_messages.image_path TEXT NULL`; миграция `if (from < 26)` с PRAGMA-гардом (идемпотентность addColumn, паттерн v25); `ChatMessage.imagePath` (String?, equality/hashCode); маппинг DriftChatRepository; тесты v25→v26 + roundtrip.
  - **Хранилище:** `ChatImageStoragePort` + `ChatImageStorage` — копия в `applicationSupport/chat_images/<timestamp>_<random>.<ext>` (без uuid-зависимости — паттерн AvatarStorage; расширение сохраняется для MIME); в БД только путь, изображения не в export-снимке; кэш пикера временный — копия переживает очистку.
  - **Пикер:** `ChatImagePickerPort` + `PluginChatImagePicker` (imageQuality 80, maxWidth 1024 — vision-запрос укладывается в таймаут и лимит base64); sheet «Камера»/«Галерея»; в тестах фейки (реальный файловый IO не завершается в FakeAsync-зоне testWidgets — порт хранилища + фейк; кодирование проверяется через runAsync).
  - **Кодирование:** `encodeImageAsDataUrl` через Isolate.run (2–5 МБ не фризит UI), MIME по расширению (jpg/png/webp), лимит 5 МБ → ImageTooLargeException → SnackBar.
  - **AiClient.sendVisionMessage(text, imageBase64):** POST {type: chat_vision, word, imageBase64}, таймаут 40 с (≥35 по ТЗ); non-200 (503/500/504/413) → AiException с текстом Worker (error/message из тела), fallback generic+statusCode.
  - **SendChatMessage:** опциональные imagePath/imageBase64; vision-ветка без истории (контракт Worker); сообщение пользователя сохраняется до сети, ответ ассистента — обычный текст.
  - **UI:** скрепка chat-attach-button рядом с микрофоном; превью 60×60 с крестиком; дефолтная подпись «Опиши изображение и помоги с английским» (ru/en) при пустом поле; пузырь пользователя — миниатюра 160 + подпись (errorBuilder); при ошибке отправки превью+текст остаются для повтора.
  - **Разрешения:** Android CAMERA, READ_MEDIA_IMAGES (33+), READ_EXTERNAL_STORAGE maxSdk 32; iOS NSCameraUsageDescription + NSPhotoLibraryUsageDescription.
- **Alternatives considered:**
  - (A) uuid-имя файла — отклонено: новая зависимость ради именования; timestamp+random уникален (паттерн AvatarStorage).
  - (B) maxWidth 1600 — отклонено по ТЗ: base64 велик для таймаута/лимита Worker.
  - (C) Ссылка на кэш пикера вместо копии — отклонено: кэш очищается, сообщение потеряет изображение.
  - (D) Изображение в контексте последующих текстовых сообщений — не в контракте Worker (chat_vision разовый), не реализовано.
- **Consequences:** APK 479 391 531 Б (+66 КБ — image_picker уже бандлился); схема v26; vision — сеть только по явной отправке (чат онлайн-фича, учебный цикл офлайн); изображения device-local (после импорта на другом устройстве — fallback-иконка); лимит 5 МБ. iOS-сборка не проверялась (macOS).
- **Open questions:** QA на устройстве: разрешения, камера/галерея, качество и задержка vision-ответа (deepseek-flash), контракт chat_vision.

### ADR-073: TTS playback of assistant chat replies (speakText, markdown stripping)
- **Status:** Proposed
- **Date:** 2026-12-15
- **Context:** Владелец: кнопка «Прослушать» у ответов Маффина (Phase 76b). PiperTtsService (Phase 70–74) озвучивает только через `speak` с in-flight guard (повторный тап игнорируется); ответы ассистента содержат Markdown и бывают длинными — один вызов синтеза перегружает движок. Phase 76c (голосовой режим) потребует те же очистку текста и пересчёт скорости.
- **Decision:**
  - **Контракт:** `TtsService.speakText(text, {voiceId, speed})` — новый метод интерфейса (изменение контракта); `FakeTtsService` обновлён. `speak` и его guard (Phase 68) не меняются.
  - **Generation-stop:** счётчик поколений в PiperTtsService; `speakText` увеличивает его, останавливает движок и ждёт предыдущий in-flight; цикл предложений проверяет поколение после каждого await. `stop()` и `disposeNow()` тоже инвалидируют поколение — остаток текста не произносится после остановки. Idle-dispose 60 с и ленивая загрузка сохранены.
  - **Публичные хелперы (pure Dart, для 76b/76c):** `lib/core/tts/tts_text.dart` — `stripMarkdownForTts` (изображения → alt, ссылки → text, ограждения ```/~~~ и inline-код снимаются с сохранением содержимого, заголовки/цитаты/маркеры списков `- * + 1. 1)` убираются, маркеры `* _ # ~~` и обратные кавычки удаляются) и `splitTtsSentences` (границы `. ! ?` перед пробелом + переносы строк, пунктуация сохраняется); `lib/core/tts/tts_speed.dart` — `ttsLengthScale` (скорость приложения 0.1..1.0 ×2 clamp 0.5..2.0 → 1/rate, логика Phase 70) и `ttsDefaultSpeed`.
  - **Синтез:** очистка → сплит → один `loadVoice` → последовательный `engine.speak` по предложениям. Скорость — `settings.ttsSpeed`, голос — `equippedVoiceProvider` (паттерн word_card: UI разрешает провайдеры и передаёт значения; сервис о Riverpod не знает). Очистка — единая точка внутри `speakText`: UI передаёт `message.content` как есть.
  - **UI:** состояние `_speakingMessageId` на экране (пузыри ListView перерабатываются при скролле — состояние в пузыре сбрасывалось бы); IconButton `message-tts-button-<id>` (`Icons.volume_up` / busy `Icons.stop`) только у assistant с непустым текстом, внизу пузыря; повторный тап — `stop()`; dispose экрана — `stop()` без `disposeNow` (Phase 74); ошибка — лог + SnackBar `ttsErrorDetail`. +2 ключа S (`chat.ttsListenTooltip`, `chat.ttsStopTooltip`).
  - **Наивный сплиттер принят владельцем:** аббревиатуры («e.g.», «Mr.») считаются концом предложения; десятичные числа («3.14») не режутся (после точки нет пробела). `_` внутри слов (snake_case) тоже удаляется стриппером.
- **Alternatives considered:**
  - (A) Очистка Markdown в UI перед вызовом — отклонено владельцем: дублирование логики, 76c потребовал бы свой вызов стриппера; единая точка внутри сервиса.
  - (B) Синтез всего ответа одним вызовом — отклонено: длинный текст перегружает движок, отмена только целиком.
  - (C) Флаг в `speak` вместо нового метода — отклонено: у `speak` семантика guard (повторный тап игнорируется), у озвучки ответа — generation-stop (новый тап отменяет предыдущую); смешение в одном методе запутывает контракт.
- **Consequences:** новых зависимостей нет; размер APK не меняется; `FakeTtsService` — единственный фейк интерфейса, обновлён. Краевой случай: `speakText` во время загрузки модели в `speak` (карточка слова) ждёт завершения предыдущего вызова — `stop` не прерывает `loadVoice`; экраны разные, случай редкий (принят владельцем). Цифры/спецсимволы не фонемизируются — существующий долг BL-161.
- **Open questions:** QA на устройстве: длинные ответы, отмена повторным тапом, скорость из настроек, звучание очищенного Markdown.

### ADR-074: Voice chat mode (push-to-talk, auto-send, auto-TTS, status UI)
- **Status:** Proposed
- **Date:** 2026-12-15
- **Context:** Владелец: голосовой режим чата по референсу голосового ассистента — крупный Маффин/статус, кнопка «зажми, чтобы говорить», состояния «Ваш ход / Слушаю / Думаю / Отвечаю». STT (75a), TTS-кнопка (76b) и typewriter (64b) уже есть; режим должен сохраняться между запусками и не включать автоповедение в текстовом режиме.
- **Decision:**
  - **БД v27:** `user_settings.voice_mode BOOLEAN NOT NULL DEFAULT false`; миграция `if (from < 27)` с PRAGMA-гардом (паттерн v25/v26); `UserSettings.voiceMode` (copyWith/==/hashCode), маппер. **Экспорт не меняется**: voiceMode не входит в снимок — прецедент appThemeMode/hasSeenOnboarding (UI-режим не переносится между устройствами).
  - **Режим:** переключатель в AppBar (`chat-voice-mode-toggle`, keyboard/record_voice_over) — локальное состояние + персист через `settingsRepository.save(copyWith)` + invalidate settingsProvider (паттерн settings_screen). `initialContext` (вопрос с карточки слова) форсирует текстовый режим на это открытие, настройка не меняется. Выключение режима во время слушания/озвучки останавливает STT и TTS.
  - **STT-контракт:** `SpeechInputPort.start` + опциональные `listenFor`/`pauseFor` (проверено по исходникам speech_to_text_platform_interface 2.5.0); движок передаёт их в SpeechListenOptions. Текстовый режим (75a) передаёт null — поведение без изменений. Голосовой захват: listenFor 30 с, pauseFor 2 с (страховка от «зажал навсегда» и автостоп по паузе).
  - **Push-to-talk:** GestureDetector onTapDown/onTapUp/onTapCancel: нажатие — prepare/start (гонка «отпустил во время prepare» — флаг, сессия не начинается), отпускание — stop → финальный текст → автоотправка на onDone по последнему полученному тексту. Нажатие во время озвучки прерывает её. «Стоп» (`chat-voice-stop`) прерывает и озвучку, и слушание; при прерванном слушании автоотправка отменяется (флаг). Пустое распознавание — SnackBar «Речь не распознана», отправки нет.
  - **Автоотправка/автоозвучка:** ядро `_sendText` общее для кнопки и голосового режима; после успешного ответа в голосовом режиме — `_speakMessage` (тот же `speakText` 76b: очистка Markdown и скорость settings.ttsSpeed не дублируются), статус «Отвечаю…». В текстовом режиме автоповедения нет: диктовка остаётся в поле (75a), озвучка только по кнопке (76b).
  - **UI:** в голосовом режиме шапка — крупный AiAvatar (96, talking при запросе/озвучке) + статус (`chat-voice-status`: Слушаю… → Думаю… → Отвечаю… → Ваш ход) + распознанный текст (`chat-voice-partial`); панель — одна круглая PTT-кнопка 96 + «Стоп», поле/скрепка/микрофон/отправка скрыты (без дублей). Ошибки STT/TTS/сети — SnackBar, возврат в «Ваш ход». +9 ключей S (ru/en).
- **Alternatives considered:**
  - (A) Tap-to-start/tap-to-stop вместо удержания — отклонено: плагин поддерживает произвольные start/stop, удержание реализуемо (GestureDetector); pauseFor оставлен страховкой.
  - (B) voiceMode в export-снимке — отклонено владельцем: прецедент appThemeMode, версия снимка не растёт.
  - (C) Отдельный экран голосового ассистента — отклонено: режим внутри ChatScreen сохраняет историю, сессии и достижения; меньше дублирования.
- **Consequences:** схема v27 (аддитивная, DEFAULT false — безопасна; даунгрейд не проверялся, существующий open question); новых зависимостей нет; `FakeSpeechInput` записывает listenFor/pauseFor. Реальное поведение распознавателя после stop() (финал может прийти последним partial) и первый запрос разрешения при удержании — QA на устройстве за владельцем.
- **Open questions:** QA на устройстве: удержание/отпускание, автостоп по паузе, автоотправка/автоозвучка, статусы, прерывание «Стоп», первый запрос разрешения.

## Реестр

| ID | Название | Status |
|---|---|---|
| ADR-001 | Core stack | Accepted |
| ADR-002 | Persistence: Drift vs Isar | Accepted |
| ADR-003 | Domain layer location | Accepted |
| ADR-004 | WordStatus source of truth | Accepted |
| ADR-005 | ReviewLog append-only + replaceAll for import | Accepted |
| ADR-006 | Flutter bootstrap | Accepted |
| ADR-007 | Package versions at Phase 2a | Accepted |
| ADR-008 | Generated files committed | Accepted |
| ADR-009 | ReviewLogId generation | Accepted |
| ADR-010 | Undo semantics | Accepted |
| ADR-011 | RecordReview returns outcome | Accepted |
| ADR-012 | TTS and notifications architecture | Accepted |
| ADR-013 | Reset progress semantics | Accepted |
| ADR-014 | Export/Import MVP via clipboard | Accepted |
| ADR-015 | Streak freeze semantics | Accepted |
| ADR-016 | Sentry crash reporting | Accepted |
| ADR-017 | Local notifications | Accepted |
| ADR-018 | TTS migration to stts | Accepted |
| ADR-019 | AI associations via proxy | Accepted |
| ADR-020 | Error Hunter contract | Accepted |
| ADR-021 | Analytics — read-only dashboard | Accepted |
| ADR-022 | Cloud sync via Supabase (optional, manual) | Accepted |
| ADR-023 | CEFR level (A0–C2) for words and for the user | Accepted |
| ADR-024 | Duplicate prevention | Accepted |
| ADR-025 | Cloze Test architecture | Accepted |
| ADR-026 | Weak words review | Accepted |
| ADR-027 | Word Scramble | Accepted |
| ADR-028 | Listening Dictation + SRS integration | Accepted |
| ADR-029 | UI dependencies | Accepted |
| ADR-030 | Daily Challenge | Accepted |
| ADR-031 | Homonyms via duplicate terms | Accepted |
| ADR-032 | Challenge Streak | Accepted |
| ADR-033 | Smart Review | Accepted |
| ADR-034 | Custom categories | Accepted |
| ADR-035 | Achievements | Accepted |
| ADR-036 | Word Match (memory game) | Accepted |
| ADR-037 | Typing Speed | Accepted |
| ADR-038 | Phrasebook | Accepted |
| ADR-039 | Reading Mode | Accepted |
| ADR-041 | Chat with AI bot | Accepted |
| ADR-042 | Error Helper | Accepted |
| ADR-043 | Localization strategy | Accepted |
| ADR-044 | User profile customization | Accepted |
| ADR-045 | Seed content versioning and reseed | Proposed |
| ADR-046 | Chat sessions (history drawer) | Proposed |
| ADR-047 | Markdown rendering of assistant responses | Proposed |
| ADR-048 | Confirmed word add with learning status | Proposed |
| ADR-049 | Word parse UX: single sheet, status action, POS glossary | Proposed |
| ADR-050 | Economy foundation: coins wallet, inventory, shop catalog, rewards | Proposed |
| ADR-051 | Shop storefront: inventory repository, purchase flow, equip | Proposed |
| ADR-052 | Applying shop customization: theme, font, text color, avatar frame | Proposed |
| ADR-053 | Achievement economy: rewards, game sessions, totalEarned, theme mode | Proposed |
| ADR-054 | Achievement catalog expansion to 120 | Proposed |
| ADR-055 | Shop catalog expansion to 40 items (10 per category) | Proposed |
| ADR-056 | Shop item preview with temporary try-on | Proposed |
| ADR-057 | Local-only shop preview | Proposed |
| ADR-058 | Chat-style preview for font and text color | Proposed |
| ADR-059 | Fullscreen theme preview dialog and dialog-wide font styling | Proposed |
| ADR-060 | Working system fonts in shop catalog and font data format | Proposed |
| ADR-061 | Custom TTF fonts from assets and shop UI fixes | Proposed |
| ADR-062 | Word-wrapping code blocks in assistant markdown | Proposed |
| ADR-063 | TTS voices shop and return to flutter_tts | Proposed |
| ADR-064 | Offline neural TTS (Kokoro) with embedded voices | Proposed |
| ADR-065 | Kokoro engine isolate, idle dispose and OOM mitigations | Proposed |
| ADR-066 | Worker-isolate ServicesBinding for Kokoro init (rootBundle fix) | Proposed |
| ADR-067 | Piper TTS replaces Kokoro (fast offline synthesis) | Proposed |
| ADR-068 | Distinct Piper voice per shop item (five models) | Proposed |
| ADR-069 | Piper configs must have single-char phoneme_id_map keys | Proposed |
| ADR-070 | Sheet close stops playback without engine dispose; voice avatars and male voices | Proposed |
| ADR-071 | Voice input in chat via system speech recognizer (speech_to_text) | Proposed |
| ADR-072 | Image messages in chat via Worker vision (chat_vision) | Proposed |
| ADR-073 | TTS playback of assistant chat replies (speakText, markdown stripping) | Proposed |
| ADR-074 | Voice chat mode (push-to-talk, auto-send, auto-TTS, status UI) | Proposed |
