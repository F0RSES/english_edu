/// Достижение: долгосрочная цель, которую видит пользователь (ADR-035).
///
/// Ключ ([key]) — то, что лежит в БД. Он не выводится из имени значения: enum
/// можно переименовать, а данные в базе останутся прежними.
///
/// [rewardCoins] — награда монетами при открытии (Phase 57d, ADR-053);
/// выдаётся один раз, по факту перехода locked → unlocked.
enum AchievementType {
  /// Семь дней подряд.
  streak7(
    key: 'streak_7',
    title: '7 дней подряд',
    description: 'Заходил 7 дней подряд',
    icon: '🔥',
    goal: 7,
    rewardCoins: 10,
  ),

  /// Тридцать дней подряд.
  streak30(
    key: 'streak_30',
    title: '30 дней подряд',
    description: 'Месяц без пропусков',
    icon: '🌟',
    goal: 30,
    rewardCoins: 30,
  ),

  /// Сто дней подряд.
  streak100(
    key: 'streak_100',
    title: '100 дней!',
    description: 'Легенда',
    icon: '👑',
    goal: 100,
    rewardCoins: 100,
  ),

  /// Сто выученных слов.
  words100(
    key: 'words_100',
    title: '100 слов',
    description: 'Изучил 100 слов',
    icon: '📚',
    goal: 100,
    rewardCoins: 20,
  ),

  /// Пятьсот выученных слов.
  words500(
    key: 'words_500',
    title: '500 слов',
    description: 'Половина пути до 1000',
    icon: '📖',
    goal: 500,
    rewardCoins: 50,
  ),

  /// Тысяча выученных слов.
  words1000(
    key: 'words_1000',
    title: '1000 слов!',
    description: 'Мастер словаря',
    icon: '🎓',
    goal: 1000,
    rewardCoins: 100,
  ),

  /// Десять верных ответов подряд.
  perfect10(
    key: 'perfect_10',
    title: '10 верных подряд',
    description: 'Без ошибок',
    icon: '🎯',
    goal: 10,
    rewardCoins: 10,
  ),

  /// Пятьдесят верных ответов подряд.
  perfect50(
    key: 'perfect_50',
    title: '50 верных подряд',
    description: 'Идеальная серия',
    icon: '💎',
    goal: 50,
    rewardCoins: 30,
  ),

  /// Семь выполненных заданий дня подряд.
  daily7(
    key: 'daily_7',
    title: '7 челленджей',
    description: 'Неделя челленджей',
    icon: '🏅',
    goal: 7,
    rewardCoins: 15,
  ),

  /// Первый урок завершён.
  firstLesson(
    key: 'first_lesson',
    title: 'Первый урок',
    description: 'Начало пути',
    icon: '🌱',
    goal: 1,
    rewardCoins: 5,
  ),

  /// Сто ответов всего.
  answers100(
    key: 'answers_100',
    title: '100 ответов',
    description: 'Сотня позади',
    icon: '💬',
    goal: 100,
    rewardCoins: 10,
  ),

  /// Пятьсот ответов всего.
  answers500(
    key: 'answers_500',
    title: '500 ответов',
    description: 'Полтысячи!',
    icon: '🗣️',
    goal: 500,
    rewardCoins: 25,
  ),

  /// Тысяча ответов всего.
  answers1000(
    key: 'answers_1000',
    title: '1000 ответов',
    description: 'Тысяча слов сказано',
    icon: '🏆',
    goal: 1000,
    rewardCoins: 50,
  ),

  /// Пять тысяч ответов всего.
  answers5000(
    key: 'answers_5000',
    title: '5000 ответов',
    description: 'Неудержимый',
    icon: '⚡',
    goal: 5000,
    rewardCoins: 100,
  ),

  /// Сто верных ответов всего.
  correct100(
    key: 'correct_100',
    title: '100 верных',
    description: 'Сотня правильных',
    icon: '✅',
    goal: 100,
    rewardCoins: 10,
  ),

  /// Пятьсот верных ответов всего.
  correct500(
    key: 'correct_500',
    title: '500 верных',
    description: 'Меткий стрелок',
    icon: '🎯',
    goal: 500,
    rewardCoins: 30,
  ),

