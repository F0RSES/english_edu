import 'package:english_edu/core/text/plural.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/domain/value_objects/achievement_type.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/daily_challenge_type.dart';

/// Простые строки для локализации. Ключ → перевод.
///
/// При добавлении новой строки — обязательный перевод на оба языка.
/// Неизвестный ключ возвращается как есть — fallback для отладки.
/// Параметризованные строки хранятся с плейсхолдерами (`{n}`, `{a}`, `{b}`
/// и именными) и подставляются в методах, а не конкатенацией в UI.
final class S {
  const S._();

  static String _t(String key, AppLanguage lang) =>
      _data[key]?[lang.code] ?? key;

  // --- Общие ---
  /// Вкладка и заголовок «Главная».
  static String home(AppLanguage l) => _t('home', l);

  /// Вкладка и заголовок «Словарь».
  static String dictionary(AppLanguage l) => _t('dictionary', l);

  /// Вкладка и заголовок «Профиль».
  static String profile(AppLanguage l) => _t('profile', l);

  /// Заголовок настроек и tooltip шестерёнки.
  static String settings(AppLanguage l) => _t('settings', l);

  /// Tooltip кнопки «Назад».
  static String back(AppLanguage l) => _t('back', l);

  /// Надпись кнопки старта урока.
  static String startLesson(AppLanguage l) => _t('startLesson', l);

  /// Слово «слов» в строках счётчиков.
  static String words(AppLanguage l) => _t('words', l);

  /// Заголовок секции «Обучение» на главной (Phase 34).
  static String sectionStudy(AppLanguage l) => _t('section.study', l);

  /// Заголовок секции «Тренировки» на главной (Phase 34).
  static String sectionGames(AppLanguage l) => _t('section.games', l);

  /// Кнопка «Проверить».
  static String check(AppLanguage l) => _t('check', l);

  /// Кнопка «Далее».
  static String next(AppLanguage l) => _t('next', l);

  /// Сообщение «Неверно».
  static String incorrect(AppLanguage l) => _t('incorrect', l);

  /// Сообщение «Верно!».
  static String correct(AppLanguage l) => _t('correct', l);

  /// Заголовок листа помощника.
  static String explain(AppLanguage l) => _t('explain', l);

  /// Кнопка «Отмена».
  static String cancel(AppLanguage l) => _t('cancel', l);

  /// Кнопка «Повторить».
  static String retry(AppLanguage l) => _t('retry', l);

  /// Плейсхолдер загрузки.
  static String loading(AppLanguage l) => _t('loading', l);

  /// Ошибка сохранения настроек.
  static String saveFailed(AppLanguage l) => _t('saveFailed', l);

  /// Tooltip кнопки выбора языка.
  static String language(AppLanguage l) => _t('language', l);

  /// Флаг языка для кнопки в AppBar (Phase 28a).
  static String flagFor(AppLanguage l) => l == AppLanguage.ru ? '🇷🇺' : '🇬🇧';

  /// Tooltip селектора уровня.
  static String levelTooltip(AppLanguage l) => _t('levelTooltip', l);

  /// Надпись «Помощник» (FAB и профиль).
  static String assistant(AppLanguage l) => _t('assistant', l);

  // --- Главная ---
  /// Кнопка «Сложные (N)».
  static String weakWords(int count, AppLanguage l) =>
      _t('weakWords', l).replaceFirst('{n}', '$count');

  /// Кнопка «Smart (N)».
  static String smartReview(int count, AppLanguage l) =>
      _t('smartReview', l).replaceFirst('{n}', '$count');

  /// Подзаголовок кнопки при пустой очереди.
  static String allWordsLearned(AppLanguage l) => _t('allWordsLearned', l);

  /// Счётчик «N слов» с плюрализацией.
  static String wordCount(int count, AppLanguage l) =>
      '$count ${_wordForm(count, l)}';

  /// Название плитки игры по ключу.
  static String gameTitle(String game, AppLanguage l) => _t('game.$game', l);

  /// Название игры «Собери предложение» (Phase 35).
  static String gameSentenceBuilder(AppLanguage l) =>
      _t('game.sentenceBuilder', l);

  // --- Серия ---
  /// Призыв начать серию при нуле.
  static String streakStart(AppLanguage l) => _t('streak.start', l);

  /// «N дней подряд» с плюрализацией.
  static String daysInARow(int count, AppLanguage l) =>
      '${_dayForm(count, l)} ${_t('streak.inARow', l)}';

  /// Поздравление с 7 днями.
  static String milestone7(AppLanguage l) => _t('streak.milestone7', l);

  /// «🔥 N дней! Огонь» для вех 30/100.
  static String milestoneFire(int days, AppLanguage l) =>
      _t('streak.milestoneFire', l).replaceFirst('{n}', '$days');

  /// Поздравление с годом серии.
  static String milestone365(AppLanguage l) => _t('streak.milestone365', l);

  /// Остаток до первой вехи.
  static String untilMilestone(int remaining, AppLanguage l) => _t(
    'streak.until',
    l,
  ).replaceFirst('{n}', '$remaining ${_dayForm(remaining, l)}');

  /// Бейдж использованной заморозки.
  static String freezeUsed(AppLanguage l) => _t('streak.freezeUsed', l);

  // --- Дневная цель ---
  /// «A / B слов сегодня».
  static String wordsToday(int done, int total, AppLanguage l) => _t(
    'goal.wordsToday',
    l,
  ).replaceFirst('{a}', '$done').replaceFirst('{b}', '$total');

  // --- Ежедневное задание ---
  /// Текст задания дня по типу.
  static String challengeLabel(DailyChallengeType type, AppLanguage l) =>
      _t('challenge.${type.name}', l);

  /// Кнопка «Забрать +N XP».
  static String claimReward(int xp, AppLanguage l) =>
      _t('challenge.claim', l).replaceFirst('{n}', '$xp');

  /// Отметка выполненного задания.
  static String challengeDone(AppLanguage l) => _t('challenge.done', l);

  /// Ошибка получения награды.
  static String claimFailed(AppLanguage l) => _t('challenge.claimFailed', l);

  /// «Серия: N дней».
  static String challengeStreak(int days, AppLanguage l) => _t(
    'challenge.streak',
    l,
  ).replaceFirst('{n}', '$days ${_dayForm(days, l)}');

  /// «Лучший: N».
  static String bestStreak(int days, AppLanguage l) =>
      _t('challenge.best', l).replaceFirst('{n}', '$days');

  /// SnackBar «+N XP».
  static String xpGained(int xp, AppLanguage l) =>
      _t('xp.gained', l).replaceFirst('{n}', '$xp');

  // --- Профиль ---
  /// Подпись профиля по умолчанию.
  static String learner(AppLanguage l) => _t('profile.learner', l);

  /// «Уровень: X» в профиле.
  static String levelLabel(String level, AppLanguage l) =>
      _t('profile.level', l).replaceFirst('{level}', level);

  /// Метрика «Серия».
  static String statStreak(AppLanguage l) => _t('profile.streak', l);

  /// Метрика «Слов».
  static String statWords(AppLanguage l) => _t('profile.words', l);

  /// Метрика «XP».
  static String statXp(AppLanguage l) => _t('profile.xp', l);

  /// «Достижения (A/B)».
  static String achievementsHeader(int unlocked, int total, AppLanguage l) =>
      _t(
        'profile.achievements',
        l,
      ).replaceFirst('{a}', '$unlocked').replaceFirst('{b}', '$total');

  /// Ссылка «Все >».
  static String allAchievements(AppLanguage l) => _t('profile.all', l);

  /// Tooltip кнопки «все достижения» в профиле (Phase 28a).
  static String allAchievementsTooltip(AppLanguage l) =>
      _t('profile.allAchievementsTooltip', l);

  /// Заглушка пустых достижений.
  static String noAchievements(AppLanguage l) =>
      _t('profile.noAchievements', l);

  // --- Профиль: никнейм и аватар (Phase 28c, ADR-044) ---
  /// Tooltip карандаша на аватаре и заголовок листа выбора.
  static String changeAvatar(AppLanguage l) => _t('profile.changeAvatar', l);

  /// Пункт листа: удалить фото аватара.
  static String removeAvatar(AppLanguage l) => _t('profile.removeAvatar', l);

  /// Пункт листа: выбрать фото из галереи.
  static String gallery(AppLanguage l) => _t('profile.gallery', l);

  /// Заголовок и подсказка диалога никнейма.
  static String enterNickname(AppLanguage l) => _t('profile.enterNickname', l);

  /// SnackBar после сохранения никнейма.
  static String nicknameSaved(AppLanguage l) => _t('profile.nicknameSaved', l);

  /// Кнопка сохранения никнейма в диалоге.
  static String saveNickname(AppLanguage l) => _t('profile.saveNickname', l);

  /// Tooltip единой кнопки персонализации профиля (Phase 29b).
  static String personalization(AppLanguage l) =>
      _t('profile.personalization', l);

  /// Пункт листа персонализации: смена никнейма.
  static String changeNickname(AppLanguage l) =>
      _t('profile.changeNickname', l);

  /// Заголовок листа массового добавления слов (Phase 30b).
  static String wordsInTask(AppLanguage l) => _t('bulk.wordsInTask', l);

  /// Название достижения по ключу.
  static String achievementTitle(AchievementType type, AppLanguage l) =>
      _t('achievement.${type.key}', l);

  /// Описание достижения по ключу.
  static String achievementDescription(AchievementType type, AppLanguage l) =>
      _t('achievementDesc.${type.key}', l);

  // --- Аналитика ---
  /// Ошибка загрузки аналитики.
  static String analyticsFailed(AppLanguage l) => _t('analytics.failed', l);

  /// Плитка «Всего».
  static String metricTotal(AppLanguage l) => _t('analytics.total', l);

  /// Плитка «Выучено».
  static String metricMastered(AppLanguage l) => _t('analytics.mastered', l);

  /// Плитка «Изучаю».
  static String metricLearning(AppLanguage l) => _t('analytics.learning', l);

  /// Плитка «Новые».
  static String metricNew(AppLanguage l) => _t('analytics.new', l);

  /// Заголовок графика за неделю.
  static String last7Days(AppLanguage l) => _t('analytics.last7', l);

  /// Заголовок списка трудных слов.
  static String hardWords(AppLanguage l) => _t('analytics.hard', l);

  /// Заглушка отсутствия провалов.
  static String noLapses(AppLanguage l) => _t('analytics.noLapses', l);

  /// «N провалов» с плюрализацией.
  static String lapsesCount(int count, AppLanguage l) =>
      '$count ${_lapseForm(count, l)}';

  /// Прогноз без даты.
  static String projectionNone(AppLanguage l) =>
      _t('analytics.projectionNone', l);

  /// Прогноз с датой DD.MM.YYYY.
  static String projectionDate(String date, AppLanguage l) =>
      _t('analytics.projection', l).replaceFirst('{d}', date);

  /// Короткое имя дня недели (1–7).
  static String weekday(int weekday, AppLanguage l) =>
      _t('weekday.$weekday', l);

  // --- Настройки ---
  /// Секция дневных лимитов.
  static String dailyLimits(AppLanguage l) => _t('settings.dailyLimits', l);

  /// Лимит новых слов.
  static String newPerDay(AppLanguage l) => _t('settings.newPerDay', l);

  /// Лимит повторений.
  static String reviewsPerDay(AppLanguage l) => _t('settings.reviewsPerDay', l);

  /// Секция озвучки.
  static String ttsSection(AppLanguage l) => _t('settings.tts', l);

  /// Выбор голоса.
  static String voice(AppLanguage l) => _t('settings.voice', l);

  /// Скорость речи.
  static String speechRate(AppLanguage l) => _t('settings.speechRate', l);

  /// Ошибка озвучки.
  static String ttsFailed(AppLanguage l) => _t('settings.ttsFailed', l);

  /// Сообщение об ошибке озвучки (Phase 67): этап и причина для
  /// [TtsException], иначе переданный generic-текст.
  static String ttsErrorDetail(
    Object error,
    AppLanguage l, {
    required String fallback,
  }) {
    if (error is! TtsException) {
      return fallback;
    }
    final stage = switch (error.stage) {
      TtsStage.init => _t('tts.errorInit', l),
      TtsStage.synthesis => _t('tts.errorSynthesis', l),
      TtsStage.playback => _t('tts.errorPlayback', l),
    };
    return '$stage: ${error.cause}';
  }

  /// Секция резервной копии.
  static String backupSection(AppLanguage l) => _t('settings.backup', l);

  /// Пункт «Достижения».
  static String achievementsTile(AppLanguage l) =>
      _t('settings.achievements', l);

  /// Подпись пункта достижений.
  static String achievementsSubtitle(AppLanguage l) =>
      _t('settings.achievementsSubtitle', l);

  /// Пункт управления категориями.
  static String categoriesTile(AppLanguage l) => _t('settings.categories', l);

  /// Подпись пункта категорий.
  static String categoriesSubtitle(AppLanguage l) =>
      _t('settings.categoriesSubtitle', l);

  /// SnackBar создания категории.
  static String categoryCreated(String name, AppLanguage l) =>
      _t('settings.categoryCreated', l).replaceFirst('{name}', name);

  /// Пункт «Экспорт».
  static String exportTile(AppLanguage l) => _t('settings.export', l);

  /// Подпись экспорта.
  static String exportSubtitle(AppLanguage l) =>
      _t('settings.exportSubtitle', l);

  /// Пункт «Импорт».
  static String importTile(AppLanguage l) => _t('settings.import', l);

  /// Подпись импорта.
  static String importSubtitle(AppLanguage l) =>
      _t('settings.importSubtitle', l);

  /// SnackBar успешного импорта.
  static String importDone(AppLanguage l) => _t('settings.importDone', l);

  /// Секция синхронизации.
  static String cloudSection(AppLanguage l) => _t('settings.cloud', l);

  /// Синхронизация без ключей.
  static String cloudUnavailable(AppLanguage l) =>
      _t('settings.cloudUnavailable', l);

  /// Подпись об отсутствии ключей.
  static String cloudNoKeys(AppLanguage l) => _t('settings.cloudNoKeys', l);

  /// Кнопка входа по email.
  static String signIn(AppLanguage l) => _t('settings.signIn', l);

  /// Подпись кнопки входа.
  static String signInSubtitle(AppLanguage l) =>
      _t('settings.signInSubtitle', l);

  /// Кнопка синхронизации.
  static String syncNow(AppLanguage l) => _t('settings.syncNow', l);

  /// Tooltip выхода из облака.
  static String signOut(AppLanguage l) => _t('settings.signOut', l);

  /// Итог синхронизации «Отправлено A, получено B».
  static String syncResult(int pushed, int pulled, AppLanguage l) => _t(
    'settings.syncResult',
    l,
  ).replaceFirst('{a}', '$pushed').replaceFirst('{b}', '$pulled');

  /// Ошибка синхронизации.
  static String syncFailed(AppLanguage l) => _t('settings.syncFailed', l);

  /// Magic link отправлен.
  static String linkSent(String email, AppLanguage l) =>
      _t('settings.linkSent', l).replaceFirst('{email}', email);

  /// Ошибка отправки ссылки.
  static String linkFailed(AppLanguage l) => _t('settings.linkFailed', l);

  /// Секция опасных действий.
  static String dangerZone(AppLanguage l) => _t('settings.dangerZone', l);

  /// Пункт сброса прогресса.
  static String resetTile(AppLanguage l) => _t('settings.reset', l);

  /// Подпись сброса.
  static String resetSubtitle(AppLanguage l) => _t('settings.resetSubtitle', l);

  /// Заголовок подтверждения сброса.
  static String resetConfirmTitle(AppLanguage l) =>
      _t('settings.resetConfirmTitle', l);

  /// Текст подтверждения сброса.
  static String resetConfirmBody(AppLanguage l) =>
      _t('settings.resetConfirmBody', l);

  /// Кнопка подтверждения сброса.
  static String resetConfirm(AppLanguage l) => _t('settings.resetConfirm', l);

  /// SnackBar успешного сброса.
  static String resetDone(AppLanguage l) => _t('settings.resetDone', l);

  /// Ошибка сброса.
  static String resetFailed(AppLanguage l) => _t('settings.resetFailed', l);

  /// Пункт онбординга.
  static String howItWorks(AppLanguage l) => _t('settings.howItWorks', l);

  /// Подпись пункта онбординга.
  static String onboardingTile(AppLanguage l) => _t('settings.onboarding', l);

  /// Секция аналитики.
  static String analyticsSection(AppLanguage l) => _t('settings.analytics', l);

  /// Секция напоминаний.
  static String remindersSection(AppLanguage l) => _t('settings.reminders', l);

  /// Переключатель напоминаний.
  static String remindersToggle(AppLanguage l) =>
      _t('settings.remindersToggle', l);

  /// «Ежедневно в HH:MM».
  static String remindersDaily(String time, AppLanguage l) =>
      _t('settings.remindersDaily', l).replaceFirst('{time}', time);

  /// Напоминания выключены.
  static String remindersOff(AppLanguage l) => _t('settings.remindersOff', l);

  /// Пункт времени напоминания.
  static String reminderTime(AppLanguage l) => _t('settings.reminderTime', l);

  /// Ошибка обновления напоминания.
  static String reminderFailed(AppLanguage l) =>
      _t('settings.reminderFailed', l);

  /// Ошибка загрузки настроек.
  static String settingsLoadFailed(AppLanguage l) =>
      _t('settings.loadFailed', l);

  /// Заголовок email-диалога.
  static String emailTitle(AppLanguage l) => _t('email.title', l);

