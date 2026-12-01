import '../core/date_utils_helper.dart';
import '../models/attendance_record.dart';
import '../models/attendance_summary.dart';
import '../models/student.dart';
import '../models/teacher_session.dart';
import '../models/user_profile.dart';
import '../repositories/student_repository.dart';
import '../repositories/user_repository.dart';
import 'attendance_event_bus.dart';

/// Excepción centralizada para errores de operaciones de la capa de servicios.
class AttendanceServiceException implements Exception {
  final String title;
  final String message;

  const AttendanceServiceException({
    required this.title,
    required this.message,
  });

  @override
  String toString() => message;
}

/// Capa de servicio principal: coordina SQLite, Hive (sesión/caché/preferencias),
/// autenticación local PBKDF2 y emisión de eventos por Streams.
class AttendanceService {
  final StudentRepository _studentRepository;
  final UserRepository _userRepository;
  final AttendanceEventBus _eventBus;
  final Duration loginDelay;

  TeacherSession? _currentSession;

  AttendanceService({
    required StudentRepository repository,
    required UserRepository userRepository,
    required AttendanceEventBus eventBus,
    this.loginDelay = const Duration(milliseconds: 350),
  })  : _studentRepository = repository,
        _userRepository = userRepository,
        _eventBus = eventBus {
    _currentSession = _userRepository.readPersistedSession();
  }

  AttendanceEventBus get eventBus => _eventBus;
  TeacherSession? get currentSession => _currentSession;
  bool get isAuthenticated =>
      _currentSession != null && _currentSession!.isAuthenticated;

  /// Recupera la sesión persistida en Hive al iniciar la aplicación.
  TeacherSession? restoreSession() {
    _currentSession = _userRepository.readPersistedSession();
    return _currentSession;
  }

  Future<List<UserProfile>> getDemoUsers() => _userRepository.getDemoUsers();

  /// Valida credenciales contra el hash PBKDF2 en SQLite y persiste la sesión en Hive.
  Future<TeacherSession> signIn({
    required String email,
    required String password,
  }) async {
    try {
      // Valida formato básico mediante el modelo de dominio
      TeacherSession.authenticate(email: email, password: password);

      if (loginDelay > Duration.zero) {
        await Future<void>.delayed(loginDelay);
      }

      final user = await _userRepository.authenticate(
        email: email,
        password: password,
      );
      if (user == null) {
        throw const AttendanceServiceException(
          title: 'Credenciales incorrectas',
          message:
              'El correo o la contraseña no coinciden con los usuarios registrados.',
        );
      }

      final session = TeacherSession.fromUserProfile(user);
      await _userRepository.saveSession(session);
      _currentSession = session;
      return session;
    } on AttendanceServiceException {
      rethrow;
    } on FormatException catch (error) {
      throw AttendanceServiceException(
        title: 'Datos de acceso inválidos',
        message: error.message,
      );
    } catch (_) {
      throw const AttendanceServiceException(
        title: 'Error de autenticación',
        message: 'No fue posible iniciar sesión en este momento.',
      );
    }
  }

  /// Cierra la sesión activa conservando estudiantes, historial y preferencias generales.
  Future<void> signOut() async {
    await _userRepository.clearSession();
    _currentSession = null;
  }

  /// Obtiene el perfil completo del usuario actual desde SQLite/caché.
  Future<UserProfile?> getCurrentUserProfile() async {
    final session = _currentSession;
    if (session == null) return null;
    return _userRepository.getUserById(session.userId);
  }

  /// Actualiza el nombre editable del perfil y lo persiste en SQLite + Hive.
  Future<UserProfile> updateProfileName(String newName) async {
    final session = _currentSession;
    if (session == null) {
      throw const AttendanceServiceException(
        title: 'Sesión requerida',
        message: 'Inicia sesión para actualizar tu perfil.',
      );
    }
    final trimmed = newName.trim();
    if (trimmed.length < 3) {
      throw const AttendanceServiceException(
        title: 'Nombre inválido',
        message: 'El nombre debe tener al menos 3 caracteres.',
      );
    }

    final updated = await _userRepository.updateDisplayName(
      session.userId,
      trimmed,
    );
    _currentSession = _userRepository.readPersistedSession() ??
        session.copyWith(teacherName: updated.name);
    return updated;
  }

  // --- Operaciones de Estudiantes y Asistencia ---

  Future<List<Student>> fetchStudents({
    bool forceRefresh = false,
    bool forceError = false,
    String? date,
  }) async {
    try {
      final students = await _studentRepository.getStudents(
        forceRefresh: forceRefresh,
        forceError: forceError,
        date: date,
      );
      _eventBus.emitStudentsUpdate(students);
      return students;
    } on StateError catch (error) {
      throw AttendanceServiceException(
        title: 'Ocurrió un error al cargar la lista',
        message: error.message,
      );
    } catch (_) {
      throw const AttendanceServiceException(
        title: 'Ocurrió un error al cargar la lista',
        message: 'No se pudo consultar el almacenamiento académico.',
      );
    }
  }

