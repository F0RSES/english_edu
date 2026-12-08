/// Режим темы приложения (Phase 57d, ADR-053).
///
/// Хранится в настройках строкой ([key]); system — тема следует за ОС.
enum AppThemeMode {
  /// Как в системе.
  system(key: 'system'),

  /// Всегда светлая.
  light(key: 'light'),

  /// Всегда тёмная.
  dark(key: 'dark');

  const AppThemeMode({required this.key});

  /// Ключ в БД.
  final String key;

  /// Восстанавливает режим по ключу; неизвестный ключ — system.
  static AppThemeMode fromKey(String key) {
    for (final mode in AppThemeMode.values) {
      if (mode.key == key) {
        return mode;
      }
    }
    return AppThemeMode.system;
  }
}