  /// Поле email.
  static String emailLabel(AppLanguage l) => _t('email.label', l);

  /// Ошибка формата email.
  static String emailCheck(AppLanguage l) => _t('email.check', l);

  /// Кнопка отправки ссылки.
  static String emailSend(AppLanguage l) => _t('email.send', l);

  // --- Словарь ---
  /// Плейсхолдер поиска.
  static String searchHint(AppLanguage l) => _t('dictionary.search', l);

  /// Tooltip добавления слова.
  static String addWordTooltip(AppLanguage l) => _t('dictionary.add', l);

  /// SnackBar добавления.
  static String wordAdded(AppLanguage l) => _t('dictionary.added', l);

  /// SnackBar добавления со статусом «Изучаю» (Phase 49).
  static String wordAddedToLearning(AppLanguage l) =>
      _t('dictionary.addedToLearning', l);

  /// Вкладка «Все».
  static String tabAll(AppLanguage l) => _t('dictionary.all', l);

  /// Вкладка «Изучаю».
  static String tabLearning(AppLanguage l) => _t('dictionary.learning', l);

  /// Вкладка «Выучено».
  static String tabMastered(AppLanguage l) => _t('dictionary.mastered', l);

  /// Чип «Все категории».
  static String allCategories(AppLanguage l) =>
      _t('dictionary.allCategories', l);

  /// Чип «Все уровни».
  static String allLevels(AppLanguage l) => _t('dictionary.allLevels', l);

  /// Чип «Все» в рядах фильтров словаря (Phase 39a).
  static String filterAll(AppLanguage l) => _t('dictionary.filterAll', l);

  /// Метка ряда категорий словаря (Phase 39a).
  static String filterCategories(AppLanguage l) =>
      _t('dictionary.filterCategories', l);

  /// Кнопка сброса фильтров словаря (Phase 39c).
  static String resetFilters(AppLanguage l) => _t('dictionary.resetFilters', l);

  /// Кнопка «Добавить в изучение»: карточка слова (Phase 39e) и шторка
  /// разбора (Phase 51).
  static String addToLearning(AppLanguage l) =>
      _t('dictionary.addToLearning', l);

  /// Кнопка удаления слова из изучения в шторке разбора (Phase 51).
  static String removeFromLearning(AppLanguage l) =>
      _t('aiHelper.removeFromLearning', l);

  /// SnackBar удаления из изучения (Phase 51).
  static String wordRemovedFromLearning(AppLanguage l) =>
      _t('dictionary.removedFromLearning', l);

  /// Префикс примера в пояснении части речи (Phase 51).
  static String posExample(AppLanguage l) => _t('grammar.example', l);

  /// Кнопка «Отметить выученным» в карточке слова (Phase 39e).
  static String markMastered(AppLanguage l) => _t('dictionary.markMastered', l);

  /// Кнопка «Удалить/Сбросить прогресс» в карточке слова (Phase 39e).
  static String resetWord(AppLanguage l) => _t('dictionary.resetWord', l);

  /// Категория «Животные» (Phase 39a).
  static String categoryAnimals(AppLanguage l) =>
      _t('dictionary.category.animals', l);

  /// Категория «Природа» (Phase 39a).
  static String categoryNature(AppLanguage l) =>
      _t('dictionary.category.nature', l);

  /// Категория «Еда» (Phase 39a).
  static String categoryFood(AppLanguage l) =>
      _t('dictionary.category.food', l);

  /// Категория «Глаголы» (Phase 39a).
  static String categoryVerbs(AppLanguage l) =>
      _t('dictionary.category.verbs', l);

  /// Категория «Наречия» (Phase 39a).
  static String categoryAdverbs(AppLanguage l) =>
      _t('dictionary.category.adverbs', l);

  /// Категория «Прилагательные» (Phase 39a).
  static String categoryAdjectives(AppLanguage l) =>
      _t('dictionary.category.adjectives', l);

  /// Категория «Дом» (Phase 39a).
  static String categoryHome(AppLanguage l) =>
      _t('dictionary.category.home', l);

  /// Категория «Одежда» (Phase 39a).
  static String categoryClothes(AppLanguage l) =>
      _t('dictionary.category.clothes', l);

  /// Категория «Хобби» (Phase 39a).
  static String categoryHobbies(AppLanguage l) =>
      _t('dictionary.category.hobbies', l);

  /// Категория «Дата и время» (Phase 39a).
  static String categoryDatetime(AppLanguage l) =>
      _t('dictionary.category.datetime', l);

  /// Категория «Языки» (Phase 39a).
  static String categoryLanguages(AppLanguage l) =>
      _t('dictionary.category.languages', l);

  /// Категория «Страны» (Phase 39a).
  static String categoryCountries(AppLanguage l) =>
      _t('dictionary.category.countries', l);

  /// Категория «Цвета» (Phase 39a).
  static String categoryColors(AppLanguage l) =>
      _t('dictionary.category.colors', l);

  /// Категория «Транспорт» (Phase 39a).
  static String categoryTransport(AppLanguage l) =>
      _t('dictionary.category.transport', l);

  /// Категория «Компьютеры» (Phase 39a).
  static String categoryComputers(AppLanguage l) =>
      _t('dictionary.category.computers', l);

  /// Категория «Путешествия» (Phase 39a).
  static String categoryTravel(AppLanguage l) =>
      _t('dictionary.category.travel', l);

  /// Категория «Здоровье» (Phase 39a).
  static String categoryHealth(AppLanguage l) =>
      _t('dictionary.category.health', l);

  /// Категория «Тело» (Phase 39a).
  static String categoryBody(AppLanguage l) =>
      _t('dictionary.category.body', l);

  /// Категория «Погода» (Phase 39a).
  static String categoryWeather(AppLanguage l) =>
      _t('dictionary.category.weather', l);

  /// Категория «Школа» (Phase 39a).
  static String categorySchool(AppLanguage l) =>
      _t('dictionary.category.school', l);

  /// Категория «Профессии» (Phase 39a).
  static String categoryProfessions(AppLanguage l) =>
      _t('dictionary.category.professions', l);

  /// Категория «Семья» (Phase 39a).
  static String categoryFamily(AppLanguage l) =>
      _t('dictionary.category.family', l);

  /// Пустой результат поиска.
  static String emptySearch(AppLanguage l) => _t('dictionary.emptySearch', l);

  /// Пустая категория.
  static String emptyCategory(AppLanguage l) =>
      _t('dictionary.emptyCategory', l);

  /// Пустой уровень.
  static String emptyLevel(AppLanguage l) => _t('dictionary.emptyLevel', l);

  /// Пустая вкладка.
  static String emptyTab(AppLanguage l) => _t('dictionary.emptyTab', l);

  /// Пустой словарь.
  static String emptyDictionary(AppLanguage l) => _t('dictionary.empty', l);

  /// Ошибка загрузки словаря.
  static String dictionaryLoadFailed(AppLanguage l) =>
      _t('dictionary.loadFailed', l);

  /// Чип статуса «новое».
  static String statusNew(AppLanguage l) => _t('wordStatus.new', l);

  /// Чип статуса «изучаю».
  static String statusLearning(AppLanguage l) => _t('wordStatus.learning', l);

  /// Чип статуса «выучено».
  static String statusMastered(AppLanguage l) => _t('wordStatus.mastered', l);

  /// Нет примера употребления.
  static String noExample(AppLanguage l) => _t('word.noExample', l);

  /// Кнопка перевода примера в шторке слова (Phase 53b).
  static String translateButton(AppLanguage l) => _t('word.translateButton', l);

  /// Ошибка перевода примера в шторке слова (Phase 53b).
  static String translateError(AppLanguage l) => _t('word.translateError', l);

  /// Подпись «Без категории».
  static String noCategory(AppLanguage l) => _t('noCategory', l);

  // --- Диалог добавления слова ---
  /// Заголовок диалога добавления.
  static String addWordTitle(AppLanguage l) => _t('addWord.title', l);

  /// Поле «Слово».
  static String fieldTerm(AppLanguage l) => _t('addWord.term', l);

  /// Поле «Перевод».
  static String fieldTranslation(AppLanguage l) => _t('addWord.translation', l);

  /// Поле «Транскрипция».
  static String fieldTranscription(AppLanguage l) =>
      _t('addWord.transcription', l);

  /// Поле «Часть речи».
  static String fieldPartOfSpeech(AppLanguage l) =>
      _t('addWord.partOfSpeech', l);

  /// Поле «Категория».
  static String fieldCategory(AppLanguage l) => _t('addWord.category', l);

  /// Поле «Уровень».
  static String fieldLevel(AppLanguage l) => _t('addWord.level', l);

  /// Поле «Пример».
  static String fieldExample(AppLanguage l) => _t('addWord.example', l);

  /// Кнопка «Добавить».
  static String addWordAction(AppLanguage l) => _t('addWord.add', l);

  /// Ошибка пустого слова.
  static String enterTerm(AppLanguage l) => _t('addWord.enterTerm', l);

  /// Ошибка пустого перевода.
  static String enterTranslation(AppLanguage l) =>
      _t('addWord.enterTranslation', l);

  /// Ошибка сохранения слова.
  static String wordSaveFailed(AppLanguage l) => _t('addWord.saveFailed', l);

  /// Заголовок диалога гомонима.
  static String wordExists(String term, AppLanguage l) =>
      _t('addWord.exists', l).replaceFirst('{term}', term);

  /// Подпись существующих значений.
  static String existingSenses(AppLanguage l) =>
      _t('addWord.existingSenses', l);

  /// Вопрос о новом значении.
  static String addAnotherSense(AppLanguage l) => _t('addWord.addAnother', l);

  /// Кнопка «Добавить как новое».
  static String addAsNew(AppLanguage l) => _t('addWord.addAsNew', l);

  /// Пункт создания категории.
  static String createCategoryOption(AppLanguage l) =>
      _t('addWord.createCategory', l);

  // --- Экспорт / импорт ---
  /// SnackBar копирования.
  static String copiedToClipboard(AppLanguage l) => _t('export.copied', l);

  /// Ошибка копирования.
  static String copyFailed(AppLanguage l) => _t('export.copyFailed', l);

  /// Кнопка «Закрыть».
  static String close(AppLanguage l) => _t('export.close', l);

  /// Кнопка «Скопировать».
  static String copy(AppLanguage l) => _t('export.copy', l);

  /// Ошибка сборки снимка.
  static String exportBuildFailed(AppLanguage l) => _t('export.buildFailed', l);

  /// Ошибка разбора JSON.
  static String invalidJson(String message, AppLanguage l) =>
      _t('import.invalidJson', l).replaceFirst('{msg}', message);

  /// Неподдерживаемая версия снимка.
  static String unsupportedVersion(int version, AppLanguage l) =>
      _t('import.unsupportedVersion', l).replaceFirst('{n}', '$version');

  /// Подтверждение замены данных.
  static String importConfirmBody(AppLanguage l) => _t('import.confirmBody', l);

  /// Кнопка «Продолжить».
  static String importContinue(AppLanguage l) => _t('import.continue', l);

  /// Подпись поля вставки.
  static String importPaste(AppLanguage l) => _t('import.paste', l);

  /// Кнопка «Импортировать».
  static String importAction(AppLanguage l) => _t('import.action', l);

  /// Ошибка импорта.
  static String importFailed(AppLanguage l) => _t('import.failed', l);

  // --- Диалог категории ---
  /// Заголовок диалога категории.
  static String newCategory(AppLanguage l) => _t('category.new', l);

  /// Поле названия.
  static String categoryName(AppLanguage l) => _t('category.name', l);

  /// Подпись выбора цвета.
  static String categoryColor(AppLanguage l) => _t('category.color', l);

  /// Кнопка «Создать».
  static String categoryCreate(AppLanguage l) => _t('category.create', l);

  /// Ошибка дубля категории.
  static String categoryExists(AppLanguage l) => _t('category.exists', l);

  /// Ошибка создания категории.
  static String categoryCreateFailed(AppLanguage l) =>
      _t('category.createFailed', l);

  // --- Урок ---
  /// Заголовок урока.
  static String lessonTitle(AppLanguage l) => _t('lesson.title', l);

  /// Заголовок режима сложных слов.
  static String lessonWeak(AppLanguage l) => _t('lesson.weak', l);

  /// Заголовок умного повторения.
  static String lessonSmart(AppLanguage l) => _t('lesson.smart', l);

  /// Заголовок подтверждения выхода.
  static String exitTitle(AppLanguage l) => _t('lesson.exitTitle', l);

  /// Текст подтверждения выхода.
  static String exitBody(AppLanguage l) => _t('lesson.exitBody', l);

  /// Кнопка «Выйти».
  static String exitAction(AppLanguage l) => _t('lesson.exit', l);

  /// Ошибка сохранения ответа.
  static String answerSaveFailed(AppLanguage l) => _t('lesson.saveFailed', l);

  /// Ошибка загрузки очереди.
  static String queueLoadFailed(AppLanguage l) => _t('lesson.queueFailed', l);

  /// Очередь на сегодня пуста.
  static String allDoneForToday(AppLanguage l) => _t('lesson.allDone', l);

  /// Кнопка «Не знаю».
  static String dontKnow(AppLanguage l) => _t('lesson.dontKnow', l);

  /// Кнопка «Знаю».
  static String know(AppLanguage l) => _t('lesson.know', l);

  // --- Итоги сессии и тост ---
  /// Заголовок итогов.
  static String sessionDone(AppLanguage l) => _t('session.done', l);

  /// «Верно: A из B».
  static String sessionCorrect(int correct, int total, AppLanguage l) => _t(
    'session.correct',
    l,
  ).replaceFirst('{a}', '$correct').replaceFirst('{b}', '$total');

  /// «XP: N».
  static String sessionXp(int xp, AppLanguage l) =>
      _t('session.xp', l).replaceFirst('{n}', '$xp');

  /// Кнопка «Готово».
  static String sessionFinish(AppLanguage l) => _t('session.finish', l);

  /// Шапка тоста достижения.
  static String achievementToast(AppLanguage l) => _t('toast.achievement', l);

  // --- Карточка слова и помощник ---
  /// Подсказка до раскрытия карточки.
  static String tapToReveal(AppLanguage l) => _t('wordCard.tapToReveal', l);

  /// Tooltip озвучки.
  static String speakTooltip(AppLanguage l) => _t('wordCard.speak', l);

  /// Кнопка AI-подсказки.
  static String hint(AppLanguage l) => _t('wordCard.hint', l);

  /// Ошибка загрузки подсказки.
  static String hintFailed(AppLanguage l) => _t('wordCard.hintFailed', l);

  /// Tooltip кнопки помощника.
  static String askAssistant(AppLanguage l) => _t('helper.ask', l);

  /// Кнопка «Понятно».
  static String gotIt(AppLanguage l) => _t('helper.gotIt', l);

  /// Ошибка получения объяснения.
  static String explainFailed(AppLanguage l) => _t('helper.failed', l);

  // --- AI Word Helper (Phase 28b) ---
  /// Tooltip ИИ-иконки в словаре (Phase 39d).
  static String askAi(AppLanguage l) => _t('ai.askAi', l);

  /// Запрос к ИИ о слове из словаря (Phase 39d).
  ///
  /// [partOfSpeech] null или пустая — блок «часть речи» опускается.
  static String aiWordPrompt(
    String term,
    String translation,
    String? partOfSpeech,
    AppLanguage l,
  ) {
    final pos = (partOfSpeech ?? '').trim();
    final posBlock = pos.isEmpty
        ? ''
        : _t('ai.wordPromptPos', l).replaceFirst('{pos}', pos);
    return _t('ai.wordPrompt', l)
        .replaceFirst('{term}', term)
        .replaceFirst('{translation}', translation)
        .replaceFirst('{posBlock}', posBlock);
  }

  /// Заголовок листа перевода слова.
  static String aiHelperTitle(AppLanguage l) => _t('aiHelper.title', l);

  /// Кнопка разбора слова через ИИ (Phase 49): открывает лист перевода.
  static String addToDictionary(AppLanguage l) => _t('aiHelper.add', l);

  /// Главная кнопка Cloze: разбор предложения (Phase 54c).
  static String parseSentence(AppLanguage l) => _t('cloze.parseSentence', l);

  /// Заголовок шторки разбора предложения (Phase 54c).
  static String sentenceAnalysisTitle(AppLanguage l) =>
      _t('cloze.sentenceAnalysis', l);

  /// Tooltip подтверждения добавления в шторке разбора (Phase 49).
  static String confirmAddToDictionary(AppLanguage l) =>
      _t('aiHelper.confirmAdd', l);

  /// Label массового добавления слов (Phase 49: отдельный ключ от AI).
  static String bulkAddToDictionary(AppLanguage l) =>
      _t('bulk.addToDictionary', l);

  /// Tooltip удаления слова из словаря.
  static String removeFromDictionary(AppLanguage l) => _t('aiHelper.remove', l);

  /// Кнопка «Не знаю слово» до ответа в игре.
  static String dontKnowWord(AppLanguage l) => _t('aiHelper.dontKnow', l);

  /// SnackBar после удаления слова из словаря.
  static String wordRemoved(AppLanguage l) => _t('aiHelper.removed', l);

  /// Заголовок подтверждения удаления слова.
  static String removeConfirmTitle(AppLanguage l) =>
      _t('aiHelper.removeTitle', l);

  /// Текст подтверждения удаления; [term] подставляется в {term}.
  static String removeConfirmBody(String term, AppLanguage l) =>
      _t('aiHelper.removeBody', l).replaceFirst('{term}', term);

