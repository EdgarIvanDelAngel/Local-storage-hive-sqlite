import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/storage_constants.dart';
import '../../models/attendance_summary.dart';
import '../../models/student.dart';
import '../../models/teacher_session.dart';
import '../../models/user_profile.dart';

/// Proveedor centralizado de almacenamiento ligero y caché mediante Hive.
///
/// Responsabilidades:
/// - Inicialización centralizada (`Hive.initFlutter` en app / `Hive.init` en tests).
/// - Persistencia de sesión activa, preferencias visuales/filtros y caché temporal.
/// - Invalidación selectiva de caché sin eliminar datos académicos de SQLite.
class HiveStorageProvider {
  bool _initialized = false;

  late Box<dynamic> _sessionBox;
  late Box<dynamic> _preferencesBox;
  late Box<dynamic> _cacheBox;
  Box<dynamic>? _webAcademicBox;

  bool get isInitialized => _initialized;

  Box<dynamic>? get webAcademicBox => _webAcademicBox;

  Future<void> initializeFlutter() async {
    if (_initialized) return;
    await Hive.initFlutter(StorageConstants.hiveSubDir);
    await _openBoxes(openWebBox: kIsWeb);
    _initialized = true;
  }

  Future<void> initializeAtPath(
    String directoryPath, {
    bool openWebBox = false,
  }) async {
    if (_initialized) return;
    Hive.init(directoryPath);
    await _openBoxes(openWebBox: openWebBox);
    _initialized = true;
  }

  Future<void> _openBoxes({required bool openWebBox}) async {
    _sessionBox = await Hive.openBox<dynamic>(StorageConstants.sessionBox);
    _preferencesBox =
        await Hive.openBox<dynamic>(StorageConstants.preferencesBox);
    _cacheBox = await Hive.openBox<dynamic>(StorageConstants.cacheBox);
    if (openWebBox) {
      _webAcademicBox =
          await Hive.openBox<dynamic>(StorageConstants.webAcademicBox);
    }
  }

  void _ensureReady() {
    if (!_initialized) {
      throw StateError('HiveStorageProvider no ha sido inicializado.');
    }
  }

  // =========================================================
  // 1. SESIÓN PERSISTENTE
  // =========================================================

  TeacherSession? readSession() {
    _ensureReady();
    final raw = _sessionBox.get(StorageConstants.activeSessionKey);
    if (raw is Map) {
      return TeacherSession.fromMap(raw);
    }
    return null;
  }

  Future<void> saveSession(TeacherSession session) async {
    _ensureReady();
    await _sessionBox.put(StorageConstants.activeSessionKey, session.toMap());
  }

  Future<void> clearSession() async {
    _ensureReady();
    await _sessionBox.delete(StorageConstants.activeSessionKey);
    await _cacheBox.delete(StorageConstants.cachedUserKey);
  }

  // =========================================================
  // 2. PREFERENCIAS DEL USUARIO (evitando escrituras innecesarias)
  // =========================================================

  bool readDarkMode() {
    _ensureReady();
    return _preferencesBox.get(StorageConstants.darkModeKey) as bool? ?? false;
  }

  Future<void> saveDarkMode(bool isDark) async {
    _ensureReady();
    if (readDarkMode() == isDark) return;
    await _preferencesBox.put(StorageConstants.darkModeKey, isDark);
  }

  int readCacheTtlMinutes() {
    _ensureReady();
    final value = _preferencesBox.get(StorageConstants.cacheTtlMinutesKey);
    return value is int && value > 0
        ? value
        : StorageConstants.defaultCacheTtlMinutes;
  }

  Future<void> saveCacheTtlMinutes(int minutes) async {
    _ensureReady();
    final safeMinutes = minutes < 1 ? 1 : minutes;
    if (readCacheTtlMinutes() == safeMinutes) return;
    await _preferencesBox.put(
      StorageConstants.cacheTtlMinutesKey,
      safeMinutes,
    );
  }

  AttendanceFilter readLastAttendanceFilter() {
    _ensureReady();
    final raw = _preferencesBox.get(StorageConstants.lastFilterKey)?.toString();
    return AttendanceFilter.fromKey(raw);
  }

  Future<void> saveLastAttendanceFilter(AttendanceFilter filter) async {
    _ensureReady();
    final key = filter.name;
    if (_preferencesBox.get(StorageConstants.lastFilterKey)?.toString() ==
        key) {
      return;
    }
    await _preferencesBox.put(StorageConstants.lastFilterKey, key);
  }

  // =========================================================
  // 3. CACHÉ (Estudiantes, Estadísticas, Usuario y Expiración)
  // =========================================================

  DateTime? readCacheUpdatedAt() {
    _ensureReady();
    final raw = _cacheBox.get(StorageConstants.cacheUpdatedAtKey)?.toString();
    return raw == null ? null : DateTime.tryParse(raw);
  }

  String readCacheSource() {
    _ensureReady();
    return _cacheBox.get(StorageConstants.cacheSourceKey)?.toString() ??
        'Sin caché';
  }

  bool isCacheValid({DateTime? now}) {
    _ensureReady();
    final updatedAt = readCacheUpdatedAt();
    if (updatedAt == null) return false;
    final hasStudents =
        _cacheBox.containsKey(StorageConstants.cachedStudentsKey);
    if (!hasStudents) return false;

    final current = now ?? DateTime.now();
    final ttl = Duration(minutes: readCacheTtlMinutes());
    return current.difference(updatedAt) <= ttl;
  }

  List<Student>? readCachedStudents({DateTime? now}) {
    if (!isCacheValid(now: now)) return null;
    final raw = _cacheBox.get(StorageConstants.cachedStudentsKey);
    if (raw is! List) return null;
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(Student.fromMap)
        .toList(growable: false);
  }

  AttendanceSummary? readCachedSummary({DateTime? now}) {
    if (!isCacheValid(now: now)) return null;
    final raw = _cacheBox.get(StorageConstants.cachedSummaryKey);
    if (raw is! Map) return null;
    return AttendanceSummary.fromMap(raw);
  }

  UserProfile? readCachedUser() {
    _ensureReady();
    final raw = _cacheBox.get(StorageConstants.cachedUserKey);
    if (raw is! Map) return null;
    return UserProfile.fromMap(raw);
  }

  Future<void> saveAcademicCache({
    required List<Student> students,
    required AttendanceSummary summary,
    required String source,
    DateTime? updatedAt,
  }) async {
    _ensureReady();
    final timestamp = updatedAt ?? DateTime.now();
    await _cacheBox.put(
      StorageConstants.cachedStudentsKey,
      students.map((s) => s.toMap()).toList(growable: false),
    );
    await _cacheBox.put(StorageConstants.cachedSummaryKey, summary.toMap());
    await _cacheBox.put(
      StorageConstants.cacheUpdatedAtKey,
      timestamp.toIso8601String(),
    );
    await _cacheBox.put(StorageConstants.cacheSourceKey, source);
  }

  Future<void> saveCachedUser(UserProfile profile) async {
    _ensureReady();
    await _cacheBox.put(
      StorageConstants.cachedUserKey,
      profile.toPublicCacheMap(),
    );
  }

  /// Limpia únicamente las entradas de caché sin afectar SQLite ni preferencias.
  Future<void> invalidateCache() async {
    _ensureReady();
    await _cacheBox.clear();
  }

  Future<void> close() async {
    if (!_initialized) return;
    await Hive.close();
    _initialized = false;
  }
}
