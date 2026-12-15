import 'package:drift/drift.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/app_theme_mode.dart';
import 'package:english_edu/domain/value_objects/cefr_level.dart';

/// Domain `UserSettings` ↔ Drift `UserSettingsRow`.
///
/// `ttsSpeed` хранится как `real`: слайдер с шагом 0.05 даёт точные double.
/// Если появится drift equality на double — переход на permille в BL-30.
final class UserSettingsMapper {
  UserSettingsMapper._();

  /// Собирает настройки из строки БД.
  static UserSettings toDomain(UserSettingsRow row) => UserSettings(
    dailyNewLimit: row.dailyNewLimit,
    dailyReviewLimit: row.dailyReviewLimit,
    remindersEnabled: row.remindersEnabled,
    reminderHour: row.reminderHour,
    reminderMinute: row.reminderMinute,
    ttsVoice: row.ttsVoice,
    ttsSpeed: row.ttsSpeed,
    hasSeenOnboarding: row.hasSeenOnboarding,
    preferredLevel: CefrLevel.fromLabel(row.preferredLevel),
    language: AppLanguage.fromCode(row.language),
    appThemeMode: AppThemeMode.fromKey(row.themeMode),
    voiceMode: row.voiceMode,
    nickname: row.nickname,
    avatarPath: row.avatarPath,
  );

  /// Раскладывает настройки в companion.
  ///
  /// `id` всегда 1: синглтон обеспечен `CHECK (id = 1)` в схеме.
  /// [updatedAt] передаётся снаружи: маппер не читает системные часы, иначе
  /// тесты становились бы недетерминированными.
  static UserSettingsTableCompanion toCompanion(
    UserSettings settings, {
    required DateTime updatedAt,
  }) => UserSettingsTableCompanion(
    id: const Value(1),
    dailyNewLimit: Value(settings.dailyNewLimit),
    dailyReviewLimit: Value(settings.dailyReviewLimit),
    remindersEnabled: Value(settings.remindersEnabled),
    reminderHour: Value(settings.reminderHour),
    reminderMinute: Value(settings.reminderMinute),
    ttsVoice: Value(settings.ttsVoice),
    ttsSpeed: Value(settings.ttsSpeed),
    hasSeenOnboarding: Value(settings.hasSeenOnboarding),
    // Нижний регистр — как DDL-дефолт 'a1' (см. WordMapper).
    preferredLevel: Value(settings.preferredLevel.label.toLowerCase()),
    language: Value(settings.language.code),
    themeMode: Value(settings.appThemeMode.key),
    voiceMode: Value(settings.voiceMode),
    nickname: Value(settings.nickname),
    avatarPath: Value(settings.avatarPath),
    updatedAtUtc: Value(updatedAt.toUtc().millisecondsSinceEpoch),
  );
}
