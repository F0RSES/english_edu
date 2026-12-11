import 'package:english_edu/domain/value_objects/achievement_type.dart';
import 'package:test/test.dart';

void main() {
  test('should_expose_120_achievements', () {
    expect(AchievementType.values, hasLength(120));
  });

  test('should_keep_unique_keys_and_positive_goals', () {
    final keys = {for (final type in AchievementType.values) type.key};

    expect(keys, hasLength(120));
    for (final type in AchievementType.values) {
      expect(type.goal, greaterThan(0));
      expect(type.title, isNotEmpty);
      expect(type.icon, isNotEmpty);
    }
  });

  test('should_new_achievements_rewards_within_10_to_200', () {
    // 80 новых достижений (Phase 59a) добавлены после исходных 40.
    for (final type in AchievementType.values.skip(40)) {
      expect(type.rewardCoins, greaterThanOrEqualTo(10), reason: type.key);
      expect(type.rewardCoins, lessThanOrEqualTo(200), reason: type.key);
    }
  });

  test('should_have_positive_reward_for_every_achievement', () {
    for (final type in AchievementType.values) {
      expect(type.rewardCoins, greaterThan(0), reason: type.key);
    }
  });

  test('should_contain_ten_economy_achievements', () {
    const newKeys = [
      'first_coin',
      'shopaholic',
      'stylish',
      'dark_side',
      'polyglot_b1',
      'speedster',
      'muffin_fan',
      'collector',
      'perfectionist',
      'champion',
    ];

    for (final key in newKeys) {
      final type = AchievementType.fromKey(key);
      expect(type, isNotNull, reason: key);
      expect(type!.rewardCoins, greaterThan(0), reason: key);
    }
  });

  test('should_match_task_rewards_for_first_coin_and_collector', () {
    expect(AchievementType.fromKey('first_coin')!.rewardCoins, 10);
    expect(AchievementType.fromKey('collector')!.rewardCoins, 50);
  });

  test('should_restore_type_from_key', () {
    for (final type in AchievementType.values) {
      expect(AchievementType.fromKey(type.key), type);
    }
  });

  test('should_return_null_for_unknown_key', () {
    expect(AchievementType.fromKey('no_such'), isNull);
  });
}