  /// Четырнадцать дней подряд.
  streak14(
    key: 'streak_14',
    title: '14 дней подряд',
    description: 'Две недели без пропусков',
    icon: '🔥',
    goal: 14,
    rewardCoins: 15,
  ),

  /// Шестьдесят дней подряд.
  streak60(
    key: 'streak_60',
    title: '60 дней подряд',
    description: 'Два месяца!',
    icon: '💪',
    goal: 60,
    rewardCoins: 50,
  ),

  /// Год подряд.
  streak365(
    key: 'streak_365',
    title: '365 дней!',
    description: 'Целый год',
    icon: '🏅',
    goal: 365,
    rewardCoins: 200,
  ),

  /// Две тысячи выученных слов.
  words2000(
    key: 'words_2000',
    title: '2000 слов',
    description: 'Две тысячи!',
    icon: '📚',
    goal: 2000,
    rewardCoins: 150,
  ),

  /// Пять тысяч выученных слов.
  words5000(
    key: 'words_5000',
    title: '5000 слов!',
    description: 'Полиглот',
    icon: '🌍',
    goal: 5000,
    rewardCoins: 300,
  ),

  /// Сто верных ответов подряд.
  perfect100(
    key: 'perfect_100',
    title: '100 верных подряд',
    description: 'Безупречно',
    icon: '💎',
    goal: 100,
    rewardCoins: 50,
  ),

  /// Тридцать челленджей (лучшая серия).
  daily30(
    key: 'daily_30',
    title: '30 челленджей',
    description: 'Месяц заданий',
    icon: '🏅',
    goal: 30,
    rewardCoins: 50,
  ),

  /// Тысяча XP заработано.
  xp1000(
    key: 'xp_1000',
    title: '1000 XP',
    description: 'Первая тысяча опыта',
    icon: '⭐',
    goal: 1000,
    rewardCoins: 15,
  ),

  /// Пять тысяч XP заработано.
  xp5000(
    key: 'xp_5000',
    title: '5000 XP',
    description: 'Опытный боец',
    icon: '🌟',
    goal: 5000,
    rewardCoins: 40,
  ),

  /// Десять тысяч XP заработано.
  xp10000(
    key: 'xp_10000',
    title: '10000 XP!',
    description: 'Легенда опыта',
    icon: '👑',
    goal: 10000,
    rewardCoins: 80,
  ),

  /// Десять сообщений в чате.
  chat10(
    key: 'chat_10',
    title: '10 сообщений',
    description: 'Первый диалог',
    icon: '💬',
    goal: 10,
    rewardCoins: 5,
  ),

  /// Пятьдесят сообщений в чате.
  chat50(
    key: 'chat_50',
    title: '50 сообщений',
    description: 'Общительный',
    icon: '🗨️',
    goal: 50,
    rewardCoins: 15,
  ),

  /// Сто сообщений в чате.
  chat100(
    key: 'chat_100',
    title: '100 сообщений',
    description: 'Душа компании',
    icon: '🎙️',
    goal: 100,
    rewardCoins: 30,
  ),

  /// Десять заездов Typing Speed.
  typing10(
    key: 'typing_10',
    title: '10 заездов',
    description: 'Быстрые пальцы',
    icon: '⌨️',
    goal: 10,
    rewardCoins: 15,
  ),

  /// Первая заработанная монета (Phase 57d).
  firstCoin(
    key: 'first_coin',
    title: 'Первая монета',
    description: 'Заработал первую монету',
    icon: '🪙',
    goal: 1,
    rewardCoins: 10,
  ),

  /// Пять покупок в магазине (Phase 57d).
  shopaholic(
    key: 'shopaholic',
    title: 'Шопоголик',
    description: 'Купил 5 предметов в магазине',
    icon: '🛍️',
    goal: 5,
    rewardCoins: 25,
  ),

  /// Экипированная рамка аватара (Phase 57d).
  stylish(
    key: 'stylish',
    title: 'Стильный',
    description: 'Экипировал рамку аватара',
    icon: '🖼️',
    goal: 1,
    rewardCoins: 15,
  ),