  // --- Общие строки игр (Phase 31, BL-94) ---
  /// Кнопка перехода к следующему заданию.
  static String commonNextTask(AppLanguage l) => _t('common.nextTask', l);

  /// Заглушка ошибки загрузки.
  static String commonLoadFailed(AppLanguage l) => _t('common.loadFailed', l);

  /// Пустой словарь в игре.
  static String commonEmptyDictionary(AppLanguage l) =>
      _t('common.emptyDictionary', l);

  /// Кнопка повторного заезда.
  static String commonAgain(AppLanguage l) => _t('common.again', l);

  /// Кнопка выхода из игры.
  static String commonExit(AppLanguage l) => _t('common.exit', l);

  // --- Error Hunter ---
  /// Инструкция игры.
  static String errorHunterInstruction(AppLanguage l) =>
      _t('game.errorHunter.instruction', l);

  /// Заголовок листа вариантов.
  static String errorHunterHowCorrect(AppLanguage l) =>
      _t('game.errorHunter.howCorrect', l);

  /// Ошибка генерации задания.
  static String errorHunterGenerateFailed(AppLanguage l) =>
      _t('game.errorHunter.generateFailed', l);

  // --- Scramble ---
  /// Инструкция игры.
  static String scrambleInstruction(AppLanguage l) =>
      _t('game.scramble.instruction', l);

  /// Кнопка очистки ответа.
  static String scrambleClear(AppLanguage l) => _t('game.scramble.clear', l);

  /// Счётчик верных слов.
  static String scrambleCorrectCount(int n, AppLanguage l) =>
      _t('game.scramble.correctCount', l).replaceFirst('{n}', '$n');

  /// Заглушка загрузки задания.
  static String scramblePreparing(AppLanguage l) =>
      _t('game.scramble.preparing', l);

  /// Инструкция игры «Собери предложение» (Phase 35).
  static String sentenceInstruction(AppLanguage l) =>
      _t('game.sentenceBuilder.instruction', l);

  /// Название игры «Аудио-диктант предложений» (Phase 36b).
  static String gameListeningV2(AppLanguage l) => _t('game.listeningV2', l);

  /// Инструкция «Аудио-диктанта предложений».
  static String listeningInstruction(AppLanguage l) =>
      _t('game.listeningV2.instruction', l);

  /// Кнопка показа перевода-подсказки.
  static String listeningShowTranslation(AppLanguage l) =>
      _t('game.listeningV2.showTranslation', l);

  /// Подсказка поля ввода диктанта предложений.
  static String listeningHint(AppLanguage l) => _t('game.listeningV2.hint', l);

  /// Карточка после неверного ответа: показывает правильное предложение.
  static String listeningWrongAnswer(String sentence, AppLanguage l) =>
      _t('game.listeningV2.wrongAnswer', l).replaceFirst('{s}', sentence);

  // --- Dictation ---
  /// TTS недоступен.
  static String dictationTtsUnavailable(AppLanguage l) =>
      _t('game.dictation.ttsUnavailable', l);

  /// Подсказка повторного прослушивания.
  static String dictationRepeatHint(AppLanguage l) =>
      _t('game.dictation.repeatHint', l);

  /// Кнопка следующего слова.
  static String dictationNextWord(AppLanguage l) =>
      _t('game.dictation.nextWord', l);

  /// Подсказка поля ввода.
  static String dictationHint(AppLanguage l) => _t('game.dictation.hint', l);

  // --- Typing ---
  /// Ошибка сохранения рекорда.
  static String typingSaveFailed(AppLanguage l) =>
      _t('game.typing.saveFailed', l);

  /// Заголовок итогов заезда.
  static String typingRunDone(AppLanguage l) => _t('game.typing.runDone', l);

  /// Точность в процентах.
  static String typingAccuracy(int n, AppLanguage l) =>
      _t('game.typing.accuracy', l).replaceFirst('{n}', '$n');

  /// Очки заезда.
  static String typingScore(int n, AppLanguage l) =>
      _t('game.typing.score', l).replaceFirst('{n}', '$n');

  /// Скорость: WPM — аббревиатура, не переводится.
  static String typingWpm(int n, AppLanguage l) =>
      _t('game.typing.wpm', l).replaceFirst('{n}', '$n');

  /// Заголовок экрана результатов заезда (Phase 55b).
  static String typingResults(AppLanguage l) => _t('game.typing.results', l);

  /// Фильтр результатов: по очереди ответа (Phase 55b).
  static String typingFilterOrder(AppLanguage l) =>
      _t('game.typing.filterOrder', l);

  /// Фильтр результатов: сначала правильные (Phase 55b).
  static String typingFilterCorrect(AppLanguage l) =>
      _t('game.typing.filterCorrect', l);

  /// Фильтр результатов: сначала неправильные (Phase 55b).
  static String typingFilterWrong(AppLanguage l) =>
      _t('game.typing.filterWrong', l);

  /// Магазин кастомизации (Phase 57a).
  static String shop(AppLanguage l) => _t('shop', l);

  /// Вкладка магазина: рамки аватара (Phase 57b).
  static String shopTabFrames(AppLanguage l) => _t('shop.tabFrames', l);

  /// Вкладка магазина: темы приложения (Phase 57b).
  static String shopTabThemes(AppLanguage l) => _t('shop.tabThemes', l);

  /// Вкладка магазина: шрифты (Phase 57b).
  static String shopTabFonts(AppLanguage l) => _t('shop.tabFonts', l);

  /// Вкладка магазина: цвета текста (Phase 57b).
  static String shopTabColors(AppLanguage l) => _t('shop.tabColors', l);

  /// Вкладка магазина: голоса озвучки (Phase 65d).
  static String shopTabVoices(AppLanguage l) => _t('shop.tabVoices', l);

  /// Кнопка покупки предмета (Phase 57b).
  static String shopBuy(AppLanguage l) => _t('shop.buy', l);

  /// Кнопка экипировки купленного предмета (Phase 57b).
  static String shopApply(AppLanguage l) => _t('shop.apply', l);

  /// Кнопка временного превью предмета (Phase 59c).
  static String shopTry(AppLanguage l) => _t('shop.try', l);

  /// Кнопка сброса локального превью к экипированному (Phase 60a).
  static String shopReset(AppLanguage l) => _t('shop.reset', l);

  /// Кнопка прослушивания голоса в шторке осмотра (Phase 65d).
  static String shopListen(AppLanguage l) => _t('shop.listen', l);

  /// Реплика пользователя в макете чата превью шрифта/цвета (Phase 60b).
  static String shopChatPreviewUser(AppLanguage l) =>
      _t('shop.chatPreviewUser', l);

  /// Ответ Маффина в макете чата превью шрифта/цвета (Phase 60b).
  static String shopChatPreviewBot(AppLanguage l) =>
      _t('shop.chatPreviewBot', l);

  /// Состояние надетого предмета (Phase 57b).
  static String shopActive(AppLanguage l) => _t('shop.active', l);

  /// Подпись нехватки монет: «Не хватает N» (Phase 57b).
  static String shopNotEnough(int n, AppLanguage l) =>
      _t('shop.notEnough', l).replaceFirst('{n}', '$n');

  /// SnackBar успешной покупки (Phase 57b).
  static String shopBought(AppLanguage l) => _t('shop.bought', l);

  /// SnackBar экипировки предмета (Phase 57b).
  static String shopApplied(AppLanguage l) => _t('shop.applied', l);

  /// Ошибка покупки: предмет уже куплен (Phase 57b).
  static String shopAlreadyOwned(AppLanguage l) => _t('shop.alreadyOwned', l);

  /// Ошибка покупки: не хватает монет (Phase 57b).
  static String shopInsufficientFunds(AppLanguage l) =>
      _t('shop.insufficientFunds', l);

  /// Валюта «Монеты»: подпись бейджа баланса (Phase 57a).
  static String shopCoins(AppLanguage l) => _t('shop.coins', l);

  /// Локализованное имя товара магазина по id (Phase 64a).
  ///
  /// Ключ — `shop.item.<id>`; id каталога стабилен (инвентарь хранит id),
  /// поэтому перевод не зависит от английского продуктового имени.
  static String shopItemName(String id, AppLanguage l) =>
      _t('shop.item.$id', l);

  /// SnackBar о награде за достижение (Phase 57d).
  static String achievementReward(String title, int n, AppLanguage l) {
    final coins = pluralize(
      n,
      one: _t('coin.one', l),
      few: _t('coin.few', l),
      many: _t('coin.many', l),
    );
    return _t(
      'achievement.reward',
      l,
    ).replaceFirst('{title}', title).replaceFirst('{n}', '$n $coins');
  }

  /// Фильтр достижений: все (Phase 57d).
  static String achievementsFilterAll(AppLanguage l) =>
      _t('achievements.filterAll', l);

  /// Фильтр достижений: разблокированные (Phase 57d).
  static String achievementsFilterUnlocked(AppLanguage l) =>
      _t('achievements.filterUnlocked', l);

  /// Фильтр достижений: заблокированные (Phase 57d).
  static String achievementsFilterLocked(AppLanguage l) =>
      _t('achievements.filterLocked', l);

  /// Награда на карточке достижения: «+N монет» (Phase 57d).
  static String achievementRewardLabel(int n, AppLanguage l) {
    final coins = pluralize(
      n,
      one: _t('coin.one', l),
      few: _t('coin.few', l),
      many: _t('coin.many', l),
    );
    return '+$n $coins';
  }

  /// Настройка темы приложения (Phase 57d).
  static String themeSetting(AppLanguage l) => _t('settings.theme', l);

  /// Режим темы: как в системе (Phase 57d).
  static String themeSystem(AppLanguage l) => _t('settings.themeSystem', l);

  /// Режим темы: светлая (Phase 57d).
  static String themeLight(AppLanguage l) => _t('settings.themeLight', l);

  /// Режим темы: тёмная (Phase 57d).
  static String themeDark(AppLanguage l) => _t('settings.themeDark', l);

  /// Подсказка к переводу: «4 буквы, m...» / «4 letters, m...» (Phase 36a).
  ///
  /// Метод, а не ключ _data: формы склонения собираются на месте,
  /// как в readingWordUnit.
  static String typingLetterHint(int count, String first, AppLanguage l) {
    final unit = l == AppLanguage.ru
        ? pluralize(count, one: 'буква', few: 'буквы', many: 'букв')
        : (count == 1 ? 'letter' : 'letters');
    return '$count $unit, $first...';
  }

  // --- Memory ---
  /// Заголовок победы.
  static String memoryVictory(AppLanguage l) => _t('game.memory.victory', l);

  /// Текст победы с числом ходов.
  static String memoryVictoryBody(int n, AppLanguage l) =>
      _t('game.memory.victoryBody', l).replaceFirst('{n}', '$n');

  /// Счётчик ходов.
  static String memoryMoves(int n, AppLanguage l) =>
      _t('game.memory.moves', l).replaceFirst('{n}', '$n');

  /// Кнопка рестарта.
  static String memoryRestart(AppLanguage l) => _t('game.memory.restart', l);

  // --- Phrasebook ---
  /// Фразы не загружены.
  static String phrasebookNotLoaded(AppLanguage l) =>
      _t('game.phrasebook.notLoaded', l);

  /// Ошибка загрузки фраз.
  static String phrasebookLoadFailed(AppLanguage l) =>
      _t('game.phrasebook.loadFailed', l);

  /// Подсказка поиска.
  static String phrasebookSearch(AppLanguage l) =>
      _t('game.phrasebook.search', l);

  /// Вкладка/фильтр «Все».
  static String phrasebookAll(AppLanguage l) => _t('game.phrasebook.all', l);

  /// Ничего не найдено.
  static String phrasebookNothingFound(AppLanguage l) =>
      _t('game.phrasebook.nothingFound', l);

  // --- Reading ---
  /// Рассказы не загружены.
  static String readingNotLoaded(AppLanguage l) =>
      _t('game.reading.notLoaded', l);

  /// Ошибка загрузки рассказов.
  static String readingLoadFailed(AppLanguage l) =>
      _t('game.reading.loadFailed', l);

  /// Кнопка показа перевода.
  static String readingShowTranslation(AppLanguage l) =>
      _t('game.reading.showTranslation', l);

  /// Кнопка скрытия перевода.
  static String readingHideTranslation(AppLanguage l) =>
      _t('game.reading.hideTranslation', l);

  /// Незнакомые слова (кнопка и диалог).
  static String readingUnknownWords(AppLanguage l) =>
      _t('game.reading.unknownWords', l);

  /// Ошибка добавления слов.
  static String readingAddFailed(AppLanguage l) =>
      _t('game.reading.addFailed', l);

  /// Ошибка разбора текста.
  static String readingParseFailed(AppLanguage l) =>
      _t('game.reading.parseFailed', l);

  /// Все слова уже в словаре.
  static String readingAllInDictionary(AppLanguage l) =>
      _t('game.reading.allInDictionary', l);

  /// Единица счёта слов: ru — склонение, en — word/words.
  static String readingWordUnit(int n, AppLanguage l) => l == AppLanguage.ru
      ? pluralize(n, one: 'слово', few: 'слова', many: 'слов')
      : (n == 1 ? 'word' : 'words');

  /// SnackBar «Добавлено N слов».
  static String readingAddedWords(int n, AppLanguage l) => _t(
    'game.reading.addedWords',
    l,
  ).replaceFirst('{n}', '$n').replaceFirst('{unit}', readingWordUnit(n, l));

  /// Кнопка «Добавить N слов».
  static String readingAddWords(int n, AppLanguage l) => _t(
    'game.reading.addWords',
    l,
  ).replaceFirst('{n}', '$n').replaceFirst('{unit}', readingWordUnit(n, l));

  // --- Achievements ---
  /// Заголовок экрана достижений.
  static String achievementsTitle(AppLanguage l) => _t('achievements.title', l);

  /// Ошибка загрузки достижений.
  static String achievementsLoadFailed(AppLanguage l) =>
      _t('achievements.loadFailed', l);

  /// Заголовок секции открытых.
  static String achievementsUnlocked(int n, AppLanguage l) =>
      _t('achievements.unlocked', l).replaceFirst('{n}', '$n');

  /// Заголовок секции в процессе.
  static String achievementsInProgress(int n, AppLanguage l) =>
      _t('achievements.inProgress', l).replaceFirst('{n}', '$n');

  /// Заглушка пустой секции открытых.
  static String achievementsEmptyUnlocked(AppLanguage l) =>
      _t('achievements.emptyUnlocked', l);

  /// Все достижения открыты.
  static String achievementsAllUnlocked(AppLanguage l) =>
      _t('achievements.allUnlocked', l);

  // --- Chat ---
  /// Ошибка загрузки истории.
  static String chatHistoryLoadFailed(AppLanguage l) =>
      _t('chat.historyLoadFailed', l);

  /// Ошибка получения ответа.
  static String chatReplyFailed(AppLanguage l) => _t('chat.replyFailed', l);

  /// Заголовок подтверждения очистки.
  static String chatClearTitle(AppLanguage l) => _t('chat.clearTitle', l);

  /// Текст подтверждения очистки.
  static String chatClearBody(AppLanguage l) => _t('chat.clearBody', l);

  /// Кнопка очистки.
  static String chatClear(AppLanguage l) => _t('chat.clear', l);

  /// Кнопка очистки истории.
  static String chatClearHistory(AppLanguage l) => _t('chat.clearHistory', l);

  /// Подсказка поля ввода.
  static String chatHint(AppLanguage l) => _t('chat.hint', l);

  /// Tooltip микрофона в чате (Phase 75a).
  static String sttMicTooltip(AppLanguage l) => _t('stt.micTooltip', l);

  /// Tooltip остановки диктовки (Phase 75a).
  static String sttStopTooltip(AppLanguage l) => _t('stt.stopTooltip', l);

  /// Отказ в разрешении микрофона (Phase 75a).
  static String sttPermission(AppLanguage l) => _t('stt.permission', l);

  /// Распознаватель недоступен на устройстве (Phase 75a).
  static String sttUnavailable(AppLanguage l) => _t('stt.unavailable', l);

  /// Ошибка распознавания с причиной (Phase 75a).
  static String sttFailed(AppLanguage l, String message) =>
      _t('stt.failed', l).replaceFirst('{message}', message);

  /// Tooltip скрепки в чате (Phase 76a).
  static String chatAttachTooltip(AppLanguage l) => _t('chat.attachTooltip', l);

  /// Заголовок sheet выбора источника изображения (Phase 76a).
  static String chatAttachSheetTitle(AppLanguage l) =>
      _t('chat.attachSheetTitle', l);

  /// Пункт «Камера» (Phase 76a).
  static String chatAttachCamera(AppLanguage l) => _t('chat.attachCamera', l);

  /// Пункт «Галерея» (Phase 76a).
  static String chatAttachGallery(AppLanguage l) => _t('chat.attachGallery', l);

  /// Подпись изображения по умолчанию, если текст не введён (Phase 76a).
  static String chatImageDefaultCaption(AppLanguage l) =>
      _t('chat.imageDefaultCaption', l);

  /// Ошибка выбора/сохранения изображения (Phase 76a).
  static String chatImagePickFailed(AppLanguage l) =>
      _t('chat.imagePickFailed', l);

  /// Изображение больше лимита (Phase 76a; текст обновлён в 77a).
  static String chatImageTooLarge(AppLanguage l) => _t('chat.imageTooLarge', l);

  /// Сбой чтения/кодирования изображения (Phase 77a).
  static String chatImageEncodeFailed(AppLanguage l) =>
      _t('chat.imageEncodeFailed', l);

  /// Tooltip крестика превью изображения (Phase 76a).
  static String chatImageRemoveTooltip(AppLanguage l) =>
      _t('chat.imageRemoveTooltip', l);

