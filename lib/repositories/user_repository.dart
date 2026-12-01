import '../core/password_hasher.dart';
import '../data/providers/academic_database_provider.dart';
import '../data/providers/hive_storage_provider.dart';
import '../models/student.dart';
import '../models/teacher_session.dart';
import '../models/user_profile.dart';

/// Repositorio de usuarios, sesión persistente y preferencias (SQLite + Hive).
class UserRepository {
  final AcademicDatabaseProvider _db;
  final HiveStorageProvider _hive;

  UserRepository({
    required AcademicDatabaseProvider databaseProvider,
    required HiveStorageProvider hiveProvider,
  })  : _db = databaseProvider,
        _hive = hiveProvider;

  Future<UserProfile?> authenticate({
    required String email,
    required String password,
  }) async {
    final user = await _db.getUserByEmail(email);
    if (user == null) return null;
    if (!PasswordHasher.verifyPassword(password, user.passwordHash)) {
      return null;
    }

    final now = DateTime.now();
    await _db.updateLastAccess(user.id, now);
    final updated = user.copyWith(lastAccessAt: now);
    await _hive.saveCachedUser(updated);
    return updated;
  }

  Future<List<UserProfile>> getDemoUsers() => _db.getAllUsers();

  Future<UserProfile?> getUserById(String id) async {
    final dbUser = await _db.getUserById(id);
    if (dbUser != null) {
      await _hive.saveCachedUser(dbUser);
      return dbUser;
    }
    return _hive.readCachedUser();
  }

  Future<UserProfile> updateDisplayName(String userId, String newName) async {
    await _db.updateUserName(userId, newName);
    final updated = await _db.getUserById(userId);
    if (updated == null) {
      throw StateError('No se encontró el usuario para actualizar su perfil.');
    }
    await _hive.saveCachedUser(updated);

    final activeSession = _hive.readSession();
    if (activeSession != null && activeSession.userId == userId) {
      await _hive.saveSession(
        activeSession.copyWith(teacherName: updated.name),
      );
    }
    return updated;
  }

  // --- Sesión persistente en Hive ---

  TeacherSession? readPersistedSession() => _hive.readSession();

  Future<void> saveSession(TeacherSession session) =>
      _hive.saveSession(session);

  /// Cierra la sesión limpiando únicamente sesión y datos sensibles temporales.
  /// Conserva estudiantes, historial de asistencia y preferencias generales.
  Future<void> clearSession() => _hive.clearSession();

  // --- Preferencias persistentes en Hive ---

  bool isDarkMode() => _hive.readDarkMode();
  Future<void> setDarkMode(bool value) => _hive.saveDarkMode(value);

  int getCacheTtlMinutes() => _hive.readCacheTtlMinutes();
  Future<void> setCacheTtlMinutes(int minutes) =>
      _hive.saveCacheTtlMinutes(minutes);

  AttendanceFilter getLastAttendanceFilter() =>
      _hive.readLastAttendanceFilter();
  Future<void> setLastAttendanceFilter(AttendanceFilter filter) =>
      _hive.saveLastAttendanceFilter(filter);
}