  Future<Student> createStudent({
    required String name,
    required String enrollmentCode,
    required String group,
    bool isPresent = false,
  }) async {
    try {
      final existing = await _studentRepository.getStudents(forceRefresh: true);
      final nextId = '${existing.length + 1}';
      final student = Student(
        id: nextId,
        name: name,
        enrollmentCode: enrollmentCode,
        group: group,
        isPresent: isPresent,
      );
      final created = await _studentRepository.createStudent(student);
      final refreshed =
          await _studentRepository.getStudents(forceRefresh: false);
      _eventBus.emitStudentsUpdate(refreshed);
      return created;
    } on ArgumentError catch (error) {
      throw AttendanceServiceException(
        title: 'Datos de estudiante inválidos',
        message: error.message?.toString() ?? 'Verifica los datos ingresados.',
      );
    } catch (error) {
      throw AttendanceServiceException(
        title: 'Error al registrar estudiante',
        message: 'No se pudo guardar el estudiante: $error',
      );
    }
  }

  Future<Student> getStudentDetail(String studentId, {String? date}) async {
    final student =
        await _studentRepository.getStudentById(studentId, date: date);
    if (student == null) {
      throw AttendanceServiceException(
        title: 'Estudiante no encontrado',
        message: 'No existe un estudiante registrado con el ID #$studentId.',
      );
    }
    return student;
  }

  Future<AttendanceRecord> registerAttendance({
    required String studentId,
    required bool isPresent,
    String? date,
  }) async {
    try {
      final targetDate = date ?? DateUtilsHelper.todayKey();
      final record = await _studentRepository.updateAttendance(
        studentId,
        isPresent,
        date: targetDate,
      );
      final refreshed = await _studentRepository.getStudents(
        forceRefresh: false,
        date: targetDate,
      );
      _eventBus.emitAttendanceChange(
        AttendanceChangeEvent(
          studentId: record.studentId,
          studentName: record.studentName,
          date: record.date,
          isPresent: record.isPresent,
          isBulk: false,
          timestamp: record.updatedAt,
        ),
      );
      _eventBus.emitStudentsUpdate(refreshed);
      return record;
    } on ArgumentError catch (error) {
      throw AttendanceServiceException(
        title: 'Error al registrar asistencia',
        message: error.message?.toString() ??
            'Identificador de estudiante inválido.',
      );
    } catch (_) {
      throw const AttendanceServiceException(
        title: 'Error al registrar asistencia',
        message: 'No se pudo guardar el cambio de asistencia en SQLite.',
      );
    }
  }

  Future<AttendanceRecord> toggleStudentAttendance(
    String studentId, {
    String? date,
  }) async {
    final student = await getStudentDetail(studentId, date: date);
    return registerAttendance(
      studentId: student.id,
      isPresent: !student.isPresent,
      date: date,
    );
  }

  Future<List<AttendanceRecord>> registerBulkAttendance({
    required bool isPresent,
    String? date,
  }) async {
    try {
      final targetDate = date ?? DateUtilsHelper.todayKey();
      final records = await _studentRepository.updateAllAttendance(
        isPresent,
        date: targetDate,
      );
      final refreshed = await _studentRepository.getStudents(
        forceRefresh: false,
        date: targetDate,
      );
      _eventBus.emitAttendanceChange(
        AttendanceChangeEvent(
          studentId: null,
          studentName: 'Grupo completo',
          date: targetDate,
          isPresent: isPresent,
          isBulk: true,
          timestamp: DateTime.now(),
        ),
      );
      _eventBus.emitStudentsUpdate(refreshed);
      return records;
    } catch (_) {
      throw const AttendanceServiceException(
        title: 'Error en registro grupal',
        message: 'No se pudo aplicar el cambio grupal de asistencia.',
      );
    }
  }

  List<Student> filterStudents(
    List<Student> source, {
    String query = '',
    AttendanceFilter filter = AttendanceFilter.all,
  }) {
    return source
        .where(
          (student) =>
              student.matchesFilter(filter) && student.matchesQuery(query),
        )
        .toList(growable: false);
  }

  AttendanceSummary calculateSummary(List<Student> students) {
    return AttendanceSummary.fromStudents(students);
  }

  // --- Historial, Auditoría y Caché ---

  Future<List<AttendanceRecord>> getAttendanceHistory({
    String? studentId,
    String? date,
  }) {
    return _studentRepository.getAttendanceHistory(
      studentId: studentId,
      date: date,
    );
  }

  Future<List<AttendanceAuditEntry>> getAuditHistory({
    String? studentId,
    int? attendanceId,
  }) {
    return _studentRepository.getAuditHistory(
      studentId: studentId,
      attendanceId: attendanceId,
    );
  }

  Future<List<String>> getAvailableDates() =>
      _studentRepository.getAvailableDates();

  Future<int> countStudents() => _studentRepository.countStudents();

  Future<int> countAttendanceRecords() =>
      _studentRepository.countAttendanceRecords();

  CacheStatusInfo getCacheStatus({DateTime? now}) =>
      _studentRepository.getCacheStatus(now: now);

  Future<void> clearCacheOnly() => _studentRepository.clearCacheOnly();

  // --- Preferencias persistentes ---

  int getCacheTtlMinutes() => _userRepository.getCacheTtlMinutes();
  Future<void> setCacheTtlMinutes(int minutes) =>
      _userRepository.setCacheTtlMinutes(minutes);

  AttendanceFilter getLastAttendanceFilter() =>
      _userRepository.getLastAttendanceFilter();
  Future<void> setLastAttendanceFilter(AttendanceFilter filter) =>
      _userRepository.setLastAttendanceFilter(filter);
}