  /// Явный переход на тёмную тему (Phase 57d).
  darkSide(
    key: 'dark_side',
    title: 'Тёмная сторона',
    description: 'Переключился на тёмную тему',
    icon: '🌙',
    goal: 1,
    rewardCoins: 10,
  ),

  /// Сессия SRS на уровне B1 (Phase 57d).
  polyglotB1(
    key: 'polyglot_b1',
    title: 'Полиглот',
    description: 'Прошёл сессию SRS на уровне B1',
    icon: '🎓',
    goal: 1,
    rewardCoins: 30,
  ),

  /// Typing Speed со 100% точностью (Phase 57d).
  speedster(
    key: 'speedster',
    title: 'Скоростной',
    description: 'Typing Speed без ошибок',
    icon: '⚡',
    goal: 1,
    rewardCoins: 25,
  ),

  /// Пятьдесят сообщений Маффину (Phase 57d).
  muffinFan(
    key: 'muffin_fan',
    title: 'Маффин-фанат',
    description: 'Отправил 50 сообщений в чат',
    icon: '🧁',
    goal: 50,
    rewardCoins: 20,
  ),

  /// Накоплено 500 монет (Phase 57d).
  collector(
    key: 'collector',
    title: 'Коллекционер',
    description: 'Накопил 500 монет',
    icon: '💰',
    goal: 500,
    rewardCoins: 50,
  ),

  /// Cloze Test без ошибок (Phase 57d).
  perfectionist(
    key: 'perfectionist',
    title: 'Перфекционист',
    description: 'Cloze Test без ошибок',
    icon: '🎯',
    goal: 1,
    rewardCoins: 25,
  ),

  /// Все 12 игр пройдены хотя бы раз (Phase 57d).
  champion(
    key: 'champion',
    title: 'Чемпион',
    description: 'Прошёл все 12 игр',
    icon: '🏆',
    goal: 12,
    rewardCoins: 100,
  ),

  /// 3 дня подряд.
  streak3(
    key: 'streak_3',
    title: '3 дня подряд',
    description: 'Заходил 3 дня подряд',
    icon: '🔥',
    goal: 3,
    rewardCoins: 10,
  ),

  /// 21 день подряд.
  streak21(
    key: 'streak_21',
    title: '21 день подряд',
    description: 'Три недели без пропусков',
    icon: '🔥',
    goal: 21,
    rewardCoins: 25,
  ),

  /// 90 дней подряд.
  streak90(
    key: 'streak_90',
    title: '90 дней подряд',
    description: 'Три месяца подряд',
    icon: '💪',
    goal: 90,
    rewardCoins: 80,
  ),

  /// 180 дней подряд.
  streak180(
    key: 'streak_180',
    title: '180 дней подряд',
    description: 'Полгода без пропусков',
    icon: '👑',
    goal: 180,
    rewardCoins: 150,
  ),

  /// 10 повторений.
  reviews10(
    key: 'reviews_10',
    title: '10 повторений',
    description: 'Сделал 10 повторений',
    icon: '🔁',
    goal: 10,
    rewardCoins: 10,
  ),

  /// 50 повторений.
  reviews50(
    key: 'reviews_50',
    title: '50 повторений',
    description: 'Сделал 50 повторений',
    icon: '🔁',
    goal: 50,
    rewardCoins: 15,
  ),

  /// 250 повторений.
  reviews250(
    key: 'reviews_250',
    title: '250 повторений',
    description: 'Сделал 250 повторений',
    icon: '🔁',
    goal: 250,
    rewardCoins: 30,
  ),

  /// 2000 повторений.
  reviews2000(
    key: 'reviews_2000',
    title: '2000 повторений',
    description: 'Сделал 2000 повторений',
    icon: '⚡',
    goal: 2000,
    rewardCoins: 80,
  ),

  /// 10000 повторений.
  reviews10000(
    key: 'reviews_10000',
    title: '10000 повторений',
    description: 'Сделал 10000 повторений',
    icon: '🌟',
    goal: 10000,
    rewardCoins: 200,
  ),

  /// 1000 верных.
  correct1000(
    key: 'correct_1000',
    title: '1000 верных',
    description: '1000 верных ответов всего',
    icon: '✅',
    goal: 1000,
    rewardCoins: 60,
  ),

