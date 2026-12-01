import '../../models/attendance_record.dart';
import '../../models/student.dart';
import '../../models/user_profile.dart';

/// Abstracción del motor relacional de datos académicos.
///
/// Permite usar SQLite (`sqflite` / `sqflite_common_ffi`) en Android y Windows/VM,
/// y una implementación compatible en IndexedDB (Hive) para Web/Chrome sin duplicar
/// reglas de negocio ni consultas en las vistas.
abstract class AcademicDatabaseProvider {
  String get engineName;
  bool get isInitialized;

  Future<void> initialize();
  Future<void> close();

  // --- Usuarios ---
  Future<UserProfile?> getUserByEmail(String email);
  Future<UserProfile?> getUserById(String id);
  Future<List<UserProfile>> getAllUsers();
  Future<void> updateUserName(String userId, String newName);
  Future<void> updateLastAccess(String userId, DateTime timestamp);

  // --- Estudiantes ---
  Future<List<Student>> getStudentsForDate(String date);
  Future<Student?> getStudentByIdForDate(String studentId, String date);
  Future<Student> createStudent(Student student, {required String date});
  Future<int> countStudents();

  // --- Asistencia y Auditoría (transaccional) ---
  Future<AttendanceRecord> upsertAttendanceWithAudit({
    required String studentId,
    required String date,
    required AttendanceStatus newStatus,
    DateTime? timestamp,
  });

  Future<List<AttendanceRecord>> upsertBulkAttendanceWithAudit({
    required String date,
    required AttendanceStatus newStatus,
    DateTime? timestamp,
  });

  Future<List<AttendanceRecord>> getAttendanceHistory({
    String? studentId,
    String? date,
  });

  Future<List<AttendanceAuditEntry>> getAuditHistory({
    String? studentId,
    int? attendanceId,
  });

  Future<List<String>> getAvailableAttendanceDates();
  Future<int> countAttendanceRecords();
}
