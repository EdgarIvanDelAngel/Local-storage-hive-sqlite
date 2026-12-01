import 'package:hive_flutter/hive_flutter.dart';

import '../../core/date_utils_helper.dart';
import '../../core/password_hasher.dart';
import '../../models/attendance_record.dart';
import '../../models/student.dart';
import '../../models/user_profile.dart';
import 'academic_database_provider.dart';
import 'hive_storage_provider.dart';

/// Implementación compatible para Web (Chrome) del repositorio académico.
///
/// Respalda las mismas 4 tablas (`users`, `students`, `attendance`, `attendance_audit`)
/// sobre IndexedDB vía Hive, preservando unicidad `(student_id, fecha)` y auditoría.
class WebAcademicDatabaseProvider implements AcademicDatabaseProvider {
  final HiveStorageProvider _hiveProvider;
  bool _initialized = false;

  WebAcademicDatabaseProvider(this._hiveProvider);

  @override
  String get engineName => 'IndexedDB vía Hive (Compatible Web/Chrome)';

  @override
  bool get isInitialized => _initialized;

  Box<dynamic> get _box {
    final box = _hiveProvider.webAcademicBox;
    if (box == null) {
      throw StateError('La caja académica web de Hive no está inicializada.');
    }
    return box;
  }

  List<Map<String, dynamic>> _readTable(String key) {
    final raw = _box.get(key);
    if (raw is! List) return <Map<String, dynamic>>[];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  Future<void> _writeTable(String key, List<Map<String, dynamic>> rows) async {
    await _box.put(key, rows);
  }

  int _nextId(String counterKey) {
    final current = (_box.get(counterKey) as int?) ?? 0;
    final next = current + 1;
    _box.put(counterKey, next);
    return next;
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    if (!_hiveProvider.isInitialized) {
      await _hiveProvider.initializeFlutter();
    }

    final users = _readTable('users');
    if (users.isEmpty) {
      final nowIso = DateTime.now().toIso8601String();
      await _writeTable('users', <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'usr_docente_01',
          'nombre': 'Prof. Titular Académico',
          'correo': 'profesor@colegio.com',
          'rol': 'Docente',
          'contrasena_hash': PasswordHasher.hashPassword('123456'),
          'fecha_creacion': nowIso,
          'ultimo_acceso': null,
        },
        <String, dynamic>{
          'id': 'usr_coord_02',
          'nombre': 'Dra. Laura Méndez',
          'correo': 'coordinador@colegio.com',
          'rol': 'Coordinador Académico',
          'contrasena_hash': PasswordHasher.hashPassword('admin123'),
          'fecha_creacion': nowIso,
          'ultimo_acceso': null,
        },
      ]);
    }

    final students = _readTable('students');
    if (students.isEmpty) {
      final today = DateUtilsHelper.todayKey();
      final nowIso = DateTime.now().toIso8601String();
      final seed = <Student>[
        Student(
          id: '1',
          name: 'Ana García',
          enrollmentCode: 'MAT-001',
          group: '3A',
          isPresent: true,
        ),
        Student(
          id: '2',
          name: 'Carlos López',
          enrollmentCode: 'MAT-002',
          group: '3A',
          isPresent: false,
        ),
        Student(
          id: '3',
          name: 'María Rodríguez',
          enrollmentCode: 'MAT-003',
          group: '3A',
          isPresent: true,
        ),
        Student(
          id: '4',
          name: 'Juan Martínez',
          enrollmentCode: 'MAT-004',
          group: '3B',
          isPresent: false,
        ),
        Student(
          id: '5',
          name: 'Sofía Hernández',
          enrollmentCode: 'MAT-005',
          group: '3B',
          isPresent: true,
        ),
      ];

      final studentRows = <Map<String, dynamic>>[];
      final attendanceRows = <Map<String, dynamic>>[];
      for (final s in seed) {
        studentRows.add(<String, dynamic>{
          'id': s.id,
          'nombre': s.name,
          'matricula': s.enrollmentCode,
          'grupo': s.group,
          'estado': 1,
        });
        attendanceRows.add(<String, dynamic>{
          'id': _nextId('attendance_seq'),
          'student_id': s.id,
          'fecha': today,
          'estado': s.status.dbValue,
          'updated_at': nowIso,
        });
      }
      await _writeTable('students', studentRows);
      await _writeTable('attendance', attendanceRows);
    }

