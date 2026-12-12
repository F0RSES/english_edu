import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/domain/entities/daily_stats.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/cefr_level.dart';
import 'package:english_edu/domain/value_objects/local_date.dart';
import 'package:english_edu/domain/value_objects/streak_info.dart';
import 'package:english_edu/presentation/widgets/daily_goal_card.dart';
import 'package:english_edu/presentation/widgets/streak_card.dart';
import 'package:flutter/material.dart';

/// Статическая серия дней в макете.
const _streakDays = 2;

/// Статический прогресс дня: сделано ответов.
const _goalDone = 40;

/// Статический план дня.
const _goalTarget = 60;

/// Статический счётчик сложных слов.
const _weakCount = 5;

/// Статический счётчик Smart-повторения.
const _smartCount = 3;

/// Статический размер очереди урока.
const _lessonWords = 12;

/// Фиксированная дата макета: системные часы не читаем.
final _mockupDate = LocalDate.fromDateTime(DateTime(2026));

/// Статический макет Главного экрана для превью темы (Phase 62b).
///
/// Повторяет верстку HomeScreen (бейдж уровня, карточки серии и цели,
/// hero-кнопка урока, режимы повторения, сетка обучения, нижняя навигация),
/// но без провайдеров и навигации — только статические данные и no-op
/// обработчики. Цвета берутся из окружающего Theme: диалог оборачивает
/// макет в тему предмета. Body — SingleChildScrollView: на маленьких
/// экранах контент не переполняется.
class HomeScreenMockup extends StatelessWidget {
  /// Создаёт макет Главного экрана на языке [lang].
  const HomeScreenMockup({required this.lang, super.key});

  /// Язык интерфейса.
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      key: const Key('home-mockup-scaffold'),
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              key: const Key('home-mockup-level'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    CefrLevel.a1.label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 18),
                ],
              ),
            ),
            const Spacer(),
            Text(S.flagFor(lang), style: const TextStyle(fontSize: 20)),
            IconButton(icon: const Icon(Icons.settings), onPressed: () {}),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StreakCard(
                      streak: const StreakInfo(count: _streakDays),
                      today: _mockupDate,
                      lang: lang,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DailyGoalCard(
                      stats: DailyStats(
                        date: _mockupDate,
                        newWordsStudied: _goalDone ~/ 2,
                        reviewsCompleted: _goalDone ~/ 2,
                        xpGained: _goalDone,
                        correctAnswers: _goalDone,
                      ),
                      totalTarget: _goalTarget,
                      lang: lang,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionHeader(
              icon: Icons.school_outlined,
              title: S.sectionStudy(lang),
            ),
            const SizedBox(height: 12),
            _HeroButton(lang: lang),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _PillButton(
                    icon: Icons.bolt,
                    label: S.weakWords(_weakCount, lang),
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PillButton(
                    icon: Icons.auto_awesome,
                    label: S.smartReview(_smartCount, lang),
                    color: Colors.purple,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // Плитки чуть выше оригинала (1.3): диалог уже экрана,
              // длинные подписи («Собери предложение») переносятся.
              childAspectRatio: 1.1,
              children: [
                _GameTile(
                  title: S.gameTitle('reading', lang),
                  icon: Icons.book,
                  color: Colors.deepPurple,
                ),
                _GameTile(
                  title: S.gameTitle('phrasebook', lang),
                  icon: Icons.forum,
                  color: Colors.teal,
                ),
                _GameTile(
                  title: S.gameSentenceBuilder(lang),
                  icon: Icons.text_fields,
                  color: Colors.pinkAccent,
                ),
                _GameTile(
                  title: S.gameListeningV2(lang),
                  icon: Icons.headphones,
                  color: Colors.blueGrey,
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        key: const Key('home-mockup-nav'),
        onDestinationSelected: (_) {},
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: S.home(lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: S.dictionary(lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: S.profile(lang),
          ),
        ],
      ),
    );
  }
}

/// Заголовок секции: иконка + текст 18 bold primary (как в HomeScreen).
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Icon(icon, size: 22, color: primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: primary,
          ),
        ),
      ],
    );
  }
}

/// Hero-кнопка урока: градиент primary → primaryContainer (как в HomeScreen).
class _HeroButton extends StatelessWidget {
  const _HeroButton({required this.lang});

  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(20);
    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: InkWell(
        onTap: () {},
        borderRadius: radius,
        child: Ink(
          key: const Key('home-mockup-hero'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [scheme.primary, scheme.primaryContainer],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: radius,
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Icon(Icons.play_arrow, size: 48, color: scheme.onPrimary),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.startLesson(lang),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        S.wordCount(_lessonWords, lang),
                        style: TextStyle(fontSize: 14, color: scheme.onPrimary),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward, color: scheme.onPrimary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Кнопка-«таблетка» режима повторения (как в HomeScreen).
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () {},
    icon: Icon(icon, color: color, size: 18),
    label: Text(
      label,
      style: TextStyle(color: color, fontWeight: FontWeight.w600),
    ),
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      side: BorderSide(color: color.withAlpha(128)),
    ),
  );
}

/// Плитка режима обучения: иконка в цветном круге + подпись (как в HomeScreen).
class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.title,
    required this.icon,
    required this.color,
  });

  final String title;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: InkWell(
        onTap: () {},
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withAlpha(38),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: color),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
