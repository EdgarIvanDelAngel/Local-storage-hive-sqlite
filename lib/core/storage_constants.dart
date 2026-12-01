/// Constantes de almacenamiento local (Hive y SQLite) y configuración de caché.
class StorageConstants {
  StorageConstants._();

  static const String appName = 'Control de Asistencia';
  static const String hiveSubDir = 'control_asistencia_hive';
  static const String sqliteDbName = 'control_asistencia.db';
  static const int sqliteDbVersion = 2;

  // Cajas Hive (sesión, preferencias, caché y respaldo web)
  static const String sessionBox = 'ca_session_box';
  static const String preferencesBox = 'ca_preferences_box';
  static const String cacheBox = 'ca_cache_box';
  static const String webAcademicBox = 'ca_web_academic_box';

  // Claves de sesión
  static const String activeSessionKey = 'active_session';

  // Claves de preferencias
  static const String darkModeKey = 'is_dark_mode';
  static const String cacheTtlMinutesKey = 'cache_ttl_minutes';
  static const String lastFilterKey = 'last_attendance_filter';

  // Claves de caché
  static const String cachedStudentsKey = 'cached_students';
  static const String cachedSummaryKey = 'cached_summary';
  static const String cachedUserKey = 'cached_user_profile';
  static const String cacheUpdatedAtKey = 'cache_updated_at';
  static const String cacheSourceKey = 'cache_source';

  static const int defaultCacheTtlMinutes = 5;
}
