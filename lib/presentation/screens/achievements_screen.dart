import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/domain/value_objects/achievement.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Фильтр списка достижений (Phase 57d).
enum _AchievementFilter { all, unlocked, locked }

/// Экран достижений: фильтр, статусы, описания и награды (ADR-035, ADR-053).
///
/// Разблокированные — цветные с датой открытия; заблокированные — серые.
/// У каждой карточки видна награда монетами.
class AchievementsScreen extends ConsumerStatefulWidget {
  /// Создаёт экран.
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  _AchievementFilter _filter = _AchievementFilter.all;

  List<Achievement> _filtered(List<Achievement> items) => switch (_filter) {
    _AchievementFilter.all => items,
    _AchievementFilter.unlocked => [
      for (final item in items)
        if (item.isUnlocked) item,
    ],
    _AchievementFilter.locked => [
      for (final item in items)
        if (!item.isUnlocked) item,
    ],
  };

  @override
  Widget build(BuildContext context) {
    final stored = ref.watch(achievementsProvider);
    final lang = ref.watch(languageProvider).value ?? AppLanguage.ru;
    return Scaffold(
      appBar: AppBar(title: Text(S.achievementsTitle(lang))),
      body: stored.when(
        data: (items) => _buildBody(items, lang),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) =>
            Center(child: Text(S.achievementsLoadFailed(lang))),
      ),
    );
  }

  Widget _buildBody(List<Achievement> items, AppLanguage lang) {
    final visible = _filtered(items);
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              for (final filter in _AchievementFilter.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    key: Key('achievements-filter-${filter.name}'),
                    label: Text(_filterLabel(filter, lang)),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            key: const Key('achievements-list'),
            padding: const EdgeInsets.all(16),
            itemCount: visible.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) =>
                _AchievementCard(item: visible[index], lang: lang),
          ),
        ),
      ],
    );
  }

  String _filterLabel(_AchievementFilter filter, AppLanguage lang) =>
      switch (filter) {
        _AchievementFilter.all => S.achievementsFilterAll(lang),
        _AchievementFilter.unlocked => S.achievementsFilterUnlocked(lang),
        _AchievementFilter.locked => S.achievementsFilterLocked(lang),
      };
}

/// Карточка: иконка, название, описание, статус с датой и награда.
class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.item, required this.lang});

  final Achievement item;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final unlocked = item.isUnlocked;
    final unlockedAt = item.unlockedAt;
    final textColor = unlocked
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    return Container(
      key: Key('achievement-${item.type.key}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: unlocked ? scheme.primaryContainer : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: unlocked ? 1 : 0.5,
            child: Text(item.type.icon, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  S.achievementTitle(item.type, lang),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  S.achievementDescription(item.type, lang),
                  style: theme.textTheme.bodySmall?.copyWith(color: textColor),
                ),
                const SizedBox(height: 4),
                Text(
                  unlocked && unlockedAt != null
                      ? '${_formatDate(unlockedAt.toLocal())} · '
                            '${item.progress}/${item.type.goal}'
                      : '${item.progress}/${item.type.goal}',
                  key: Key('achievement-status-${item.type.key}'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: unlocked ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Icon(
                unlocked ? Icons.check_circle : Icons.lock_outline,
                size: 18,
                color: unlocked ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 4),
              Text(
                S.achievementRewardLabel(item.type.rewardCoins, lang),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Дата открытия dd.MM.yyyy; локальное время — на границе отображения.
  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}