  /// Tooltip кнопки «Прослушать» у ответа ассистента (Phase 76b).
  static String chatTtsListenTooltip(AppLanguage l) =>
      _t('chat.ttsListenTooltip', l);

  /// Tooltip остановки озвучки ответа (Phase 76b).
  static String chatTtsStopTooltip(AppLanguage l) =>
      _t('chat.ttsStopTooltip', l);

  /// Tooltip включения голосового режима (Phase 76c).
  static String chatVoiceModeOnTooltip(AppLanguage l) =>
      _t('chat.voiceModeOnTooltip', l);

  /// Tooltip выключения голосового режима (Phase 76c).
  static String chatVoiceModeOffTooltip(AppLanguage l) =>
      _t('chat.voiceModeOffTooltip', l);

  /// Статус «Ваш ход» (Phase 76c).
  static String chatStatusYourTurn(AppLanguage l) =>
      _t('chat.statusYourTurn', l);

  /// Статус «Слушаю…» (Phase 76c).
  static String chatStatusListening(AppLanguage l) =>
      _t('chat.statusListening', l);

  /// Статус «Думаю…» (Phase 76c).
  static String chatStatusThinking(AppLanguage l) =>
      _t('chat.statusThinking', l);

  /// Статус «Отвечаю…» (Phase 76c).
  static String chatStatusSpeaking(AppLanguage l) =>
      _t('chat.statusSpeaking', l);

  /// Подсказка push-to-talk кнопки (Phase 76c).
  static String chatVoiceHoldHint(AppLanguage l) => _t('chat.voiceHoldHint', l);

  /// Кнопка «Стоп» голосового режима (Phase 76c).
  static String chatVoiceStop(AppLanguage l) => _t('chat.voiceStop', l);

  /// Подсказка во время записи PTT (Phase 77c).
  static String chatVoiceReleaseHint(AppLanguage l) =>
      _t('chat.voiceReleaseHint', l);

  /// Подсказка взведённой свайп-отмены (Phase 77c).
  static String chatVoiceCancelArmed(AppLanguage l) =>
      _t('chat.voiceCancelArmed', l);

  /// Пустое распознавание в голосовом режиме (Phase 76c).
  static String chatVoiceEmpty(AppLanguage l) => _t('chat.voiceEmpty', l);

  /// STT недоступен: одно сообщение на «нет разрешения» и «нет сервиса»
  /// (Phase 77b), показывается один раз за жизнь экрана.
  static String chatVoiceSttUnavailable(AppLanguage l) =>
      _t('chat.voiceSttUnavailable', l);

  /// Приветствие помощника.
  static String chatGreeting(AppLanguage l) => _t('chat.greeting', l);

  /// Кнопка «Новый чат» в drawer истории (Phase 42).
  static String chatNewChat(AppLanguage l) => _t('chat.newChat', l);

  /// Заголовок drawer истории чатов.
  static String chatHistoryTitle(AppLanguage l) => _t('chat.historyTitle', l);

  /// Tooltip кнопки входа в режим выбора сессий (Phase 44).
  static String chatSelectChats(AppLanguage l) => _t('chat.select', l);

  /// Группа списка «Закрепленные».
  static String chatGroupPinned(AppLanguage l) => _t('chat.group.pinned', l);

  /// Группа списка «Сегодня».
  static String chatGroupToday(AppLanguage l) => _t('chat.group.today', l);

  /// Группа списка «Вчера».
  static String chatGroupYesterday(AppLanguage l) =>
      _t('chat.group.yesterday', l);

  /// Группа списка «Последние 7 дней».
  static String chatGroupLastSevenDays(AppLanguage l) =>
      _t('chat.group.lastSevenDays', l);

  /// Группа списка «Старые».
  static String chatGroupOlder(AppLanguage l) => _t('chat.group.older', l);

  /// Действие «Переименовать» в листе действий сессии.
  static String chatRename(AppLanguage l) => _t('chat.rename', l);

  /// Заголовок диалога переименования сессии.
  static String chatRenameTitle(AppLanguage l) => _t('chat.renameTitle', l);

  /// Подсказка поля ввода в диалоге переименования.
  static String chatRenameHint(AppLanguage l) => _t('chat.renameHint', l);

  /// Кнопка сохранения в диалогах (переименование сессии).
  static String save(AppLanguage l) => _t('save', l);

  /// Действие «Закрепить» в листе действий сессии.
  static String chatPin(AppLanguage l) => _t('chat.pin', l);

  /// Действие «Открепить» в листе действий сессии.
  static String chatUnpin(AppLanguage l) => _t('chat.unpin', l);

  /// Действие «Удалить» в листе действий сессии.
  static String chatDelete(AppLanguage l) => _t('chat.delete', l);

  /// Заголовок подтверждения удаления сессии.
  static String chatDeleteTitle(AppLanguage l) => _t('chat.deleteTitle', l);

  /// Текст подтверждения удаления сессии.
  static String chatDeleteBody(AppLanguage l) => _t('chat.deleteBody', l);

  /// Заглушка пустого списка в drawer истории.
  static String chatHistoryEmpty(AppLanguage l) => _t('chat.historyEmpty', l);

  /// Счётчик выбранных сессий в хедере drawer (Phase 43).
  static String chatSelectedCount(int n, AppLanguage l) =>
      _t('chat.selectedCount', l).replaceFirst('{n}', '$n');

  /// Заголовок подтверждения массового удаления сессий (Phase 43).
  static String chatDeleteBulkTitle(int n, AppLanguage l) => _t(
    'chat.deleteBulkTitle',
    l,
  ).replaceFirst('{n}', '$n').replaceFirst('{form}', _chatForm(n, l));

  /// Текст подтверждения массового удаления сессий (Phase 43).
  static String chatDeleteBulkBody(AppLanguage l) =>
      _t('chat.deleteBulkBody', l);

  // --- Onboarding ---
  /// Заголовок первого слайда.
  static String onboardingSlide1Title(AppLanguage l) =>
      _t('onboarding.slide1Title', l);

  /// Текст первого слайда.
  static String onboardingSlide1Body(AppLanguage l) =>
      _t('onboarding.slide1Body', l);

  /// Заголовок второго слайда.
  static String onboardingSlide2Title(AppLanguage l) =>
      _t('onboarding.slide2Title', l);

  /// Текст второго слайда.
  static String onboardingSlide2Body(AppLanguage l) =>
      _t('onboarding.slide2Body', l);

  /// Заголовок третьего слайда.
  static String onboardingSlide3Title(AppLanguage l) =>
      _t('onboarding.slide3Title', l);

  /// Текст третьего слайда.
  static String onboardingSlide3Body(AppLanguage l) =>
      _t('onboarding.slide3Body', l);

  /// Заголовок «Как это работает».
  static String onboardingHowItWorks(AppLanguage l) =>
      _t('onboarding.howItWorks', l);

  /// Кнопка пропуска.
  static String onboardingSkip(AppLanguage l) => _t('onboarding.skip', l);

  /// Кнопка старта.
  static String onboardingStart(AppLanguage l) => _t('onboarding.start', l);

  /// Заголовок выбора уровня.
  static String onboardingLevelTitle(AppLanguage l) =>
      _t('onboarding.levelTitle', l);

  /// Текст выбора уровня.
  static String onboardingLevelBody(AppLanguage l) =>
      _t('onboarding.levelBody', l);

  // --- Плюрализация ---
  static String _dayForm(int count, AppLanguage l) => pluralize(
    count,
    one: _t('day.one', l),
    few: _t('day.few', l),
    many: _t('day.many', l),
  );

  static String _wordForm(int count, AppLanguage l) => pluralize(
    count,
    one: _t('word.one', l),
    few: _t('word.few', l),
    many: _t('word.many', l),
  );

  static String _lapseForm(int count, AppLanguage l) => pluralize(
    count,
    one: _t('lapse.one', l),
    few: _t('lapse.few', l),
    many: _t('lapse.many', l),
  );

  static String _chatForm(int count, AppLanguage l) => pluralize(
    count,
    one: _t('chat.one', l),
    few: _t('chat.few', l),
    many: _t('chat.many', l),
  );