    _initialized = true;
  }

  @override
  Future<UserProfile?> getUserByEmail(String email) async {
    final normalized = email.trim().toLowerCase();
    for (final row in _readTable('users')) {
      if (row['correo'].toString().toLowerCase() == normalized) {
        return UserProfile.fromMap(row);
      }
    }
    return null;
  }

  @override
  Future<UserProfile?> getUserById(String id) async {
    for (final row in _readTable('users')) {
      if (row['id'].toString() == id.trim()) {
        return UserProfile.fromMap(row);
      }
    }
    return null;
  }

  @override
  Future<List<UserProfile>> getAllUsers() async {
    return _readTable('users').map(UserProfile.fromMap).toList(growable: false);
  }

  @override
  Future<void> updateUserName(String userId, String newName) async {
    final rows = _readTable('users');
    for (final row in rows) {
      if (row['id'].toString() == userId.trim()) {
        row['nombre'] = newName.trim();
      }
    }
    await _writeTable('users', rows);
  }

  @override
  Future<void> updateLastAccess(String userId, DateTime timestamp) async {
    final rows = _readTable('users');
    for (final row in rows) {
      if (row['id'].toString() == userId.trim()) {
        row['ultimo_acceso'] = timestamp.toIso8601String();
      }
    }
    await _writeTable('users', rows);
  }

  @override
  Future<List<Student>> getStudentsForDate(String date) async {
    final attendance =
        _readTable('attendance').where((a) => a['fecha'].toString() == date);
    final statusByStudent = <String, bool>{
      for (final a in attendance)
        a['student_id'].toString():
            AttendanceStatus.fromDbValue(a['estado'].toString()).isPresent,
    };

    return _readTable('students')
        .where((s) => (s['estado'] as num? ?? 1) != 0)
        .map(
          (row) => Student.fromMap(
            row,
            isPresent: statusByStudent[row['id'].toString()] ?? false,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Student?> getStudentByIdForDate(String studentId, String date) async {
    final all = await getStudentsForDate(date);
    for (final s in all) {
      if (s.hasId(studentId)) return s;
    }
    return null;
  }

  @override
  Future<Student> createStudent(Student student, {required String date}) async {
    final students = _readTable('students');
    students.add(<String, dynamic>{
      'id': student.id,
      'nombre': student.name,
      'matricula': student.enrollmentCode,
      'grupo': student.group,
      'estado': student.isActive ? 1 : 0,
    });
    await _writeTable('students', students);

    final attendance = _readTable('attendance');
    attendance.add(<String, dynamic>{
      'id': _nextId('attendance_seq'),
      'student_id': student.id,
      'fecha': date,
      'estado': student.status.dbValue,
      'updated_at': DateTime.now().toIso8601String(),
    });
    await _writeTable('attendance', attendance);
    return student;
  }

  @override
  Future<int> countStudents() async {
    return _readTable('students')
        .where((s) => (s['estado'] as num? ?? 1) != 0)
        .length;
  }

  @override
  Future<AttendanceRecord> upsertAttendanceWithAudit({
    required String studentId,
    required String date,
    required AttendanceStatus newStatus,
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now();
    final nowIso = now.toIso8601String();
    final students = _readTable('students');
    final studentRow = students.firstWhere(
      (s) => s['id'].toString() == studentId.trim(),
      orElse: () => throw ArgumentError('No existe estudiante "$studentId".'),
    );

    final attendance = _readTable('attendance');
    final audit = _readTable('attendance_audit');

    final existingIdx = attendance.indexWhere(
      (a) =>
          a['student_id'].toString() == studentId.trim() &&
          a['fecha'].toString() == date,
    );

    int attendanceId;
    String previousStatus;

    if (existingIdx == -1) {
      attendanceId = _nextId('attendance_seq');
      previousStatus = 'sin_registro';
      attendance.add(<String, dynamic>{
        'id': attendanceId,
        'student_id': studentId.trim(),
        'fecha': date,
        'estado': newStatus.dbValue,
        'updated_at': nowIso,
      });
    } else {
      attendanceId = (attendance[existingIdx]['id'] as num).toInt();
      previousStatus = attendance[existingIdx]['estado'].toString();
      attendance[existingIdx]['estado'] = newStatus.dbValue;
      attendance[existingIdx]['updated_at'] = nowIso;
    }

    if (previousStatus != newStatus.dbValue) {
      audit.add(<String, dynamic>{
        'id': _nextId('audit_seq'),
        'attendance_id': attendanceId,
        'estado_anterior': previousStatus,
        'estado_nuevo': newStatus.dbValue,
        'fecha_modificacion': nowIso,
      });
    }

    await _writeTable('attendance', attendance);
    await _writeTable('attendance_audit', audit);

    return AttendanceRecord(
      id: attendanceId,
      studentId: studentId.trim(),
      studentName: studentRow['nombre'].toString(),
      enrollmentCode: studentRow['matricula'].toString(),
      date: date,
      status: newStatus,
      updatedAt: now,
    );
  }

  @override
  Future<List<AttendanceRecord>> upsertBulkAttendanceWithAudit({
    required String date,
    required AttendanceStatus newStatus,
    DateTime? timestamp,
  }) async {
    final students = _readTable('students')
        .where((s) => (s['estado'] as num? ?? 1) != 0)
        .toList();
    final results = <AttendanceRecord>[];
    for (final s in students) {
      final rec = await upsertAttendanceWithAudit(
        studentId: s['id'].toString(),
        date: date,
        newStatus: newStatus,
        timestamp: timestamp,
      );
      results.add(rec);
    }
    return results;
  }

  @override
  Future<List<AttendanceRecord>> getAttendanceHistory({
    String? studentId,
    String? date,
  }) async {
    final studentsById = <String, Map<String, dynamic>>{
      for (final s in _readTable('students')) s['id'].toString(): s,
    };

    final records = _readTable('attendance').where((a) {
      if (studentId != null &&
          studentId.trim().isNotEmpty &&
          a['student_id'].toString() != studentId.trim()) {
        return false;
      }
      if (date != null &&
          date.trim().isNotEmpty &&
          a['fecha'].toString() != date.trim()) {
        return false;
      }
      return true;
    }).map((a) {
      final s = studentsById[a['student_id'].toString()];
      return AttendanceRecord.fromMap(<String, dynamic>{
        ...a,
        'student_name': s?['nombre'] ?? '',
        'enrollment_code': s?['matricula'] ?? '',
      });
    }).toList();

    records.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.updatedAt.compareTo(a.updatedAt);
    });
    return List<AttendanceRecord>.unmodifiable(records);
  }

  @override
  Future<List<AttendanceAuditEntry>> getAuditHistory({
    String? studentId,
    int? attendanceId,
  }) async {
    final studentsById = <String, Map<String, dynamic>>{
      for (final s in _readTable('students')) s['id'].toString(): s,
    };
    final attendanceById = <int, Map<String, dynamic>>{
      for (final a in _readTable('attendance')) (a['id'] as num).toInt(): a,
    };

    final entries = <AttendanceAuditEntry>[];
    for (final au in _readTable('attendance_audit')) {
      final attId = (au['attendance_id'] as num).toInt();
      if (attendanceId != null && attId != attendanceId) continue;
      final att = attendanceById[attId];
      if (att == null) continue;
      final sid = att['student_id'].toString();
      if (studentId != null &&
          studentId.trim().isNotEmpty &&
          sid != studentId.trim()) {
        continue;
      }
      final s = studentsById[sid];
      entries.add(
        AttendanceAuditEntry.fromMap(<String, dynamic>{
          ...au,
          'student_id': sid,
          'fecha': att['fecha'],
          'student_name': s?['nombre'] ?? '',
        }),
      );
    }

    entries.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return List<AttendanceAuditEntry>.unmodifiable(entries);
  }

  @override
  Future<List<String>> getAvailableAttendanceDates() async {
    final dates = _readTable('attendance')
        .map((a) => a['fecha'].toString())
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return List<String>.unmodifiable(dates);
  }

  @override
  Future<int> countAttendanceRecords() async => _readTable('attendance').length;

  @override
  Future<void> close() async {
    _initialized = false;
  }
}
