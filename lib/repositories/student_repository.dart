import '../core/date_utils_helper.dart';
import '../data/providers/academic_database_provider.dart';
import '../data/providers/hive_storage_provider.dart';
import '../models/attendance_record.dart';
import '../models/attendance_summary.dart';
import '../models/student.dart';

/// Metadatos del estado actual de la caché de Hive.
class CacheStatusInfo {
  final bool isValid;
  final DateTime? lastUpdatedAt;
  final int ttlMinutes;
  final String lastDataSource;
  final String databaseEngine;

  const CacheStatusInfo({
    required this.isValid,
    required this.lastUpdatedAt,
    required this.ttlMinutes,
    required this.lastDataSource,
    required this.databaseEngine,
  });
}

/// Contrato del repositorio académico (SQLite como fuente principal + Caché Hive).
abstract class StudentRepository {
  String get databaseEngineName;
  String get lastDataSource;

  Future<List<Student>> getStudents({
    bool forceRefresh = false,
    bool forceError = false,
    String? date,
  });

  Future<Student?> getStudentById(String id, {String? date});

  Future<Student> createStudent(Student student, {String? date});

  Future<AttendanceRecord> updateAttendance(
    String studentId,
    bool isPresent, {
    String? date,
  });

  Future<List<AttendanceRecord>> updateAllAttendance(
    bool isPresent, {
    String? date,
  });

  Future<List<AttendanceRecord>> getAttendanceHistory({
    String? studentId,
    String? date,
  });

  Future<List<AttendanceAuditEntry>> getAuditHistory({
    String? studentId,
    int? attendanceId,
  });

  Future<List<String>> getAvailableDates();
  Future<int> countStudents();
  Future<int> countAttendanceRecords();

  CacheStatusInfo getCacheStatus({DateTime? now});
  Future<void> clearCacheOnly();
}

/// Implementación persistente con estrategia Cache-Aside:
/// - **SQLite** (o IndexedDB en Web) es la fuente única de verdad académica.
/// - **Hive** almacena caché de estudiantes y estadísticas con TTL configurable.
/// - Toda operación de escritura invalida y refresca la caché inmediatamente.
class PersistentStudentRepository implements StudentRepository {
  final AcademicDatabaseProvider _db;
  final HiveStorageProvider _hive;
  final Duration simulatedErrorDelay;

  String _lastDataSource = 'SQLite (fuente principal)';

  PersistentStudentRepository({
    required AcademicDatabaseProvider databaseProvider,
    required HiveStorageProvider hiveProvider,
    this.simulatedErrorDelay = const Duration(milliseconds: 500),
  })  : _db = databaseProvider,
        _hive = hiveProvider;

  @override
  String get databaseEngineName => _db.engineName;

  @override
  String get lastDataSource => _lastDataSource;

  @override
  Future<List<Student>> getStudents({
    bool forceRefresh = false,
    bool forceError = false,
    String? date,
  }) async {
    if (forceError) {
      if (simulatedErrorDelay > Duration.zero) {
        await Future<void>.delayed(simulatedErrorDelay);
      }
      throw StateError('No se pudo conectar con el servidor escolar.');
    }

    final targetDate = date ?? DateUtilsHelper.todayKey();
    final isToday = targetDate == DateUtilsHelper.todayKey();

    if (!forceRefresh && isToday) {
      final cached = _hive.readCachedStudents();
      if (cached != null) {
        _lastDataSource = 'Caché Hive (válida)';
        return cached;
      }
    }

    final students = await _db.getStudentsForDate(targetDate);
    _lastDataSource = '${_db.engineName} (fuente principal)';

    if (isToday) {
      await _hive.saveAcademicCache(
        students: students,
        summary: AttendanceSummary.fromStudents(students),
        source: _lastDataSource,
      );
    }

    return students;
  }

  @override
  Future<Student?> getStudentById(String id, {String? date}) async {
    final targetDate = date ?? DateUtilsHelper.todayKey();
    return _db.getStudentByIdForDate(id, targetDate);
  }

  @override
  Future<Student> createStudent(Student student, {String? date}) async {
    final targetDate = date ?? DateUtilsHelper.todayKey();
    final created = await _db.createStudent(student, date: targetDate);
    await _hive.invalidateCache();
    await getStudents(forceRefresh: true, date: targetDate);
    return created;
  }

  @override
  Future<AttendanceRecord> updateAttendance(
    String studentId,
    bool isPresent, {
    String? date,
  }) async {
    final targetDate = date ?? DateUtilsHelper.todayKey();
    final record = await _db.upsertAttendanceWithAudit(
      studentId: studentId,
      date: targetDate,
      newStatus: AttendanceStatus.fromBool(isPresent),
    );
    await _hive.invalidateCache();
    if (targetDate == DateUtilsHelper.todayKey()) {
      await getStudents(forceRefresh: true, date: targetDate);
    }
    return record;
  }

  @override
  Future<List<AttendanceRecord>> updateAllAttendance(
    bool isPresent, {
    String? date,
  }) async {
    final targetDate = date ?? DateUtilsHelper.todayKey();
    final records = await _db.upsertBulkAttendanceWithAudit(
      date: targetDate,
      newStatus: AttendanceStatus.fromBool(isPresent),
    );
    await _hive.invalidateCache();
    if (targetDate == DateUtilsHelper.todayKey()) {
      await getStudents(forceRefresh: true, date: targetDate);
    }
    return records;
  }

  @override
  Future<List<AttendanceRecord>> getAttendanceHistory({
    String? studentId,
    String? date,
  }) {
    return _db.getAttendanceHistory(studentId: studentId, date: date);
  }

  @override
  Future<List<AttendanceAuditEntry>> getAuditHistory({
    String? studentId,
    int? attendanceId,
  }) {
    return _db.getAuditHistory(
      studentId: studentId,
      attendanceId: attendanceId,
    );
  }

  @override
  Future<List<String>> getAvailableDates() => _db.getAvailableAttendanceDates();

  @override
  Future<int> countStudents() => _db.countStudents();

  @override
  Future<int> countAttendanceRecords() => _db.countAttendanceRecords();

  @override
  CacheStatusInfo getCacheStatus({DateTime? now}) {
    return CacheStatusInfo(
      isValid: _hive.isCacheValid(now: now),
      lastUpdatedAt: _hive.readCacheUpdatedAt(),
      ttlMinutes: _hive.readCacheTtlMinutes(),
      lastDataSource: _lastDataSource,
      databaseEngine: _db.engineName,
    );
  }

  @override
  Future<void> clearCacheOnly() async {
    await _hive.invalidateCache();
    _lastDataSource = 'Caché limpiada (pendiente de carga desde SQLite)';
  }
}