  /// 5000 верных.
  correct5000(
    key: 'correct_5000',
    title: '5000 верных',
    description: '5000 верных ответов всего',
    icon: '🎯',
    goal: 5000,
    rewardCoins: 150,
  ),

  /// 25 верных подряд.
  perfect25(
    key: 'perfect_25',
    title: '25 верных подряд',
    description: '25 верных ответов подряд',
    icon: '💎',
    goal: 25,
    rewardCoins: 20,
  ),

  /// 200 верных подряд.
  perfect200(
    key: 'perfect_200',
    title: '200 верных подряд',
    description: '200 верных ответов подряд',
    icon: '💎',
    goal: 200,
    rewardCoins: 100,
  ),

  /// 10 уроков.
  lessons10(
    key: 'lessons_10',
    title: '10 уроков',
    description: 'Завершил 10 уроков',
    icon: '📗',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 уроков.
  lessons50(
    key: 'lessons_50',
    title: '50 уроков',
    description: 'Завершил 50 уроков',
    icon: '📘',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 100 уроков.
  lessons100(
    key: 'lessons_100',
    title: '100 уроков',
    description: 'Завершил 100 уроков',
    icon: '📙',
    goal: 100,
    rewardCoins: 120,
  ),

  /// 5 идеальных уроков.
  perfectLessons5(
    key: 'perfect_lessons_5',
    title: '5 идеальных уроков',
    description: '5 уроков без ошибок',
    icon: '🌟',
    goal: 5,
    rewardCoins: 40,
  ),

  /// 20 идеальных уроков.
  perfectLessons20(
    key: 'perfect_lessons_20',
    title: '20 идеальных уроков',
    description: '20 уроков без ошибок',
    icon: '🌟',
    goal: 20,
    rewardCoins: 100,
  ),

  /// Гурман.
  foodWords20(
    key: 'food_words_20',
    title: 'Гурман',
    description: 'Выучил 20 слов категории «Еда»',
    icon: '🍎',
    goal: 20,
    rewardCoins: 30,
  ),

  /// Зоолог.
  animalWords20(
    key: 'animal_words_20',
    title: 'Зоолог',
    description: 'Выучил 20 слов категории «Животные»',
    icon: '🐾',
    goal: 20,
    rewardCoins: 30,
  ),

  /// 10 Cloze.
  cloze10(
    key: 'cloze_10',
    title: '10 Cloze',
    description: 'Прошёл 10 заданий Cloze',
    icon: '✏️',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 Cloze.
  cloze50(
    key: 'cloze_50',
    title: '50 Cloze',
    description: 'Прошёл 50 заданий Cloze',
    icon: '✏️',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 10 идеальных Cloze.
  clozePerfect10(
    key: 'cloze_perfect_10',
    title: '10 идеальных Cloze',
    description: '10 заданий Cloze без ошибок',
    icon: '🎯',
    goal: 10,
    rewardCoins: 50,
  ),

  /// 10 сборов.
  scramble10(
    key: 'scramble_10',
    title: '10 сборов',
    description: 'Собрал 10 слов в Scramble',
    icon: '🔤',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 сборов.
  scramble50(
    key: 'scramble_50',
    title: '50 сборов',
    description: 'Собрал 50 слов в Scramble',
    icon: '🔤',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 25 заездов.
  typing25(
    key: 'typing_25',
    title: '25 заездов',
    description: 'Завершил 25 заездов Typing Speed',
    icon: '⌨️',
    goal: 25,
    rewardCoins: 30,
  ),

  /// 100 заездов.
  typing100(
    key: 'typing_100',
    title: '100 заездов',
    description: 'Завершил 100 заездов Typing Speed',
    icon: '⌨️',
    goal: 100,
    rewardCoins: 100,
  ),

  /// Спринтер.
  typingFast(
    key: 'typing_fast',
    title: 'Спринтер',
    description: 'Заезд Typing Speed быстрее 30 секунд',
    icon: '⚡',
    goal: 1,
    rewardCoins: 40,
  ),

  /// 5 идеальных заездов.
  typingPerfect5(
    key: 'typing_perfect_5',
    title: '5 идеальных заездов',
    description: '5 заездов Typing Speed со 100%',
    icon: '🎯',
    goal: 5,
    rewardCoins: 50,
  ),

  /// 10 игр памяти.
  memory10(
    key: 'memory_10',
    title: '10 игр памяти',
    description: 'Сыграл 10 игр на память',
    icon: '🧠',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 игр памяти.
  memory50(
    key: 'memory_50',
    title: '50 игр памяти',
    description: 'Сыграл 50 игр на память',
    icon: '🧠',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 10 диктантов.
  dictation10(
    key: 'dictation_10',
    title: '10 диктантов',
    description: 'Прошёл 10 диктантов',
    icon: '🎧',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 диктантов.
  dictation50(
    key: 'dictation_50',
    title: '50 диктантов',
    description: 'Прошёл 50 диктантов',
    icon: '🎧',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 10 аудирований.
  listening10(
    key: 'listening_10',
    title: '10 аудирований',
    description: 'Прошёл 10 заданий Listening',
    icon: '👂',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 10 охот.
  errorHunter10(
    key: 'error_hunter_10',
    title: '10 охот',
    description: 'Прошёл 10 заданий Error Hunter',
    icon: '🐛',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 охот.
  errorHunter50(
    key: 'error_hunter_50',
    title: '50 охот',
    description: 'Прошёл 50 заданий Error Hunter',
    icon: '🐛',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 10 сборок.
  sentenceBuilder10(
    key: 'sentence_builder_10',
    title: '10 сборок',
    description: 'Собрал 10 предложений в Sentence Builder',
    icon: '🧩',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 сборок.
  sentenceBuilder50(
    key: 'sentence_builder_50',
    title: '50 сборок',
    description: 'Собрал 50 предложений в Sentence Builder',
    icon: '🧩',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 25 идеальных игр.
  gamesPerfect25(
    key: 'games_perfect_25',
    title: '25 идеальных игр',
    description: '25 игр без ошибок',
    icon: '🏅',
    goal: 25,
    rewardCoins: 60,
  ),

  /// 100 игр.
  gamesSessions100(
    key: 'games_sessions_100',
    title: '100 игр',
    description: 'Завершил 100 игровых сессий',
    icon: '🎮',
    goal: 100,
    rewardCoins: 80,
  ),

  /// 50 слов.
  words50(
    key: 'words_50',
    title: '50 слов',
    description: 'Выучил 50 слов',
    icon: '📕',
    goal: 50,
    rewardCoins: 15,
  ),

  /// 250 слов.
  words250(
    key: 'words_250',
    title: '250 слов',
    description: 'Выучил 250 слов',
    icon: '📗',
    goal: 250,
    rewardCoins: 35,
  ),

  /// 750 слов.
  words750(
    key: 'words_750',
    title: '750 слов',
    description: 'Выучил 750 слов',
    icon: '📘',
    goal: 750,
    rewardCoins: 70,
  ),

  /// 1500 слов.
  words1500(
    key: 'words_1500',
    title: '1500 слов',
    description: 'Выучил 1500 слов',
    icon: '📙',
    goal: 1500,
    rewardCoins: 120,
  ),

  /// 3000 слов.
  words3000(
    key: 'words_3000',
    title: '3000 слов',
    description: 'Выучил 3000 слов',
    icon: '📚',
    goal: 3000,
    rewardCoins: 180,
  ),

  /// 100 в процессе.
  learning100(
    key: 'learning_100',
    title: '100 в процессе',
    description: '100 слов в процессе изучения',
    icon: '🌱',
    goal: 100,
    rewardCoins: 25,
  ),

  /// 10 своих слов.
  custom10(
    key: 'custom_10',
    title: '10 своих слов',
    description: 'Добавил 10 своих слов',
    icon: '✍️',
    goal: 10,
    rewardCoins: 20,
  ),

  /// 50 своих слов.
  custom50(
    key: 'custom_50',
    title: '50 своих слов',
    description: 'Добавил 50 своих слов',
    icon: '✍️',
    goal: 50,
    rewardCoins: 60,
  ),

  /// 100 своих слов.
  custom100(
    key: 'custom_100',
    title: '100 своих слов',
    description: 'Добавил 100 своих слов',
    icon: '✍️',
    goal: 100,
    rewardCoins: 120,
  ),

  /// 5 рассказов.
  stories5(
    key: 'stories_5',
    title: '5 рассказов',
    description: 'Прочитал 5 рассказов',
    icon: '📖',
    goal: 5,
    rewardCoins: 20,
  ),

  /// 15 рассказов.
  stories15(
    key: 'stories_15',
    title: '15 рассказов',
    description: 'Прочитал 15 рассказов',
    icon: '📖',
    goal: 15,
    rewardCoins: 40,
  ),

  /// Все рассказы.
  storiesAll(
    key: 'stories_all',
    title: 'Все рассказы',
    description: 'Прочитал все 34 рассказа',
    icon: '📚',
    goal: 34,
    rewardCoins: 80,
  ),

  /// 10 разговорников.
  phrasebook10(
    key: 'phrasebook_10',
    title: '10 разговорников',
    description: '10 сессий разговорника',
    icon: '💬',
    goal: 10,
    rewardCoins: 15,
  ),

  /// 3 категории.
  categories3(
    key: 'categories_3',
    title: '3 категории',
    description: 'Выучил слова из 3 категорий',
    icon: '🗂️',
    goal: 3,
    rewardCoins: 30,
  ),

  /// 6 категорий.
  categories6(
    key: 'categories_6',
    title: '6 категорий',
    description: 'Выучил слова из 6 категорий',
    icon: '🗂️',
    goal: 6,
    rewardCoins: 60,
  ),

  /// 1000 монет.
  coins1000(
    key: 'coins_1000',
    title: '1000 монет',
    description: 'Накопил 1000 монет',
    icon: '💰',
    goal: 1000,
    rewardCoins: 100,
  ),

  /// 2500 монет.
  coins2500(
    key: 'coins_2500',
    title: '2500 монет',
    description: 'Накопил 2500 монет',
    icon: '💰',
    goal: 2500,
    rewardCoins: 150,
  ),

  /// 500 заработано.
  earned500(
    key: 'earned_500',
    title: '500 заработано',
    description: 'Заработал 500 монет всего',
    icon: '🪙',
    goal: 500,
    rewardCoins: 40,
  ),

  /// 2000 заработано.
  earned2000(
    key: 'earned_2000',
    title: '2000 заработано',
    description: 'Заработал 2000 монет всего',
    icon: '🪙',
    goal: 2000,
    rewardCoins: 100,
  ),

  /// 5000 заработано.
  earned5000(
    key: 'earned_5000',
    title: '5000 заработано',
    description: 'Заработал 5000 монет всего',
    icon: '🪙',
    goal: 5000,
    rewardCoins: 200,
  ),

  /// 10 покупок.
  purchases10(
    key: 'purchases_10',
    title: '10 покупок',
    description: 'Купил 10 предметов',
    icon: '🛒',
    goal: 10,
    rewardCoins: 50,
  ),

  /// Все темы.
  allThemes(
    key: 'all_themes',
    title: 'Все темы',
    description: 'Купил все темы оформления',
    icon: '🎨',
    goal: 1,
    rewardCoins: 80,
  ),

  /// Все рамки.
  allFrames(
    key: 'all_frames',
    title: 'Все рамки',
    description: 'Купил все рамки аватара',
    icon: '🖼️',
    goal: 1,
    rewardCoins: 60,
  ),

  /// Полный сет.
  fullSet(
    key: 'full_set',
    title: 'Полный сет',
    description: 'Экипировал рамку, тему, шрифт и цвет',
    icon: '👗',
    goal: 1,
    rewardCoins: 100,
  ),

  /// Весь магазин.
  purchasesAll(
    key: 'purchases_all',
    title: 'Весь магазин',
    description: 'Купил все товары каталога',
    icon: '🛍️',
    goal: 1,
    rewardCoins: 200,
  ),

  /// 25 сообщений.
  chat25(
    key: 'chat_25',
    title: '25 сообщений',
    description: 'Отправил 25 сообщений Маффину',
    icon: '💬',
    goal: 25,
    rewardCoins: 10,
  ),

  /// 200 сообщений.
  chat200(
    key: 'chat_200',
    title: '200 сообщений',
    description: 'Отправил 200 сообщений Маффину',
    icon: '💬',
    goal: 200,
    rewardCoins: 40,
  ),

  /// 500 сообщений.
  chat500(
    key: 'chat_500',
    title: '500 сообщений',
    description: 'Отправил 500 сообщений Маффину',
    icon: '🗨️',
    goal: 500,
    rewardCoins: 100,
  ),

  /// 1000 сообщений.
  chat1000(
    key: 'chat_1000',
    title: '1000 сообщений',
    description: 'Отправил 1000 сообщений Маффину',
    icon: '🎙️',
    goal: 1000,
    rewardCoins: 200,
  ),

  /// 10 разборов.
  wordParse10(
    key: 'word_parse_10',
    title: '10 разборов',
    description: 'Разобрал 10 слов с Маффином',
    icon: '🔍',
    goal: 10,
    rewardCoins: 15,
  ),

  /// 50 разборов.
  wordParse50(
    key: 'word_parse_50',
    title: '50 разборов',
    description: 'Разобрал 50 слов с Маффином',
    icon: '🔍',
    goal: 50,
    rewardCoins: 50,
  ),

  /// 100 разборов.
  wordParse100(
    key: 'word_parse_100',
    title: '100 разборов',
    description: 'Разобрал 100 слов с Маффином',
    icon: '🔎',
    goal: 100,
    rewardCoins: 100,
  ),

  /// 5 разборов предложений.
  sentenceAnalysis5(
    key: 'sentence_analysis_5',
    title: '5 разборов предложений',
    description: 'Разобрал 5 предложений',
    icon: '📝',
    goal: 5,
    rewardCoins: 20,
  ),

  /// 20 разборов предложений.
  sentenceAnalysis20(
    key: 'sentence_analysis_20',
    title: '20 разборов предложений',
    description: 'Разобрал 20 предложений',
    icon: '📝',
    goal: 20,
    rewardCoins: 60,
  ),

  /// 50 разборов предложений.
  sentenceAnalysis50(
    key: 'sentence_analysis_50',
    title: '50 разборов предложений',
    description: 'Разобрал 50 предложений',
    icon: '📝',
    goal: 50,
    rewardCoins: 120,
  ),

  /// С аватаром.
  avatarSet(
    key: 'avatar_set',
    title: 'С аватаром',
    description: 'Установил аватар',
    icon: '🖼️',
    goal: 1,
    rewardCoins: 10,
  ),

  /// С никнеймом.
  nicknameSet(
    key: 'nickname_set',
    title: 'С никнеймом',
    description: 'Заполнил никнейм',
    icon: '🏷️',
    goal: 1,
    rewardCoins: 10,
  ),

  /// 10 достижений.
  achievements10(
    key: 'achievements_10',
    title: '10 достижений',
    description: 'Открыл 10 достижений',
    icon: '🏅',
    goal: 10,
    rewardCoins: 30,
  ),

  /// 50 достижений.
  achievements50(
    key: 'achievements_50',
    title: '50 достижений',
    description: 'Открыл 50 достижений',
    icon: '🏆',
    goal: 50,
    rewardCoins: 100,
  ),

  /// 10 за день.
  achievementsDay10(
    key: 'achievements_day_10',
    title: '10 за день',
    description: 'Открыл 10 достижений за один день',
    icon: '🌟',
    goal: 10,
    rewardCoins: 80,
  );

  const AchievementType({
    required this.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.goal,
    required this.rewardCoins,
  });

  /// Ключ в БД.
  final String key;

  /// Заголовок для карточки и тоста.
  final String title;

  /// Пояснение, за что достижение.
  final String description;

  /// Эмодзи-иконка.
  final String icon;

  /// Порог метрики, при котором достижение открывается.
  final int goal;

  /// Награда монетами при открытии; выдаётся один раз (ADR-053).
  final int rewardCoins;

  /// Восстанавливает тип по ключу из БД; null — ключ неизвестен.
  ///
  /// Неизвестный ключ — не ошибка: приложение могло обновиться и убрать
  /// достижение, а строка в базе осталась.
  static AchievementType? fromKey(String key) {
    for (final type in AchievementType.values) {
      if (type.key == key) {
        return type;
      }
    }
    return null;
  }
}