  static const _data = <String, Map<String, String>>{
    // Общие.
    'home': {'ru': 'Главная', 'en': 'Home'},
    'dictionary': {'ru': 'Словарь', 'en': 'Dictionary'},
    'profile': {'ru': 'Профиль', 'en': 'Profile'},
    'settings': {'ru': 'Настройки', 'en': 'Settings'},
    'back': {'ru': 'Назад', 'en': 'Back'},
    'startLesson': {'ru': 'Начать урок', 'en': 'Start lesson'},
    'words': {'ru': 'слов', 'en': 'words'},
    'section.study': {'ru': 'Обучение', 'en': 'Study'},
    'section.games': {'ru': 'Тренировки', 'en': 'Practice'},
    'check': {'ru': 'Проверить', 'en': 'Check'},
    'next': {'ru': 'Далее', 'en': 'Next'},
    'incorrect': {'ru': 'Неверно', 'en': 'Wrong'},
    'correct': {'ru': 'Верно!', 'en': 'Correct!'},
    'explain': {'ru': 'Маффин объясняет', 'en': 'Muffin explains'},
    'cancel': {'ru': 'Отмена', 'en': 'Cancel'},
    'save': {'ru': 'Сохранить', 'en': 'Save'},
    'retry': {'ru': 'Повторить', 'en': 'Retry'},
    'loading': {'ru': 'Загрузка…', 'en': 'Loading…'},
    'saveFailed': {
      'ru': 'Не удалось сохранить настройки',
      'en': 'Failed to save settings',
    },
    'language': {'ru': 'Язык', 'en': 'Language'},
    'levelTooltip': {'ru': 'Уровень английского', 'en': 'English level'},
    'assistant': {'ru': 'Маффин', 'en': 'Muffin'},
    // Главная.
    'weakWords': {'ru': 'Сложные ({n})', 'en': 'Weak ({n})'},
    'smartReview': {'ru': 'Smart ({n})', 'en': 'Smart ({n})'},
    'allWordsLearned': {'ru': 'Все слова изучены', 'en': 'All words learned'},
    'word.one': {'ru': 'слово', 'en': 'word'},
    'word.few': {'ru': 'слова', 'en': 'words'},
    'word.many': {'ru': 'слов', 'en': 'words'},
    'game.errorHunter': {'ru': 'Охота на ошибки', 'en': 'Error Hunter'},
    'game.cloze': {'ru': 'Заполни пропуск', 'en': 'Gap fill'},
    'game.scramble': {'ru': 'Собери слово', 'en': 'Word Scramble'},
    'game.memory': {'ru': 'Мемори', 'en': 'Memory'},
    'game.typing': {'ru': 'Скорость печати', 'en': 'Typing Speed'},
    'game.phrasebook': {'ru': 'Разговорник', 'en': 'Phrasebook'},
    'game.dictation': {'ru': 'Аудио-диктант', 'en': 'Dictation'},
    'game.reading': {'ru': 'Чтение', 'en': 'Reading'},
    'game.sentenceBuilder': {
      'ru': 'Собери предложение',
      'en': 'Sentence Builder',
    },
    'game.listeningV2': {
      'ru': 'Аудио-диктант предложений',
      'en': 'Sentence Dictation',
    },
    // Серия.
    'streak.start': {
      'ru': 'Начни серию сегодня',
      'en': 'Start your streak today',
    },
    'streak.inARow': {'ru': 'подряд', 'en': 'in a row'},
    'day.one': {'ru': 'день', 'en': 'day'},
    'day.few': {'ru': 'дня', 'en': 'days'},
    'day.many': {'ru': 'дней', 'en': 'days'},
    'streak.milestone7': {
      'ru': '🎉 7 дней! Молодец',
      'en': '🎉 7 days! Well done',
    },
    'streak.milestoneFire': {
      'ru': '🔥 {n} дней! Огонь',
      'en': '🔥 {n} days! On fire',
    },
    'streak.milestone365': {
      'ru': '🎉 365 дней подряд!',
      'en': '🎉 365 days in a row!',
    },
    'streak.until': {'ru': 'До 7 дней: {n}', 'en': '{n} to 7 days'},
    'streak.freezeUsed': {'ru': 'Freeze использован', 'en': 'Freeze used'},
    // Дневная цель.
    'goal.wordsToday': {
      'ru': '{a} / {b} слов сегодня',
      'en': '{a} / {b} words today',
    },
    // Ежедневное задание.
    'challenge.review20': {'ru': 'Повтори 20 слов', 'en': 'Review 20 words'},
    'challenge.streak10': {
      'ru': 'Серия из 10 верных',
      'en': '10 correct in a row',
    },
    'challenge.new5': {'ru': 'Выучи 5 новых слов', 'en': 'Learn 5 new words'},
    'challenge.noMistakes': {
      'ru': '10 без ошибок',
      'en': '10 without mistakes',
    },
    'challenge.claim': {'ru': 'Забрать +{n} XP', 'en': 'Claim +{n} XP'},
    'challenge.done': {'ru': '✓ Выполнено', 'en': '✓ Completed'},
    'challenge.claimFailed': {
      'ru': 'Не удалось забрать награду',
      'en': 'Failed to claim reward',
    },
    'challenge.streak': {'ru': 'Серия: {n}', 'en': 'Streak: {n}'},
    'challenge.best': {'ru': 'Лучший: {n}', 'en': 'Best: {n}'},
    'xp.gained': {'ru': '+{n} XP', 'en': '+{n} XP'},
    // Профиль.
    'profile.learner': {'ru': 'Learner', 'en': 'Learner'},
    'profile.level': {'ru': 'Уровень: {level}', 'en': 'Level: {level}'},
    'profile.streak': {'ru': 'Серия', 'en': 'Streak'},
    'profile.words': {'ru': 'Слов', 'en': 'Words'},
    'profile.xp': {'ru': 'XP', 'en': 'XP'},
    'profile.achievements': {
      'ru': 'Достижения ({a}/{b})',
      'en': 'Achievements ({a}/{b})',
    },
    'profile.all': {'ru': 'Все >', 'en': 'All >'},
    'profile.allAchievementsTooltip': {
      'ru': 'Все достижения',
      'en': 'All achievements',
    },
    'profile.noAchievements': {
      'ru': 'Пока нет достижений. Выполняй задания!',
      'en': 'No achievements yet. Complete challenges!',
    },
    // Профиль: никнейм и аватар (Phase 28c, ADR-044).
    'profile.changeAvatar': {'ru': 'Сменить аватар', 'en': 'Change avatar'},
    'profile.removeAvatar': {'ru': 'Удалить фото', 'en': 'Remove photo'},
    'profile.gallery': {'ru': 'Галерея', 'en': 'Gallery'},
    'profile.enterNickname': {'ru': 'Введите никнейм', 'en': 'Enter nickname'},
    'profile.nicknameSaved': {'ru': 'Никнейм сохранён', 'en': 'Nickname saved'},
    'profile.saveNickname': {'ru': 'Сохранить', 'en': 'Save'},
    'profile.personalization': {
      'ru': 'Персонализация',
      'en': 'Personalization',
    },
    'profile.changeNickname': {
      'ru': 'Сменить никнейм',
      'en': 'Change nickname',
    },
    'bulk.wordsInTask': {'ru': 'Слова в задании', 'en': 'Words in the task'},
    // Достижения (ключи AchievementType.key).
    'achievement.streak_7': {'ru': '7 дней подряд', 'en': '7-day streak'},
    'achievement.streak_30': {'ru': '30 дней подряд', 'en': '30-day streak'},
    'achievement.streak_100': {'ru': '100 дней!', 'en': '100 days!'},
    'achievement.words_100': {'ru': '100 слов', 'en': '100 words'},
    'achievement.words_500': {'ru': '500 слов', 'en': '500 words'},
    'achievement.words_1000': {'ru': '1000 слов!', 'en': '1000 words!'},
    'achievement.perfect_10': {
      'ru': '10 верных подряд',
      'en': '10 correct in a row',
    },
    'achievement.perfect_50': {
      'ru': '50 верных подряд',
      'en': '50 correct in a row',
    },
    'achievement.daily_7': {'ru': '7 челленджей', 'en': '7 challenges'},
    'achievement.first_lesson': {'ru': 'Первый урок', 'en': 'First lesson'},
    'achievement.answers_100': {'ru': '100 ответов', 'en': '100 answers'},
    'achievement.answers_500': {'ru': '500 ответов', 'en': '500 answers'},
    'achievement.answers_1000': {'ru': '1000 ответов', 'en': '1000 answers'},
    'achievement.answers_5000': {'ru': '5000 ответов', 'en': '5000 answers'},
    'achievement.correct_100': {'ru': '100 верных', 'en': '100 correct'},
    'achievement.correct_500': {'ru': '500 верных', 'en': '500 correct'},
    'achievement.streak_14': {'ru': '14 дней подряд', 'en': '14-day streak'},
    'achievement.streak_60': {'ru': '60 дней подряд', 'en': '60-day streak'},
    'achievement.streak_365': {'ru': '365 дней!', 'en': '365 days!'},
    'achievement.words_2000': {'ru': '2000 слов', 'en': '2000 words'},
    'achievement.words_5000': {'ru': '5000 слов!', 'en': '5000 words!'},
    'achievement.perfect_100': {
      'ru': '100 верных подряд',
      'en': '100 correct in a row',
    },
    'achievement.daily_30': {'ru': '30 челленджей', 'en': '30 challenges'},
    'achievement.xp_1000': {'ru': '1000 XP', 'en': '1000 XP'},
    'achievement.xp_5000': {'ru': '5000 XP', 'en': '5000 XP'},
    'achievement.xp_10000': {'ru': '10000 XP!', 'en': '10000 XP!'},
    'achievement.chat_10': {'ru': '10 сообщений', 'en': '10 messages'},
    'achievement.chat_50': {'ru': '50 сообщений', 'en': '50 messages'},
    'achievement.chat_100': {'ru': '100 сообщений', 'en': '100 messages'},
    'achievement.typing_10': {'ru': '10 заездов', 'en': '10 runs'},
    'achievement.first_coin': {'ru': 'Первая монета', 'en': 'First coin'},
    'achievement.shopaholic': {'ru': 'Шопоголик', 'en': 'Shopaholic'},
    'achievement.stylish': {'ru': 'Стильный', 'en': 'Stylish'},
    'achievement.dark_side': {'ru': 'Тёмная сторона', 'en': 'Dark side'},
    'achievement.polyglot_b1': {'ru': 'Полиглот', 'en': 'Polyglot'},
    'achievement.speedster': {'ru': 'Скоростной', 'en': 'Speedster'},
    'achievement.muffin_fan': {'ru': 'Маффин-фанат', 'en': 'Muffin fan'},
    'achievement.collector': {'ru': 'Коллекционер', 'en': 'Collector'},
    'achievement.perfectionist': {'ru': 'Перфекционист', 'en': 'Perfectionist'},
    'achievement.champion': {'ru': 'Чемпион', 'en': 'Champion'},
    'achievement.streak_3': {'ru': '3 дня подряд', 'en': '3-day streak'},
    'achievement.streak_21': {'ru': '21 день подряд', 'en': '21-day streak'},
    'achievement.streak_90': {'ru': '90 дней подряд', 'en': '90-day streak'},
    'achievement.streak_180': {'ru': '180 дней подряд', 'en': '180-day streak'},
    'achievement.reviews_10': {'ru': '10 повторений', 'en': '10 reviews'},
    'achievement.reviews_50': {'ru': '50 повторений', 'en': '50 reviews'},
    'achievement.reviews_250': {'ru': '250 повторений', 'en': '250 reviews'},
    'achievement.reviews_2000': {'ru': '2000 повторений', 'en': '2000 reviews'},
    'achievement.reviews_10000': {
      'ru': '10000 повторений',
      'en': '10000 reviews',
    },
    'achievement.correct_1000': {'ru': '1000 верных', 'en': '1000 correct'},
    'achievement.correct_5000': {'ru': '5000 верных', 'en': '5000 correct'},
    'achievement.perfect_25': {'ru': '25 верных подряд', 'en': '25 in a row'},
    'achievement.perfect_200': {
      'ru': '200 верных подряд',
      'en': '200 in a row',
    },
    'achievement.lessons_10': {'ru': '10 уроков', 'en': '10 lessons'},
    'achievement.lessons_50': {'ru': '50 уроков', 'en': '50 lessons'},
    'achievement.lessons_100': {'ru': '100 уроков', 'en': '100 lessons'},
    'achievement.perfect_lessons_5': {
      'ru': '5 идеальных уроков',
      'en': '5 perfect lessons',
    },
    'achievement.perfect_lessons_20': {
      'ru': '20 идеальных уроков',
      'en': '20 perfect lessons',
    },
    'achievement.food_words_20': {'ru': 'Гурман', 'en': 'Foodie'},
    'achievement.animal_words_20': {'ru': 'Зоолог', 'en': 'Zoologist'},
    'achievement.cloze_10': {'ru': '10 Cloze', 'en': '10 Cloze'},
    'achievement.cloze_50': {'ru': '50 Cloze', 'en': '50 Cloze'},
    'achievement.cloze_perfect_10': {
      'ru': '10 идеальных Cloze',
      'en': '10 perfect Cloze',
    },
    'achievement.scramble_10': {'ru': '10 сборов', 'en': '10 scrambles'},
    'achievement.scramble_50': {'ru': '50 сборов', 'en': '50 scrambles'},
    'achievement.typing_25': {'ru': '25 заездов', 'en': '25 runs'},
    'achievement.typing_100': {'ru': '100 заездов', 'en': '100 runs'},
    'achievement.typing_fast': {'ru': 'Спринтер', 'en': 'Sprinter'},
    'achievement.typing_perfect_5': {
      'ru': '5 идеальных заездов',
      'en': '5 perfect runs',
    },
    'achievement.memory_10': {'ru': '10 игр памяти', 'en': '10 memory games'},
    'achievement.memory_50': {'ru': '50 игр памяти', 'en': '50 memory games'},
    'achievement.dictation_10': {'ru': '10 диктантов', 'en': '10 dictations'},
    'achievement.dictation_50': {'ru': '50 диктантов', 'en': '50 dictations'},
    'achievement.listening_10': {'ru': '10 аудирований', 'en': '10 listening'},
    'achievement.error_hunter_10': {'ru': '10 охот', 'en': '10 hunts'},
    'achievement.error_hunter_50': {'ru': '50 охот', 'en': '50 hunts'},
    'achievement.sentence_builder_10': {'ru': '10 сборок', 'en': '10 builds'},
    'achievement.sentence_builder_50': {'ru': '50 сборок', 'en': '50 builds'},
    'achievement.games_perfect_25': {
      'ru': '25 идеальных игр',
      'en': '25 perfect games',
    },
    'achievement.games_sessions_100': {'ru': '100 игр', 'en': '100 games'},
    'achievement.words_50': {'ru': '50 слов', 'en': '50 words'},
    'achievement.words_250': {'ru': '250 слов', 'en': '250 words'},
    'achievement.words_750': {'ru': '750 слов', 'en': '750 words'},
    'achievement.words_1500': {'ru': '1500 слов', 'en': '1500 words'},
    'achievement.words_3000': {'ru': '3000 слов', 'en': '3000 words'},
    'achievement.learning_100': {'ru': '100 в процессе', 'en': '100 learning'},
    'achievement.custom_10': {'ru': '10 своих слов', 'en': '10 custom words'},
    'achievement.custom_50': {'ru': '50 своих слов', 'en': '50 custom words'},
    'achievement.custom_100': {
      'ru': '100 своих слов',
      'en': '100 custom words',
    },
    'achievement.stories_5': {'ru': '5 рассказов', 'en': '5 stories'},
    'achievement.stories_15': {'ru': '15 рассказов', 'en': '15 stories'},
    'achievement.stories_all': {'ru': 'Все рассказы', 'en': 'All stories'},
    'achievement.phrasebook_10': {
      'ru': '10 разговорников',
      'en': '10 phrasebooks',
    },
    'achievement.categories_3': {'ru': '3 категории', 'en': '3 categories'},
    'achievement.categories_6': {'ru': '6 категорий', 'en': '6 categories'},
    'achievement.coins_1000': {'ru': '1000 монет', 'en': '1000 coins'},
    'achievement.coins_2500': {'ru': '2500 монет', 'en': '2500 coins'},
    'achievement.earned_500': {'ru': '500 заработано', 'en': '500 earned'},
    'achievement.earned_2000': {'ru': '2000 заработано', 'en': '2000 earned'},
    'achievement.earned_5000': {'ru': '5000 заработано', 'en': '5000 earned'},
    'achievement.purchases_10': {'ru': '10 покупок', 'en': '10 purchases'},
    'achievement.all_themes': {'ru': 'Все темы', 'en': 'All themes'},
    'achievement.all_frames': {'ru': 'Все рамки', 'en': 'All frames'},
    'achievement.full_set': {'ru': 'Полный сет', 'en': 'Full set'},
    'achievement.purchases_all': {'ru': 'Весь магазин', 'en': 'Whole shop'},
    'achievement.chat_25': {'ru': '25 сообщений', 'en': '25 messages'},
    'achievement.chat_200': {'ru': '200 сообщений', 'en': '200 messages'},
    'achievement.chat_500': {'ru': '500 сообщений', 'en': '500 messages'},
    'achievement.chat_1000': {'ru': '1000 сообщений', 'en': '1000 messages'},
    'achievement.word_parse_10': {'ru': '10 разборов', 'en': '10 parses'},
    'achievement.word_parse_50': {'ru': '50 разборов', 'en': '50 parses'},
    'achievement.word_parse_100': {'ru': '100 разборов', 'en': '100 parses'},
    'achievement.sentence_analysis_5': {
      'ru': '5 разборов предложений',
      'en': '5 sentence analyses',
    },
    'achievement.sentence_analysis_20': {
      'ru': '20 разборов предложений',
      'en': '20 sentence analyses',
    },
    'achievement.sentence_analysis_50': {
      'ru': '50 разборов предложений',
      'en': '50 sentence analyses',
    },
    'achievement.avatar_set': {'ru': 'С аватаром', 'en': 'With avatar'},
    'achievement.nickname_set': {'ru': 'С никнеймом', 'en': 'With nickname'},
    'achievement.achievements_10': {
      'ru': '10 достижений',
      'en': '10 achievements',
    },
    'achievement.achievements_50': {
      'ru': '50 достижений',
      'en': '50 achievements',
    },
    'achievement.achievements_day_10': {
      'ru': '10 за день',
      'en': '10 in a day',
    },
    // Описания достижений (тост; ключи AchievementType.key).
    'achievementDesc.streak_7': {
      'ru': 'Заходил 7 дней подряд',
      'en': 'Visited 7 days in a row',
    },
    'achievementDesc.streak_30': {
      'ru': 'Месяц без пропусков',
      'en': 'A month without skips',
    },
    'achievementDesc.streak_100': {'ru': 'Легенда', 'en': 'Legend'},
    'achievementDesc.words_100': {
      'ru': 'Изучил 100 слов',
      'en': 'Learned 100 words',
    },
    'achievementDesc.words_500': {
      'ru': 'Половина пути до 1000',
      'en': 'Halfway to 1000',
    },
    'achievementDesc.words_1000': {
      'ru': 'Мастер словаря',
      'en': 'Vocabulary master',
    },
    'achievementDesc.perfect_10': {'ru': 'Без ошибок', 'en': 'No mistakes'},
    'achievementDesc.perfect_50': {
      'ru': 'Идеальная серия',
      'en': 'Perfect streak',
    },
    'achievementDesc.daily_7': {
      'ru': 'Неделя челленджей',
      'en': 'A week of challenges',
    },
    'achievementDesc.first_lesson': {
      'ru': 'Начало пути',
      'en': 'The journey begins',
    },
    'achievementDesc.answers_100': {
      'ru': 'Сотня позади',
      'en': 'A hundred behind you',
    },
    'achievementDesc.answers_500': {
      'ru': 'Полтысячи!',
      'en': 'Half a thousand!',
    },
    'achievementDesc.answers_1000': {
      'ru': 'Тысяча слов сказано',
      'en': 'A thousand words said',
    },
    'achievementDesc.answers_5000': {'ru': 'Неудержимый', 'en': 'Unstoppable'},
    'achievementDesc.correct_100': {
      'ru': 'Сотня правильных',
      'en': 'A hundred correct',
    },
    'achievementDesc.correct_500': {
      'ru': 'Меткий стрелок',
      'en': 'Sharpshooter',
    },
    'achievementDesc.streak_14': {
      'ru': 'Две недели без пропусков',
      'en': 'Two weeks without skips',
    },
    'achievementDesc.streak_60': {'ru': 'Два месяца!', 'en': 'Two months!'},
    'achievementDesc.streak_365': {'ru': 'Целый год', 'en': 'A whole year'},
    'achievementDesc.words_2000': {'ru': 'Две тысячи!', 'en': 'Two thousand!'},
    'achievementDesc.words_5000': {'ru': 'Полиглот', 'en': 'Polyglot'},
    'achievementDesc.perfect_100': {'ru': 'Безупречно', 'en': 'Flawless'},
    'achievementDesc.daily_30': {
      'ru': 'Месяц заданий',
      'en': 'A month of challenges',
    },
    'achievementDesc.xp_1000': {
      'ru': 'Первая тысяча опыта',
      'en': 'First thousand XP',
    },
    'achievementDesc.xp_5000': {
      'ru': 'Опытный боец',
      'en': 'Experienced fighter',
    },
    'achievementDesc.xp_10000': {'ru': 'Легенда опыта', 'en': 'XP legend'},
    'achievementDesc.chat_10': {'ru': 'Первый диалог', 'en': 'First dialogue'},
    'achievementDesc.chat_50': {'ru': 'Общительный', 'en': 'Chatty'},
    'achievementDesc.chat_100': {
      'ru': 'Душа компании',
      'en': 'Life of the party',
    },
    'achievementDesc.typing_10': {'ru': 'Быстрые пальцы', 'en': 'Fast fingers'},
    'achievementDesc.first_coin': {
      'ru': 'Заработал первую монету',
      'en': 'Earned the first coin',
    },
    'achievementDesc.shopaholic': {
      'ru': 'Купил 5 предметов в магазине',
      'en': 'Bought 5 shop items',
    },
    'achievementDesc.stylish': {
      'ru': 'Экипировал рамку аватара',
      'en': 'Equipped an avatar frame',
    },
    'achievementDesc.dark_side': {
      'ru': 'Переключился на тёмную тему',
      'en': 'Switched to the dark theme',
    },
    'achievementDesc.polyglot_b1': {
      'ru': 'Прошёл сессию SRS на уровне B1',
      'en': 'Completed an SRS session at B1',
    },
    'achievementDesc.speedster': {
      'ru': 'Typing Speed без ошибок',
      'en': 'Typing Speed with no mistakes',
    },
    'achievementDesc.muffin_fan': {
      'ru': 'Отправил 50 сообщений в чат',
      'en': 'Sent 50 chat messages',
    },
    'achievementDesc.collector': {
      'ru': 'Накопил 500 монет',
      'en': 'Saved up 500 coins',
    },
    'achievementDesc.perfectionist': {
      'ru': 'Cloze Test без ошибок',
      'en': 'Cloze Test with no mistakes',
    },
    'achievementDesc.champion': {
      'ru': 'Прошёл все 12 игр',
      'en': 'Played all 12 games',
    },
    'achievementDesc.streak_3': {
      'ru': 'Заходил 3 дня подряд',
      'en': 'Visited 3 days in a row',
    },
    'achievementDesc.streak_21': {
      'ru': 'Три недели без пропусков',
      'en': 'Three weeks without gaps',
    },
    'achievementDesc.streak_90': {
      'ru': 'Три месяца подряд',
      'en': 'Three months in a row',
    },
    'achievementDesc.streak_180': {
      'ru': 'Полгода без пропусков',
      'en': 'Half a year without gaps',
    },
    'achievementDesc.reviews_10': {
      'ru': 'Сделал 10 повторений',
      'en': 'Completed 10 reviews',
    },
    'achievementDesc.reviews_50': {
      'ru': 'Сделал 50 повторений',
      'en': 'Completed 50 reviews',
    },
    'achievementDesc.reviews_250': {
      'ru': 'Сделал 250 повторений',
      'en': 'Completed 250 reviews',
    },
    'achievementDesc.reviews_2000': {
      'ru': 'Сделал 2000 повторений',
      'en': 'Completed 2000 reviews',
    },
    'achievementDesc.reviews_10000': {
      'ru': 'Сделал 10000 повторений',
      'en': 'Completed 10000 reviews',
    },
    'achievementDesc.correct_1000': {
      'ru': '1000 верных ответов всего',
      'en': '1000 correct answers total',
    },
    'achievementDesc.correct_5000': {
      'ru': '5000 верных ответов всего',
      'en': '5000 correct answers total',
    },
    'achievementDesc.perfect_25': {
      'ru': '25 верных ответов подряд',
      'en': '25 correct answers in a row',
    },
    'achievementDesc.perfect_200': {
      'ru': '200 верных ответов подряд',
      'en': '200 correct answers in a row',
    },
    'achievementDesc.lessons_10': {
      'ru': 'Завершил 10 уроков',
      'en': 'Finished 10 lessons',
    },
    'achievementDesc.lessons_50': {
      'ru': 'Завершил 50 уроков',
      'en': 'Finished 50 lessons',
    },
    'achievementDesc.lessons_100': {
      'ru': 'Завершил 100 уроков',
      'en': 'Finished 100 lessons',
    },
    'achievementDesc.perfect_lessons_5': {
      'ru': '5 уроков без ошибок',
      'en': '5 lessons without mistakes',
    },
    'achievementDesc.perfect_lessons_20': {
      'ru': '20 уроков без ошибок',
      'en': '20 lessons without mistakes',
    },
    'achievementDesc.food_words_20': {
      'ru': 'Выучил 20 слов категории «Еда»',
      'en': 'Learned 20 Food-category words',
    },
    'achievementDesc.animal_words_20': {
      'ru': 'Выучил 20 слов категории «Животные»',
      'en': 'Learned 20 Animals-category words',
    },
    'achievementDesc.cloze_10': {
      'ru': 'Прошёл 10 заданий Cloze',
      'en': 'Completed 10 Cloze tasks',
    },
    'achievementDesc.cloze_50': {
      'ru': 'Прошёл 50 заданий Cloze',
      'en': 'Completed 50 Cloze tasks',
    },
    'achievementDesc.cloze_perfect_10': {
      'ru': '10 заданий Cloze без ошибок',
      'en': '10 Cloze tasks without mistakes',
    },
    'achievementDesc.scramble_10': {
      'ru': 'Собрал 10 слов в Scramble',
      'en': 'Solved 10 Scramble puzzles',
    },
    'achievementDesc.scramble_50': {
      'ru': 'Собрал 50 слов в Scramble',
      'en': 'Solved 50 Scramble puzzles',
    },
    'achievementDesc.typing_25': {
      'ru': 'Завершил 25 заездов Typing Speed',
      'en': 'Finished 25 Typing Speed runs',
    },
    'achievementDesc.typing_100': {
      'ru': 'Завершил 100 заездов Typing Speed',
      'en': 'Finished 100 Typing Speed runs',
    },
    'achievementDesc.typing_fast': {
      'ru': 'Заезд Typing Speed быстрее 30 секунд',
      'en': 'A Typing Speed run under 30 seconds',
    },
    'achievementDesc.typing_perfect_5': {
      'ru': '5 заездов Typing Speed со 100%',
      'en': '5 Typing Speed runs at 100%',
    },
    'achievementDesc.memory_10': {
      'ru': 'Сыграл 10 игр на память',
      'en': 'Played 10 memory games',
    },
    'achievementDesc.memory_50': {
      'ru': 'Сыграл 50 игр на память',
      'en': 'Played 50 memory games',
    },
    'achievementDesc.dictation_10': {
      'ru': 'Прошёл 10 диктантов',
      'en': 'Completed 10 dictations',
    },
    'achievementDesc.dictation_50': {
      'ru': 'Прошёл 50 диктантов',
      'en': 'Completed 50 dictations',
    },
    'achievementDesc.listening_10': {
      'ru': 'Прошёл 10 заданий Listening',
      'en': 'Completed 10 Listening tasks',
    },
    'achievementDesc.error_hunter_10': {
      'ru': 'Прошёл 10 заданий Error Hunter',
      'en': 'Completed 10 Error Hunter tasks',
    },
    'achievementDesc.error_hunter_50': {
      'ru': 'Прошёл 50 заданий Error Hunter',
      'en': 'Completed 50 Error Hunter tasks',
    },
    'achievementDesc.sentence_builder_10': {
      'ru': 'Собрал 10 предложений в Sentence Builder',
      'en': 'Built 10 sentences in Sentence Builder',
    },
    'achievementDesc.sentence_builder_50': {
      'ru': 'Собрал 50 предложений в Sentence Builder',
      'en': 'Built 50 sentences in Sentence Builder',
    },
    'achievementDesc.games_perfect_25': {
      'ru': '25 игр без ошибок',
      'en': '25 games without mistakes',
    },
    'achievementDesc.games_sessions_100': {
      'ru': 'Завершил 100 игровых сессий',
      'en': 'Finished 100 game sessions',
    },
    'achievementDesc.words_50': {
      'ru': 'Выучил 50 слов',
      'en': 'Learned 50 words',
    },
    'achievementDesc.words_250': {
      'ru': 'Выучил 250 слов',
      'en': 'Learned 250 words',
    },
    'achievementDesc.words_750': {
      'ru': 'Выучил 750 слов',
      'en': 'Learned 750 words',
    },
    'achievementDesc.words_1500': {
      'ru': 'Выучил 1500 слов',
      'en': 'Learned 1500 words',
    },
    'achievementDesc.words_3000': {
      'ru': 'Выучил 3000 слов',
      'en': 'Learned 3000 words',
    },
    'achievementDesc.learning_100': {
      'ru': '100 слов в процессе изучения',
      'en': '100 words in progress',
    },
    'achievementDesc.custom_10': {
      'ru': 'Добавил 10 своих слов',
      'en': 'Added 10 custom words',
    },
    'achievementDesc.custom_50': {
      'ru': 'Добавил 50 своих слов',
      'en': 'Added 50 custom words',
    },
    'achievementDesc.custom_100': {
      'ru': 'Добавил 100 своих слов',
      'en': 'Added 100 custom words',
    },
    'achievementDesc.stories_5': {
      'ru': 'Прочитал 5 рассказов',
      'en': 'Read 5 stories',
    },
    'achievementDesc.stories_15': {
      'ru': 'Прочитал 15 рассказов',
      'en': 'Read 15 stories',
    },
    'achievementDesc.stories_all': {
      'ru': 'Прочитал все 34 рассказа',
      'en': 'Read all 34 stories',
    },
    'achievementDesc.phrasebook_10': {
      'ru': '10 сессий разговорника',
      'en': '10 phrasebook sessions',
    },
    'achievementDesc.categories_3': {
      'ru': 'Выучил слова из 3 категорий',
      'en': 'Learned words from 3 categories',
    },
    'achievementDesc.categories_6': {
      'ru': 'Выучил слова из 6 категорий',
      'en': 'Learned words from 6 categories',
    },
    'achievementDesc.coins_1000': {
      'ru': 'Накопил 1000 монет',
      'en': 'Saved up 1000 coins',
    },
    'achievementDesc.coins_2500': {
      'ru': 'Накопил 2500 монет',
      'en': 'Saved up 2500 coins',
    },
    'achievementDesc.earned_500': {
      'ru': 'Заработал 500 монет всего',
      'en': 'Earned 500 coins total',
    },
    'achievementDesc.earned_2000': {
      'ru': 'Заработал 2000 монет всего',
      'en': 'Earned 2000 coins total',
    },
    'achievementDesc.earned_5000': {
      'ru': 'Заработал 5000 монет всего',
      'en': 'Earned 5000 coins total',
    },
    'achievementDesc.purchases_10': {
      'ru': 'Купил 10 предметов',
      'en': 'Bought 10 items',
    },
    'achievementDesc.all_themes': {
      'ru': 'Купил все темы оформления',
      'en': 'Bought all themes',
    },
    'achievementDesc.all_frames': {
      'ru': 'Купил все рамки аватара',
      'en': 'Bought all avatar frames',
    },
    'achievementDesc.full_set': {
      'ru': 'Экипировал рамку, тему, шрифт и цвет',
      'en': 'Equipped frame, theme, font and color',
    },
    'achievementDesc.purchases_all': {
      'ru': 'Купил все товары каталога',
      'en': 'Bought every catalog item',
    },
    'achievementDesc.chat_25': {
      'ru': 'Отправил 25 сообщений Маффину',
      'en': 'Sent 25 messages to Muffin',
    },
    'achievementDesc.chat_200': {
      'ru': 'Отправил 200 сообщений Маффину',
      'en': 'Sent 200 messages to Muffin',
    },
    'achievementDesc.chat_500': {
      'ru': 'Отправил 500 сообщений Маффину',
      'en': 'Sent 500 messages to Muffin',
    },
    'achievementDesc.chat_1000': {
      'ru': 'Отправил 1000 сообщений Маффину',
      'en': 'Sent 1000 messages to Muffin',
    },
    'achievementDesc.word_parse_10': {
      'ru': 'Разобрал 10 слов с Маффином',
      'en': 'Parsed 10 words with Muffin',
    },
    'achievementDesc.word_parse_50': {
      'ru': 'Разобрал 50 слов с Маффином',
      'en': 'Parsed 50 words with Muffin',
    },
    'achievementDesc.word_parse_100': {
      'ru': 'Разобрал 100 слов с Маффином',
      'en': 'Parsed 100 words with Muffin',
    },
    'achievementDesc.sentence_analysis_5': {
      'ru': 'Разобрал 5 предложений',
      'en': 'Analyzed 5 sentences',
    },
    'achievementDesc.sentence_analysis_20': {
      'ru': 'Разобрал 20 предложений',
      'en': 'Analyzed 20 sentences',
    },
    'achievementDesc.sentence_analysis_50': {
      'ru': 'Разобрал 50 предложений',
      'en': 'Analyzed 50 sentences',
    },
    'achievementDesc.avatar_set': {
      'ru': 'Установил аватар',
      'en': 'Set an avatar',
    },
    'achievementDesc.nickname_set': {
      'ru': 'Заполнил никнейм',
      'en': 'Set a nickname',
    },
    'achievementDesc.achievements_10': {
      'ru': 'Открыл 10 достижений',
      'en': 'Unlocked 10 achievements',
    },
    'achievementDesc.achievements_50': {
      'ru': 'Открыл 50 достижений',
      'en': 'Unlocked 50 achievements',
    },
    'achievementDesc.achievements_day_10': {
      'ru': 'Открыл 10 достижений за один день',
      'en': 'Unlocked 10 achievements in one day',
    },
    'achievement.reward': {
      'ru': 'Достижение: {title}! +{n}',
      'en': 'Achievement: {title}! +{n}',
    },
    'coin.one': {'ru': 'монета', 'en': 'coin'},
    'coin.few': {'ru': 'монеты', 'en': 'coins'},
    'coin.many': {'ru': 'монет', 'en': 'coins'},
    // Аналитика.
    'analytics.failed': {
      'ru': 'Не удалось загрузить аналитику',
      'en': 'Failed to load analytics',
    },
    'analytics.total': {'ru': 'Всего', 'en': 'Total'},
    'analytics.mastered': {'ru': 'Выучено', 'en': 'Mastered'},
    'analytics.learning': {'ru': 'Изучаю', 'en': 'Learning'},
    'analytics.new': {'ru': 'Новые', 'en': 'New'},
    'analytics.last7': {'ru': 'За 7 дней', 'en': 'Last 7 days'},
    'analytics.hard': {'ru': 'Трудные слова', 'en': 'Hard words'},
    'analytics.noLapses': {'ru': 'Пока нет провалов', 'en': 'No lapses yet'},
    'lapse.one': {'ru': 'провал', 'en': 'lapse'},
    'lapse.few': {'ru': 'провала', 'en': 'lapses'},
    'lapse.many': {'ru': 'провалов', 'en': 'lapses'},
    'analytics.projectionNone': {
      'ru': 'Прогноз mastery: —',
      'en': 'Mastery projection: —',
    },
    'analytics.projection': {
      'ru': 'Все слова mastered к {d}',
      'en': 'All words mastered by {d}',
    },
    'weekday.1': {'ru': 'Пн', 'en': 'Mon'},
    'weekday.2': {'ru': 'Вт', 'en': 'Tue'},
    'weekday.3': {'ru': 'Ср', 'en': 'Wed'},
    'weekday.4': {'ru': 'Чт', 'en': 'Thu'},
    'weekday.5': {'ru': 'Пт', 'en': 'Fri'},
    'weekday.6': {'ru': 'Сб', 'en': 'Sat'},
    'weekday.7': {'ru': 'Вс', 'en': 'Sun'},
    // Настройки.
    'settings.dailyLimits': {'ru': 'Дневные лимиты', 'en': 'Daily limits'},
    'settings.newPerDay': {
      'ru': 'Новых слов в день',
      'en': 'New words per day',
    },
    'settings.reviewsPerDay': {
      'ru': 'Повторений в день',
      'en': 'Reviews per day',
    },
    'settings.tts': {'ru': 'Озвучка', 'en': 'TTS'},
    'settings.voice': {'ru': 'Голос', 'en': 'Voice'},
    'settings.theme': {'ru': 'Тема', 'en': 'Theme'},
    'settings.themeSystem': {'ru': 'Как в системе', 'en': 'System'},
    'settings.themeLight': {'ru': 'Светлая', 'en': 'Light'},
    'settings.themeDark': {'ru': 'Тёмная', 'en': 'Dark'},
    'settings.speechRate': {'ru': 'Скорость речи', 'en': 'Speech rate'},
    'settings.ttsFailed': {'ru': 'Озвучка недоступна', 'en': 'TTS unavailable'},
    // Диагностика TTS по этапам (Phase 67).
    'tts.errorInit': {
      'ru': 'Ошибка загрузки модели',
      'en': 'Model loading error',
    },
    'tts.errorSynthesis': {
      'ru': 'Ошибка синтеза речи',
      'en': 'Speech synthesis error',
    },
    'tts.errorPlayback': {
      'ru': 'Ошибка воспроизведения',
      'en': 'Playback error',
    },
    'settings.backup': {'ru': 'Резервная копия', 'en': 'Backup'},
    'settings.achievements': {'ru': 'Достижения', 'en': 'Achievements'},
    'settings.achievementsSubtitle': {
      'ru': 'Серии, слова, идеальные ответы',
      'en': 'Streaks, words, perfect answers',
    },
    'settings.categories': {
      'ru': 'Управление категориями',
      'en': 'Manage categories',
    },
    'settings.categoriesSubtitle': {
      'ru': 'Создать свою категорию',
      'en': 'Create your own category',
    },
    'settings.categoryCreated': {
      'ru': 'Категория «{name}» создана',
      'en': 'Category "{name}" created',
    },
    'settings.export': {'ru': 'Экспорт', 'en': 'Export'},
    'settings.exportSubtitle': {
      'ru': 'JSON в буфер обмена',
      'en': 'JSON to clipboard',
    },
    'settings.import': {'ru': 'Импорт', 'en': 'Import'},
    'settings.importSubtitle': {
      'ru': 'Вставить JSON из буфера',
      'en': 'Paste JSON from clipboard',
    },
    'settings.importDone': {
      'ru': 'Данные импортированы',
      'en': 'Data imported',
    },
    'settings.cloud': {'ru': 'Синхронизация', 'en': 'Cloud sync'},
    'settings.cloudUnavailable': {
      'ru': 'Синхронизация недоступна',
      'en': 'Sync unavailable',
    },
    'settings.cloudNoKeys': {
      'ru': 'Ключи Supabase не переданы при сборке',
      'en': 'Supabase keys were not provided at build time',
    },
    'settings.signIn': {'ru': 'Войти через Email', 'en': 'Sign in with Email'},
    'settings.signInSubtitle': {
      'ru': 'Пришлём ссылку для входа',
      'en': 'We will send a sign-in link',
    },
    'settings.syncNow': {'ru': 'Синхронизировать сейчас', 'en': 'Sync now'},
    'settings.signOut': {'ru': 'Выйти', 'en': 'Sign out'},
    'settings.syncResult': {
      'ru': 'Отправлено {a}, получено {b}',
      'en': 'Sent {a}, received {b}',
    },
    'settings.syncFailed': {
      'ru': 'Не удалось синхронизироваться',
      'en': 'Sync failed',
    },
    'settings.linkSent': {
      'ru': 'Ссылка отправлена на {email}',
      'en': 'Link sent to {email}',
    },
    'settings.linkFailed': {
      'ru': 'Не удалось отправить ссылку',
      'en': 'Failed to send link',
    },
    'settings.dangerZone': {'ru': 'Опасная зона', 'en': 'Danger zone'},
    'settings.reset': {'ru': 'Сбросить прогресс', 'en': 'Reset progress'},
    'settings.resetSubtitle': {
      'ru': 'Словарь и настройки останутся',
      'en': 'Dictionary and settings will stay',
    },
    'settings.resetConfirmTitle': {
      'ru': 'Сбросить прогресс?',
      'en': 'Reset progress?',
    },
    'settings.resetConfirmBody': {
      'ru':
          'Словарь останется, прогресс, логи и статистика будут удалены. '
          'Продолжить?',
      'en':
          'The dictionary will stay; progress, logs and stats will be '
          'deleted. Continue?',
    },
    'settings.resetConfirm': {'ru': 'Сбросить', 'en': 'Reset'},
    'settings.resetDone': {'ru': 'Прогресс сброшен', 'en': 'Progress reset'},
    'settings.resetFailed': {
      'ru': 'Не удалось сбросить прогресс',
      'en': 'Failed to reset progress',
    },
    'settings.howItWorks': {'ru': 'Как это работает', 'en': 'How it works'},
    'settings.onboarding': {
      'ru': 'Короткий онбординг',
      'en': 'Quick onboarding',
    },
    'settings.analytics': {'ru': 'Аналитика', 'en': 'Analytics'},
    'settings.reminders': {'ru': 'Напоминания', 'en': 'Reminders'},
    'settings.remindersToggle': {
      'ru': 'Включить напоминания',
      'en': 'Enable reminders',
    },
    'settings.remindersDaily': {
      'ru': 'Ежедневно в {time}',
      'en': 'Daily at {time}',
    },
    'settings.remindersOff': {'ru': 'Выключены', 'en': 'Off'},
    'settings.reminderTime': {'ru': 'Время напоминания', 'en': 'Reminder time'},
    'settings.reminderFailed': {
      'ru': 'Не удалось обновить напоминание',
      'en': 'Failed to update reminder',
    },
    'settings.loadFailed': {
      'ru': 'Не удалось загрузить настройки',
      'en': 'Failed to load settings',
    },
    'email.title': {'ru': 'Вход по email', 'en': 'Email sign-in'},
    'email.label': {'ru': 'Email', 'en': 'Email'},
    'email.check': {'ru': 'Проверьте адрес', 'en': 'Check the address'},
    'email.send': {'ru': 'Отправить', 'en': 'Send'},
    // Словарь.
    'dictionary.search': {'ru': 'Поиск...', 'en': 'Search...'},
    'dictionary.add': {'ru': 'Добавить слово', 'en': 'Add word'},
    'dictionary.added': {'ru': 'Добавлено', 'en': 'Added'},
    'dictionary.addedToLearning': {
      'ru': 'Слово добавлено в «Изучаю»',
      'en': 'Word added to "Learning"',
    },
    'dictionary.removedFromLearning': {
      'ru': 'Слово убрано из «Изучаю»',
      'en': 'Word removed from "Learning"',
    },
    'dictionary.all': {'ru': 'Все', 'en': 'All'},
    'dictionary.learning': {'ru': 'Изучаю', 'en': 'Learning'},
    'dictionary.mastered': {'ru': 'Выучено', 'en': 'Mastered'},
    'dictionary.allCategories': {'ru': 'Все категории', 'en': 'All categories'},
    'dictionary.allLevels': {'ru': 'Все уровни', 'en': 'All levels'},
    'dictionary.filterAll': {'ru': 'Все', 'en': 'All'},
    'dictionary.filterCategories': {'ru': 'Категории', 'en': 'Categories'},
    'dictionary.resetFilters': {
      'ru': 'Сбросить фильтры',
      'en': 'Reset filters',
    },
    'dictionary.addToLearning': {
      'ru': 'Добавить в изучение',
      'en': 'Add to learning',
    },
    'dictionary.markMastered': {
      'ru': 'Отметить выученным',
      'en': 'Mark as learned',
    },
    'dictionary.resetWord': {
      'ru': 'Удалить/Сбросить прогресс',
      'en': 'Delete/Reset progress',
    },
    'dictionary.category.animals': {'ru': 'Животные', 'en': 'Animals'},
    'dictionary.category.nature': {'ru': 'Природа', 'en': 'Nature'},
    'dictionary.category.food': {'ru': 'Еда', 'en': 'Food'},
    'dictionary.category.verbs': {'ru': 'Глаголы', 'en': 'Verbs'},
    'dictionary.category.adverbs': {'ru': 'Наречия', 'en': 'Adverbs'},
    'dictionary.category.adjectives': {
      'ru': 'Прилагательные',
      'en': 'Adjectives',
    },
    'dictionary.category.home': {'ru': 'Дом', 'en': 'Home'},
    'dictionary.category.clothes': {'ru': 'Одежда', 'en': 'Clothes'},
    'dictionary.category.hobbies': {'ru': 'Хобби', 'en': 'Hobbies'},
    'dictionary.category.datetime': {'ru': 'Дата и время', 'en': 'Date & Time'},
    'dictionary.category.languages': {'ru': 'Языки', 'en': 'Languages'},
    'dictionary.category.countries': {'ru': 'Страны', 'en': 'Countries'},
    'dictionary.category.colors': {'ru': 'Цвета', 'en': 'Colors'},
    'dictionary.category.transport': {'ru': 'Транспорт', 'en': 'Transport'},
    'dictionary.category.computers': {'ru': 'Компьютеры', 'en': 'Computers'},
    'dictionary.category.travel': {'ru': 'Путешествия', 'en': 'Travel'},
    'dictionary.category.health': {'ru': 'Здоровье', 'en': 'Health'},
    'dictionary.category.body': {'ru': 'Тело', 'en': 'Body'},
    'dictionary.category.weather': {'ru': 'Погода', 'en': 'Weather'},
    'dictionary.category.school': {'ru': 'Школа', 'en': 'School'},
    'dictionary.category.professions': {'ru': 'Профессии', 'en': 'Professions'},
    'dictionary.category.family': {'ru': 'Семья', 'en': 'Family'},
    'dictionary.emptySearch': {
      'ru': 'Ничего не найдено',
      'en': 'Nothing found',
    },
    'dictionary.emptyCategory': {
      'ru': 'В этой категории пока пусто',
      'en': 'This category is empty so far',
    },
    'dictionary.emptyLevel': {
      'ru': 'Для этого уровня пока пусто',
      'en': 'This level is empty so far',
    },
    'dictionary.emptyTab': {
      'ru': 'В этой вкладке пока пусто',
      'en': 'This tab is empty so far',
    },
    'dictionary.empty': {
      'ru': 'Словарь пуст — добавьте первое слово',
      'en': 'The dictionary is empty — add your first word',
    },
    'dictionary.loadFailed': {
      'ru': 'Не удалось загрузить словарь',
      'en': 'Failed to load the dictionary',
    },
    'wordStatus.new': {'ru': 'новое', 'en': 'new'},
    'wordStatus.learning': {'ru': 'изучаю', 'en': 'learning'},
    'wordStatus.mastered': {'ru': 'выучено', 'en': 'mastered'},
    'word.noExample': {'ru': 'Пример отсутствует', 'en': 'No example'},
    'word.translateButton': {'ru': 'Перевести', 'en': 'Translate'},
    'word.translateError': {
      'ru': 'Не удалось перевести',
      'en': 'Translation failed',
    },
    'noCategory': {'ru': 'Без категории', 'en': 'No category'},
    // Диалог добавления слова.
    'addWord.title': {'ru': 'Новое слово', 'en': 'New word'},
    'addWord.term': {'ru': 'Слово', 'en': 'Word'},
    'addWord.translation': {'ru': 'Перевод', 'en': 'Translation'},
    'addWord.transcription': {'ru': 'Транскрипция', 'en': 'Transcription'},
    'addWord.partOfSpeech': {'ru': 'Часть речи', 'en': 'Part of speech'},
    'addWord.category': {'ru': 'Категория', 'en': 'Category'},
    'addWord.level': {'ru': 'Уровень', 'en': 'Level'},
    'addWord.example': {'ru': 'Пример', 'en': 'Example'},
    'addWord.add': {'ru': 'Добавить', 'en': 'Add'},
    'addWord.enterTerm': {'ru': 'Введите слово', 'en': 'Enter a word'},
    'addWord.enterTranslation': {
      'ru': 'Введите перевод',
      'en': 'Enter a translation',
    },
    'addWord.saveFailed': {
      'ru': 'Не удалось сохранить слово',
      'en': 'Failed to save the word',
    },
    'addWord.exists': {
      'ru': '«{term}» уже есть в словаре',
      'en': '"{term}" is already in the dictionary',
    },
    'addWord.existingSenses': {
      'ru': 'Существующие значения:',
      'en': 'Existing senses:',
    },
    'addWord.addAnother': {
      'ru': 'Добавить ещё одно значение?',
      'en': 'Add another sense?',
    },
    'addWord.addAsNew': {'ru': 'Добавить как новое', 'en': 'Add as new'},
    'addWord.createCategory': {
      'ru': '+ Создать категорию…',
      'en': '+ Create category…',
    },
    // Экспорт / импорт.
    'export.copied': {
      'ru': 'Скопировано в буфер обмена',
      'en': 'Copied to clipboard',
    },
    'export.copyFailed': {
      'ru': 'Не удалось скопировать',
      'en': 'Failed to copy',
    },
    'export.close': {'ru': 'Закрыть', 'en': 'Close'},
    'export.copy': {'ru': 'Скопировать', 'en': 'Copy'},
    'export.buildFailed': {
      'ru': 'Не удалось собрать данные',
      'en': 'Failed to build the data',
    },
    'import.invalidJson': {
      'ru': 'Невалидный JSON: {msg}',
      'en': 'Invalid JSON: {msg}',
    },
    'import.unsupportedVersion': {
      'ru': 'Неподдерживаемая версия схемы: {n}',
      'en': 'Unsupported schema version: {n}',
    },
    'import.confirmBody': {
      'ru': 'Все данные будут заменены. Продолжить?',
      'en': 'All data will be replaced. Continue?',
    },
    'import.continue': {'ru': 'Продолжить', 'en': 'Continue'},
    'import.paste': {
      'ru': 'Вставьте JSON резервной копии:',
      'en': 'Paste the backup JSON:',
    },
    'import.action': {'ru': 'Импортировать', 'en': 'Import'},
    'import.failed': {
      'ru': 'Не удалось импортировать данные',
      'en': 'Failed to import the data',
    },
    // Диалог категории.
    'category.new': {'ru': 'Новая категория', 'en': 'New category'},
    'category.name': {'ru': 'Название', 'en': 'Name'},
    'category.color': {'ru': 'Цвет', 'en': 'Color'},
    'category.create': {'ru': 'Создать', 'en': 'Create'},
    'category.exists': {
      'ru': 'Категория уже существует',
      'en': 'Category already exists',
    },
    'category.createFailed': {
      'ru': 'Не удалось создать категорию',
      'en': 'Failed to create the category',
    },
    // Урок.
    'lesson.title': {'ru': 'Урок', 'en': 'Lesson'},
    'lesson.weak': {'ru': 'Сложные слова', 'en': 'Weak words'},
    'lesson.smart': {'ru': 'Умное повторение', 'en': 'Smart review'},
    'lesson.exitTitle': {'ru': 'Завершить сессию?', 'en': 'End the session?'},
    'lesson.exitBody': {
      'ru':
          'Прогресс текущей сессии сохранён. '
          'Недоделанные карточки вернутся в очередь.',
      'en':
          'Current session progress is saved. '
          'Unfinished cards will return to the queue.',
    },
    'lesson.exit': {'ru': 'Выйти', 'en': 'Exit'},
    'lesson.saveFailed': {
      'ru': 'Не удалось сохранить ответ',
      'en': 'Failed to save the answer',
    },
    'lesson.queueFailed': {
      'ru': 'Не удалось загрузить очередь',
      'en': 'Failed to load the queue',
    },
    'lesson.allDone': {'ru': 'На сегодня всё', 'en': 'All done for today'},
    'lesson.dontKnow': {'ru': 'Не знаю', 'en': "Don't know"},
    'lesson.know': {'ru': 'Знаю', 'en': 'Know'},
    // Итоги сессии и тост.
    'session.done': {'ru': 'Сессия завершена', 'en': 'Session complete'},
    'session.correct': {'ru': 'Верно: {a} из {b}', 'en': 'Correct: {a} of {b}'},
    'session.xp': {'ru': 'XP: {n}', 'en': 'XP: {n}'},
    'session.finish': {'ru': 'Готово', 'en': 'Done'},
    'toast.achievement': {'ru': '🏆 ДОСТИЖЕНИЕ!', 'en': '🏆 ACHIEVEMENT!'},
    // Карточка слова и помощник.
    'wordCard.tapToReveal': {
      'ru': 'Нажмите, чтобы увидеть перевод',
      'en': 'Tap to see the translation',
    },
    'wordCard.speak': {'ru': 'Озвучить', 'en': 'Speak'},
    'wordCard.hint': {'ru': 'Подсказка', 'en': 'Hint'},
    'wordCard.hintFailed': {
      'ru': 'Не удалось загрузить подсказку',
      'en': 'Failed to load the hint',
    },
    'helper.ask': {'ru': 'Спросить у Маффина', 'en': 'Ask Muffin'},
    'helper.gotIt': {'ru': 'Понятно', 'en': 'Got it'},
    'helper.failed': {
      'ru': 'Не удалось получить объяснение',
      'en': 'Failed to get the explanation',
    },
    // AI Word Helper (Phase 28b).
    'ai.askAi': {'ru': 'Спросить ИИ', 'en': 'Ask AI'},
    'ai.wordPrompt': {
      'ru':
          "Расскажи подробнее про слово '{term}' "
          '(перевод: {translation}{posBlock}). Какие у него формы, '
          'примеры использования и типичные ошибки?',
      'en':
          "Tell me more about the word '{term}' "
          '(translation: {translation}{posBlock}). What are its forms, '
          'usage examples and common mistakes?',
    },
    'ai.wordPromptPos': {
      'ru': ', часть речи: {pos}',
      'en': ', part of speech: {pos}',
    },
    'aiHelper.title': {'ru': 'Маффин о слове', 'en': 'Muffin: word helper'},
    'aiHelper.add': {'ru': 'Разобрать слово', 'en': 'Parse word'},
    'cloze.parseSentence': {
      'ru': 'Разобрать предложение',
      'en': 'Parse sentence',
    },
    'cloze.sentenceAnalysis': {
      'ru': 'Разбор предложения',
      'en': 'Sentence analysis',
    },
    'aiHelper.confirmAdd': {
      'ru': 'Добавить в словарь',
      'en': 'Add to dictionary',
    },
    'aiHelper.removeFromLearning': {
      'ru': 'Удалить из изучения',
      'en': 'Remove from learning',
    },
    'grammar.example': {'ru': 'Пример:', 'en': 'Example:'},
    'bulk.addToDictionary': {
      'ru': 'Добавить в словарь',
      'en': 'Add to dictionary',
    },
    'aiHelper.remove': {
      'ru': 'Удалить из словаря',
      'en': 'Remove from dictionary',
    },
    'aiHelper.dontKnow': {
      'ru': 'Не знаю слово',
      'en': "I don't know this word",
    },
    'aiHelper.removed': {'ru': 'Слово удалено', 'en': 'Word removed'},
    'aiHelper.removeTitle': {'ru': 'Удалить слово?', 'en': 'Remove word?'},
    'aiHelper.removeBody': {
      'ru': 'Слово «{term}» будет удалено из словаря вместе с прогрессом.',
      'en':
          'The word "{term}" will be removed from the dictionary with its '
          'progress.',
    },
    // Общие строки игр (Phase 31, BL-94).
    'common.nextTask': {'ru': 'Следующее задание', 'en': 'Next task'},
    'common.loadFailed': {'ru': 'Не удалось загрузить', 'en': 'Failed to load'},
    'common.emptyDictionary': {
      'ru': 'Добавьте слова в словарь',
      'en': 'Add words to the dictionary',
    },
    'common.again': {'ru': 'Ещё раз', 'en': 'Again'},
    'common.exit': {'ru': 'Выйти', 'en': 'Exit'},
    // Error Hunter.
    'game.errorHunter.instruction': {
      'ru': 'Найди ошибку и нажми на слово',
      'en': 'Find the error and tap the word',
    },
    'game.errorHunter.howCorrect': {
      'ru': 'Как правильно?',
      'en': 'What is the correct form?',
    },
    'game.errorHunter.generateFailed': {
      'ru': 'Не удалось сгенерировать задание, попробуйте еще раз',
      'en': 'Failed to generate the task, please try again',
    },
    // Scramble.
    'game.scramble.instruction': {
      'ru': 'Переведи и собери слово по буквам',
      'en': 'Translate and assemble the word letter by letter',
    },
    'game.scramble.clear': {'ru': 'Очистить', 'en': 'Clear'},
    'game.scramble.correctCount': {'ru': '{n} верно', 'en': '{n} correct'},
    'game.scramble.preparing': {
      'ru': 'Готовим задание...',
      'en': 'Preparing the task...',
    },
    'game.sentenceBuilder.instruction': {
      'ru': 'Собери предложение из слов',
      'en': 'Assemble the sentence',
    },
    'game.listeningV2.instruction': {
      'ru': 'Прослушай и запиши предложение',
      'en': 'Listen and write',
    },
    'game.listeningV2.showTranslation': {
      'ru': 'Показать перевод',
      'en': 'Show translation',
    },
    'game.listeningV2.hint': {
      'ru': 'Введите предложение...',
      'en': 'Enter the sentence...',
    },
    'game.listeningV2.wrongAnswer': {
      'ru': 'Неверно. Правильно: {s}',
      'en': 'Wrong. Correct: {s}',
    },
    // Dictation.
    'game.dictation.ttsUnavailable': {
      'ru': 'Озвучка недоступна',
      'en': 'Speech is unavailable',
    },
    'game.dictation.repeatHint': {
      'ru': 'Нажми, чтобы услышать ещё раз',
      'en': 'Tap to hear it again',
    },
    'game.dictation.nextWord': {'ru': 'Следующее слово', 'en': 'Next word'},
    'game.dictation.hint': {
      'ru': 'Введите слово...',
      'en': 'Enter the word...',
    },
    // Typing.
    'game.typing.saveFailed': {
      'ru': 'Не удалось сохранить результат',
      'en': 'Failed to save the result',
    },
    'game.typing.runDone': {'ru': 'Заезд завершён', 'en': 'Run complete'},
    'game.typing.accuracy': {'ru': 'Точность: {n}%', 'en': 'Accuracy: {n}%'},
    'game.typing.score': {'ru': 'Очки: {n}', 'en': 'Score: {n}'},
    'game.typing.wpm': {'ru': 'WPM: {n}', 'en': 'WPM: {n}'},
    'game.typing.results': {'ru': 'Результаты', 'en': 'Results'},
    'game.typing.filterOrder': {
      'ru': 'По очереди ответа',
      'en': 'Answer order',
    },
    'game.typing.filterCorrect': {
      'ru': 'Сначала правильные',
      'en': 'Correct first',
    },
    'game.typing.filterWrong': {
      'ru': 'Сначала неправильные',
      'en': 'Wrong first',
    },
    // Shop (Phase 57a).
    'shop': {'ru': 'Магазин', 'en': 'Shop'},
    'shop.coins': {'ru': 'Монеты', 'en': 'Coins'},
    // Имена товаров магазина: ключ = id товара (Phase 64a).
    'shop.item.frame_bronze': {'ru': 'Бронзовая рамка', 'en': 'Bronze Frame'},
    'shop.item.frame_silver': {'ru': 'Серебряная рамка', 'en': 'Silver Frame'},
    'shop.item.frame_gold': {'ru': 'Золотая рамка', 'en': 'Gold Frame'},
    'shop.item.frame_neon': {'ru': 'Неоновая рамка', 'en': 'Neon Frame'},
    'shop.item.frame_blood': {'ru': 'Кровавая рамка', 'en': 'Blood Frame'},
    'shop.item.frame_azure': {'ru': 'Лазурная рамка', 'en': 'Azure Frame'},
    'shop.item.frame_violet': {'ru': 'Фиолетовая рамка', 'en': 'Violet Frame'},
    'shop.item.frame_rose': {'ru': 'Розовая рамка', 'en': 'Rose Frame'},
    'shop.item.frame_ice': {'ru': 'Ледяная рамка', 'en': 'Ice Frame'},
    'shop.item.frame_obsidian': {
      'ru': 'Обсидиановая рамка',
      'en': 'Obsidian Frame',
    },
    'shop.item.theme_forest': {'ru': 'Лесная тема', 'en': 'Forest Theme'},
    'shop.item.theme_ocean': {'ru': 'Океанская тема', 'en': 'Ocean Theme'},
    'shop.item.theme_sunset': {'ru': 'Тема заката', 'en': 'Sunset Theme'},
    'shop.item.theme_cyberpunk': {
      'ru': 'Тема киберпанка',
      'en': 'Cyberpunk Theme',
    },
    'shop.item.theme_midnight': {
      'ru': 'Полночная тема',
      'en': 'Midnight Theme',
    },
    'shop.item.theme_crimson': {'ru': 'Багровая тема', 'en': 'Crimson Theme'},
    'shop.item.theme_sakura': {'ru': 'Тема сакуры', 'en': 'Sakura Theme'},
    'shop.item.theme_amber': {'ru': 'Янтарная тема', 'en': 'Amber Theme'},
    'shop.item.theme_arctic': {'ru': 'Арктическая тема', 'en': 'Arctic Theme'},
    'shop.item.theme_monochrome': {
      'ru': 'Монохромная тема',
      'en': 'Monochrome Theme',
    },
    'shop.item.font_serif': {'ru': 'Шрифт с засечками', 'en': 'Faust Antiqua'},
    'shop.item.font_mono': {'ru': 'Пиксельный шрифт', 'en': 'Konpyuta Font'},
    'shop.item.font_cursive': {
      'ru': 'Рукописный шрифт',
      'en': 'Handwritten Font',
    },
    'shop.item.font_inter': {'ru': 'Шрифт Inter', 'en': 'Inter Font'},
    'shop.item.font_roboto_slab': {
      'ru': 'Шрифт без засечек',
      'en': 'Helvetsia Font',
    },
    'shop.item.font_merriweather': {
      'ru': 'Округлый шрифт',
      'en': 'Sorbonne Font',
    },
    'shop.item.font_oswald': {'ru': 'Узкий шрифт', 'en': 'Blanchard Font'},
    'shop.item.font_lato': {'ru': 'Жирный шрифт', 'en': 'Burlington Black'},
    'shop.item.font_montserrat': {
      'ru': 'Декоративный шрифт',
      'en': 'Allegro Deco',
    },
    'shop.item.font_playfair': {
      'ru': 'Курсивный шрифт',
      'en': 'Ronaldson Italic',
    },
    'shop.item.text_teal': {'ru': 'Бирюзовый текст', 'en': 'Teal Text'},
    'shop.item.text_purple': {'ru': 'Фиолетовый текст', 'en': 'Purple Text'},
    'shop.item.text_crimson': {'ru': 'Багровый текст', 'en': 'Crimson Text'},
    'shop.item.text_green': {'ru': 'Зелёный текст', 'en': 'Green Text'},
    'shop.item.text_blue': {'ru': 'Синий текст', 'en': 'Blue Text'},
    'shop.item.text_neon': {'ru': 'Неоновый текст', 'en': 'Neon Text'},
    'shop.item.text_amber': {'ru': 'Янтарный текст', 'en': 'Amber Text'},
    'shop.item.text_rose': {'ru': 'Розовый текст', 'en': 'Rose Text'},
    'shop.item.text_ice': {'ru': 'Ледяной текст', 'en': 'Ice Text'},
    'shop.item.text_slate': {'ru': 'Сланцевый текст', 'en': 'Slate Text'},
    // Голоса озвучки Kokoro (Phase 66).
    'shop.item.voice_standard': {'ru': 'Стандартный', 'en': 'Standard'},
    'shop.item.voice_deep': {'ru': 'Адам', 'en': 'Adam'},
    'shop.item.voice_fast': {'ru': 'Белла', 'en': 'Bella'},
    'shop.item.voice_british': {
      'ru': 'Эмма (британский)',
      'en': 'Emma (British)',
    },
    'shop.item.voice_slow': {'ru': 'Сара', 'en': 'Sarah'},
    'shop.item.voice_bryce': {'ru': 'Брайс', 'en': 'Bryce'},
    'shop.item.voice_danny': {'ru': 'Дэнни', 'en': 'Danny'},
    // Shop storefront (Phase 57b).
    'shop.tabFrames': {'ru': 'Рамки', 'en': 'Frames'},
    'shop.tabThemes': {'ru': 'Темы', 'en': 'Themes'},
    'shop.tabFonts': {'ru': 'Шрифты', 'en': 'Fonts'},
    'shop.tabColors': {'ru': 'Цвет текста', 'en': 'Text color'},
    'shop.tabVoices': {'ru': 'Голоса', 'en': 'Voices'},
    'shop.buy': {'ru': 'Купить', 'en': 'Buy'},
    'shop.apply': {'ru': 'Применить', 'en': 'Apply'},
    'shop.try': {'ru': 'Попробовать', 'en': 'Try it'},
    'shop.reset': {'ru': 'Сбросить', 'en': 'Reset'},
    'shop.listen': {'ru': 'Прослушать', 'en': 'Listen'},
    'shop.chatPreviewUser': {
      'ru': 'Привет, как дела?',
      'en': 'Hi, how are you?',
    },
    // Учебный образец: Маффин отвечает по-английски в обоих языках.
    'shop.chatPreviewBot': {
      'ru': "I'm fine, and you?",
      'en': "I'm fine, and you?",
    },
    'shop.active': {'ru': 'Активно', 'en': 'Active'},
    'shop.notEnough': {'ru': 'Не хватает {n}', 'en': 'Need {n} more'},
    'shop.bought': {'ru': 'Куплено!', 'en': 'Purchased!'},
    'shop.applied': {'ru': 'Применено', 'en': 'Applied'},
    'shop.alreadyOwned': {'ru': 'Уже куплено', 'en': 'Already owned'},
    'shop.insufficientFunds': {
      'ru': 'Недостаточно монет',
      'en': 'Not enough coins',
    },
    // Memory.
    'game.memory.victory': {'ru': 'Победа!', 'en': 'Victory!'},
    'game.memory.victoryBody': {
      'ru': 'Все пары найдены за {n} ходов.',
      'en': 'All pairs found in {n} moves.',
    },
    'game.memory.moves': {'ru': 'Ходы: {n}', 'en': 'Moves: {n}'},
    'game.memory.restart': {'ru': 'Заново', 'en': 'Restart'},
    // Phrasebook.
    'game.phrasebook.notLoaded': {
      'ru': 'Фразы не загружены',
      'en': 'Phrases not loaded',
    },
    'game.phrasebook.loadFailed': {
      'ru': 'Не удалось загрузить фразы',
      'en': 'Failed to load phrases',
    },
    'game.phrasebook.search': {'ru': 'Поиск', 'en': 'Search'},
    'game.phrasebook.all': {'ru': 'Все', 'en': 'All'},
    'game.phrasebook.nothingFound': {
      'ru': 'Ничего не найдено',
      'en': 'Nothing found',
    },
    // Reading.
    'game.reading.notLoaded': {
      'ru': 'Рассказы не загружены',
      'en': 'Stories not loaded',
    },
    'game.reading.loadFailed': {
      'ru': 'Не удалось загрузить рассказы',
      'en': 'Failed to load stories',
    },
    'game.reading.showTranslation': {
      'ru': 'Показать перевод',
      'en': 'Show translation',
    },
    'game.reading.hideTranslation': {
      'ru': 'Скрыть перевод',
      'en': 'Hide translation',
    },
    'game.reading.unknownWords': {
      'ru': 'Незнакомые слова',
      'en': 'Unknown words',
    },
    'game.reading.addFailed': {
      'ru': 'Не удалось добавить слова',
      'en': 'Failed to add the words',
    },
    'game.reading.parseFailed': {
      'ru': 'Не удалось разобрать текст',
      'en': 'Failed to parse the text',
    },
    'game.reading.allInDictionary': {
      'ru': 'Все слова в тексте уже в словаре.',
      'en': 'All words in the text are already in the dictionary.',
    },
    'game.reading.addedWords': {
      'ru': 'Добавлено {n} {unit}',
      'en': 'Added {n} {unit}',
    },
    'game.reading.addWords': {
      'ru': 'Добавить {n} {unit}',
      'en': 'Add {n} {unit}',
    },
    // Achievements.
    'achievements.title': {'ru': 'Достижения', 'en': 'Achievements'},
    'achievements.filterAll': {'ru': 'Все', 'en': 'All'},
    'achievements.filterUnlocked': {'ru': 'Разблокированные', 'en': 'Unlocked'},
    'achievements.filterLocked': {'ru': 'Заблокированные', 'en': 'Locked'},
    'achievements.loadFailed': {
      'ru': 'Не удалось загрузить достижения',
      'en': 'Failed to load achievements',
    },
    'achievements.unlocked': {
      'ru': 'Разблокировано ({n})',
      'en': 'Unlocked ({n})',
    },
    'achievements.inProgress': {
      'ru': 'В процессе ({n})',
      'en': 'In progress ({n})',
    },
    'achievements.emptyUnlocked': {
      'ru': 'Пока пусто — начни с серии дней.',
      'en': 'Nothing yet — start with a day streak.',
    },
    'achievements.allUnlocked': {
      'ru': 'Все достижения открыты!',
      'en': 'All achievements unlocked!',
    },
    // Chat.
    'chat.historyLoadFailed': {
      'ru': 'Не удалось загрузить историю',
      'en': 'Failed to load history',
    },
    'chat.replyFailed': {
      'ru': 'Не удалось получить ответ, проверьте интернет',
      'en': 'Failed to get a reply, check your internet',
    },
    'chat.clearTitle': {'ru': 'Очистить историю?', 'en': 'Clear history?'},
    'chat.clearBody': {
      'ru': 'Все сообщения чата будут удалены.',
      'en': 'All chat messages will be deleted.',
    },
    'chat.clear': {'ru': 'Очистить', 'en': 'Clear'},
    'chat.clearHistory': {'ru': 'Очистить историю', 'en': 'Clear history'},
    'chat.hint': {
      'ru': 'Спроси про английский...',
      'en': 'Ask about English...',
    },
    'stt.micTooltip': {
      'ru': 'Надиктовать сообщение',
      'en': 'Dictate a message',
    },
    'stt.stopTooltip': {'ru': 'Остановить запись', 'en': 'Stop listening'},
    'stt.permission': {
      'ru': 'Разрешите доступ к микрофону в настройках',
      'en': 'Allow microphone access in settings',
    },
    'stt.unavailable': {
      'ru': 'Распознавание речи недоступно на этом устройстве',
      'en': 'Speech recognition is not available on this device',
    },
    'stt.failed': {
      'ru': 'Ошибка распознавания: {message}',
      'en': 'Recognition error: {message}',
    },
    'chat.attachTooltip': {
      'ru': 'Прикрепить изображение',
      'en': 'Attach an image',
    },
    'chat.attachSheetTitle': {
      'ru': 'Источник изображения',
      'en': 'Image source',
    },
    'chat.attachCamera': {'ru': 'Камера', 'en': 'Camera'},
    'chat.attachGallery': {'ru': 'Галерея', 'en': 'Gallery'},
    'chat.imageDefaultCaption': {
      'ru': 'Опиши изображение и помоги с английским',
      'en': 'Describe the image and help me with English',
    },
    'chat.imagePickFailed': {
      'ru': 'Не удалось выбрать изображение',
      'en': 'Failed to pick the image',
    },
    'chat.imageTooLarge': {
      'ru': 'Фото слишком большое, выберите меньше',
      'en': 'Photo is too large, pick a smaller one',
    },
    'chat.imageEncodeFailed': {
      'ru': 'Не удалось обработать изображение, попробуйте другое',
      'en': 'Failed to process the image, try another one',
    },
    'chat.imageRemoveTooltip': {
      'ru': 'Убрать изображение',
      'en': 'Remove image',
    },
    'chat.ttsListenTooltip': {
      'ru': 'Прослушать ответ',
      'en': 'Listen to reply',
    },
    'chat.ttsStopTooltip': {'ru': 'Остановить озвучку', 'en': 'Stop playback'},
    'chat.voiceModeOnTooltip': {
      'ru': 'Включить голосовой режим',
      'en': 'Enable voice mode',
    },
    'chat.voiceModeOffTooltip': {
      'ru': 'Выключить голосовой режим',
      'en': 'Disable voice mode',
    },
    'chat.statusYourTurn': {'ru': 'Ваш ход', 'en': 'Your turn'},
    'chat.statusListening': {'ru': 'Слушаю…', 'en': 'Listening…'},
    'chat.statusThinking': {'ru': 'Думаю…', 'en': 'Thinking…'},
    'chat.statusSpeaking': {'ru': 'Отвечаю…', 'en': 'Speaking…'},
    'chat.voiceHoldHint': {
      'ru': 'Зажми, чтобы говорить',
      'en': 'Hold to speak',
    },
    'chat.voiceStop': {'ru': 'Стоп', 'en': 'Stop'},
    'chat.voiceReleaseHint': {
      'ru': 'Отпустите — отправить, свайпните — отменить',
      'en': 'Release to send, swipe to cancel',
    },
    'chat.voiceCancelArmed': {
      'ru': 'Отпустите для отмены',
      'en': 'Release to cancel',
    },
    'chat.voiceEmpty': {
      'ru': 'Речь не распознана',
      'en': 'No speech recognized',
    },
    'chat.voiceSttUnavailable': {
      'ru': 'Проверьте доступ к микрофону и распознавание речи',
      'en': 'Check microphone access and speech recognition',
    },
    'chat.greeting': {
      'ru':
          'Привет! Я Маффин 🧁. Твой личный помощник в английском. '
          'Задай любой вопрос или попроси объяснить слово!',
      'en':
          "Hi! I'm Muffin 🧁. Your personal English assistant. "
          'Ask me anything or ask to explain a word!',
    },
    'chat.newChat': {'ru': 'Новый чат', 'en': 'New chat'},
    'chat.historyTitle': {'ru': 'История чатов', 'en': 'Chat history'},
    'chat.select': {'ru': 'Выбрать чаты', 'en': 'Select chats'},
    'chat.group.pinned': {'ru': 'Закрепленные', 'en': 'Pinned'},
    'chat.group.today': {'ru': 'Сегодня', 'en': 'Today'},
    'chat.group.yesterday': {'ru': 'Вчера', 'en': 'Yesterday'},
    'chat.group.lastSevenDays': {
      'ru': 'Последние 7 дней',
      'en': 'Previous 7 days',
    },
    'chat.group.older': {'ru': 'Старые', 'en': 'Older'},
    'chat.rename': {'ru': 'Переименовать', 'en': 'Rename'},
    'chat.renameTitle': {'ru': 'Переименовать чат', 'en': 'Rename chat'},
    'chat.renameHint': {'ru': 'Название чата', 'en': 'Chat name'},
    'chat.pin': {'ru': 'Закрепить', 'en': 'Pin'},
    'chat.unpin': {'ru': 'Открепить', 'en': 'Unpin'},
    'chat.delete': {'ru': 'Удалить', 'en': 'Delete'},
    'chat.deleteTitle': {'ru': 'Удалить чат?', 'en': 'Delete chat?'},
    'chat.deleteBody': {
      'ru': 'Все сообщения этого чата будут удалены.',
      'en': 'All messages in this chat will be deleted.',
    },
    'chat.historyEmpty': {
      'ru': 'Пока нет чатов. Начни новый!',
      'en': 'No chats yet. Start a new one!',
    },
    'chat.selectedCount': {'ru': 'Выбрано: {n}', 'en': 'Selected: {n}'},
    'chat.deleteBulkTitle': {
      'ru': 'Удалить {n} {form}?',
      'en': 'Delete {n} {form}?',
    },
    'chat.deleteBulkBody': {
      'ru': 'Все сообщения выбранных чатов будут удалены.',
      'en': 'All messages in the selected chats will be deleted.',
    },
    'chat.one': {'ru': 'чат', 'en': 'chat'},
    'chat.few': {'ru': 'чата', 'en': 'chats'},
    'chat.many': {'ru': 'чатов', 'en': 'chats'},
    // Onboarding.
    'onboarding.slide1Title': {
      'ru': 'Учи слова легко',
      'en': 'Learn words easily',
    },
    'onboarding.slide1Body': {
      'ru':
          'Свайп вправо — «знаю», влево — «не знаю». '
          'Приложение само решает, когда показать слово снова.',
      'en':
          'Swipe right for "know", left for "don\'t know". '
          'The app decides when to show the word again.',
    },
    'onboarding.slide2Title': {'ru': 'AI-подсказки', 'en': 'AI hints'},
    'onboarding.slide2Body': {
      'ru':
          'Не запоминается слово? Нажмите «Подсказка» — ассоциацию '
          'придумает AI. Запрос уходит только по вашему нажатию.',
      'en':
          'Can\'t remember a word? Tap "Hint" and AI will come up '
          'with an association. The request is sent only on your tap.',
    },
    'onboarding.slide3Title': {
      'ru': 'Играй и запоминай',
      'en': 'Play and remember',
    },
    'onboarding.slide3Body': {
      'ru':
          '«Охота на ошибки»: найдите ошибку в предложении и выберите '
          'правильный вариант. Пять минут между делами.',
      'en':
          '"Error Hunter": find the error in a sentence and pick the '
          'correct option. Five minutes between tasks.',
    },
    'onboarding.howItWorks': {'ru': 'Как это работает', 'en': 'How it works'},
    'onboarding.skip': {'ru': 'Пропустить', 'en': 'Skip'},
    'onboarding.start': {'ru': 'Начать', 'en': 'Start'},
    'onboarding.levelTitle': {
      'ru': 'Какой у тебя уровень?',
      'en': 'What is your level?',
    },
    'onboarding.levelBody': {
      'ru':
          'Новые слова подбираются не выше выбранного уровня. '
          'Слова, которые вы уже учите, не фильтруются.',
      'en':
          'New words are picked no higher than the selected level. '
          'Words you are already learning are not filtered.',
    },
  };
}
