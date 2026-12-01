import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../core/date_utils_helper.dart';
import '../../core/password_hasher.dart';
import '../../core/storage_constants.dart';
import '../../models/attendance_record.dart';
import '../../models/student.dart';
import '../../models/user_profile.dart';
import 'academic_database_provider.dart';

/// Implementación relacional principal en SQLite para Android y Windows/VM.
///
/// Incluye claves primarias, claves foráneas (`PRAGMA foreign_keys = ON`),
/// índices, restricciones `UNIQUE(student_id, fecha)`, migraciones versionadas
/// y transacciones atómicas para asistencia + auditoría.
class SqliteAcademicDatabaseProvider implements AcademicDatabaseProvider {
  final String? customDbPath;
  Database? _db;

  SqliteAcademicDatabaseProvider({this.customDbPath});

  @override
  String get engineName => Platform.isAndroid
      ? 'SQLite (sqflite Android)'
      : 'SQLite (sqflite_common_ffi)';

  @override
  bool get isInitialized => _db != null && _db!.isOpen;

  Database get _database {
    if (_db == null || !_db!.isOpen) {
      throw StateError('La base de datos SQLite no ha sido inicializada.');
    }
    return _db!;
  }

  @override
  Future<void> initialize() async {
    if (isInitialized) return;

    DatabaseFactory factory;
    String dbPath;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
      if (customDbPath != null) {
        dbPath = customDbPath!;
      } else {
        final databasesDir = await factory.getDatabasesPath();
        dbPath = p.join(databasesDir, StorageConstants.sqliteDbName);
      }
    } else {
      factory = sqflite.databaseFactory;
      if (customDbPath != null) {
        dbPath = customDbPath!;
      } else {
        final databasesDir = await sqflite.getDatabasesPath();
        dbPath = p.join(databasesDir, StorageConstants.sqliteDbName);
      }
    }

    _db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: StorageConstants.sqliteDbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );

    await _seedInitialDataIfEmpty();
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        correo TEXT NOT NULL UNIQUE,
        rol TEXT NOT NULL DEFAULT 'Docente',
        contrasena_hash TEXT NOT NULL,
        fecha_creacion TEXT NOT NULL,
        ultimo_acceso TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE students (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        matricula TEXT NOT NULL UNIQUE,
        grupo TEXT NOT NULL,
        estado INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        student_id TEXT NOT NULL,
        fecha TEXT NOT NULL,
        estado TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(student_id, fecha),
        FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance_audit (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        attendance_id INTEGER NOT NULL,
        estado_anterior TEXT NOT NULL,
        estado_nuevo TEXT NOT NULL,
        fecha_modificacion TEXT NOT NULL,
        FOREIGN KEY (attendance_id) REFERENCES attendance(id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_users_correo ON users(correo)',
    );
    await db.execute(
      'CREATE INDEX idx_students_matricula ON students(matricula)',
    );
    await db.execute(
      'CREATE INDEX idx_attendance_student_fecha ON attendance(student_id, fecha)',
    );
    await db.execute(
      'CREATE INDEX idx_attendance_fecha ON attendance(fecha)',
    );
    await db.execute(
      'CREATE INDEX idx_audit_attendance_id ON attendance_audit(attendance_id)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        "ALTER TABLE users ADD COLUMN rol TEXT NOT NULL DEFAULT 'Docente'",
      );
      await db.execute(
        'ALTER TABLE users ADD COLUMN ultimo_acceso TEXT',
      );
    }
  }

  Future<void> _seedInitialDataIfEmpty() async {
    final db = _database;
    final userCount = sqflite.Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM users'),
        ) ??
        0;

    if (userCount == 0) {
      final nowIso = DateTime.now().toIso8601String();
      await db.transaction((txn) async {
        await txn.insert('users', <String, dynamic>{
          'id': 'usr_docente_01',
          'nombre': 'Prof. Titular Académico',
          'correo': 'profesor@colegio.com',
          'rol': 'Docente',
          'contrasena_hash': PasswordHasher.hashPassword('123456'),
          'fecha_creacion': nowIso,
          'ultimo_acceso': null,
        });
        await txn.insert('users', <String, dynamic>{
          'id': 'usr_coord_02',
          'nombre': 'Dra. Laura Méndez',
          'correo': 'coordinador@colegio.com',
          'rol': 'Coordinador Académico',
          'contrasena_hash': PasswordHasher.hashPassword('admin123'),
          'fecha_creacion': nowIso,
          'ultimo_acceso': null,
        });
      });
    }

    final studentCount = sqflite.Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM students'),
        ) ??
        0;

    if (studentCount == 0) {
      final today = DateUtilsHelper.todayKey();
      final nowIso = DateTime.now().toIso8601String();
      final initialStudents = <Student>[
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

      await db.transaction((txn) async {
        for (final student in initialStudents) {
          await txn.insert('students', <String, dynamic>{
            'id': student.id,
            'nombre': student.name,
            'matricula': student.enrollmentCode,
            'grupo': student.group,
            'estado': 1,
          });
          await txn.insert('attendance', <String, dynamic>{
            'student_id': student.id,
            'fecha': today,
            'estado': student.status.dbValue,
            'updated_at': nowIso,
          });
        }
      });
    }
  }

  @override
  Future<UserProfile?> getUserByEmail(String email) async {
    final rows = await _database.query(
      'users',
      where: 'LOWER(correo) = ?',
      whereArgs: <Object>[email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  @override
  Future<UserProfile?> getUserById(String id) async {
    final rows = await _database.query(
      'users',
      where: 'id = ?',
      whereArgs: <Object>[id.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  @override
  Future<List<UserProfile>> getAllUsers() async {
    final rows = await _database.query('users', orderBy: 'id ASC');
    return rows.map(UserProfile.fromMap).toList(growable: false);
  }

  @override
  Future<void> updateUserName(String userId, String newName) async {
    await _database.update(
      'users',
      <String, dynamic>{'nombre': newName.trim()},
      where: 'id = ?',
      whereArgs: <Object>[userId.trim()],
    );
  }

  @override
  Future<void> updateLastAccess(String userId, DateTime timestamp) async {
    await _database.update(
      'users',
      <String, dynamic>{'ultimo_acceso': timestamp.toIso8601String()},
      where: 'id = ?',
      whereArgs: <Object>[userId.trim()],
    );
  }

  @override
  Future<List<Student>> getStudentsForDate(String date) async {
    final rows = await _database.rawQuery(
      '''
      SELECT s.id, s.nombre, s.matricula, s.grupo, s.estado,
             a.estado AS attendance_estado
      FROM students s
      LEFT JOIN attendance a
        ON a.student_id = s.id AND a.fecha = ?
      WHERE s.estado = 1
      ORDER BY CAST(s.id AS INTEGER) ASC, s.nombre ASC
      ''',
      <Object>[date],
    );

    return rows.map((row) {
      final rawAttendance = row['attendance_estado']?.toString();
      final isPresent = rawAttendance == null
          ? false
          : AttendanceStatus.fromDbValue(rawAttendance).isPresent;
      return Student.fromMap(row, isPresent: isPresent);
    }).toList(growable: false);
  }

  @override
  Future<Student?> getStudentByIdForDate(String studentId, String date) async {
    final rows = await _database.rawQuery(
      '''
      SELECT s.id, s.nombre, s.matricula, s.grupo, s.estado,
             a.estado AS attendance_estado
      FROM students s
      LEFT JOIN attendance a
        ON a.student_id = s.id AND a.fecha = ?
      WHERE s.id = ?
      LIMIT 1
      ''',
      <Object>[date, studentId.trim()],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final rawAttendance = row['attendance_estado']?.toString();
    final isPresent = rawAttendance == null
        ? false
        : AttendanceStatus.fromDbValue(rawAttendance).isPresent;
    return Student.fromMap(row, isPresent: isPresent);
  }

  @override
  Future<Student> createStudent(Student student, {required String date}) async {
    final nowIso = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      await txn.insert('students', <String, dynamic>{
        'id': student.id,
        'nombre': student.name,
        'matricula': student.enrollmentCode,
        'grupo': student.group,
        'estado': student.isActive ? 1 : 0,
      });
      await txn.insert('attendance', <String, dynamic>{
        'student_id': student.id,
        'fecha': date,
        'estado': student.status.dbValue,
        'updated_at': nowIso,
      });
    });
    return student;
  }

  @override
  Future<int> countStudents() async {
    return sqflite.Sqflite.firstIntValue(
          await _database
              .rawQuery('SELECT COUNT(*) FROM students WHERE estado = 1'),
        ) ??
        0;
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

    return _database.transaction((txn) async {
      final studentRows = await txn.query(
        'students',
        where: 'id = ?',
        whereArgs: <Object>[studentId.trim()],
        limit: 1,
      );
      if (studentRows.isEmpty) {
        throw ArgumentError('No existe el estudiante con ID "$studentId".');
      }

      final studentRow = studentRows.first;
      final existingRows = await txn.query(
        'attendance',
        where: 'student_id = ? AND fecha = ?',
        whereArgs: <Object>[studentId.trim(), date],
        limit: 1,
      );

      int attendanceId;
      String previousStatus;

      if (existingRows.isEmpty) {
        previousStatus = 'sin_registro';
        attendanceId = await txn.insert('attendance', <String, dynamic>{
          'student_id': studentId.trim(),
          'fecha': date,
          'estado': newStatus.dbValue,
          'updated_at': nowIso,
        });
      } else {
        final existing = existingRows.first;
        attendanceId = (existing['id'] as num).toInt();
        previousStatus = existing['estado'].toString();
        await txn.update(
          'attendance',
          <String, dynamic>{
            'estado': newStatus.dbValue,
            'updated_at': nowIso,
          },
          where: 'id = ?',
          whereArgs: <Object>[attendanceId],
        );
      }

      if (previousStatus != newStatus.dbValue) {
        await txn.insert('attendance_audit', <String, dynamic>{
          'attendance_id': attendanceId,
          'estado_anterior': previousStatus,
          'estado_nuevo': newStatus.dbValue,
          'fecha_modificacion': nowIso,
        });
      }

      return AttendanceRecord(
        id: attendanceId,
        studentId: studentId.trim(),
        studentName: studentRow['nombre'].toString(),
        enrollmentCode: studentRow['matricula'].toString(),
        date: date,
        status: newStatus,
        updatedAt: now,
      );
    });
  }

  @override
  Future<List<AttendanceRecord>> upsertBulkAttendanceWithAudit({
    required String date,
    required AttendanceStatus newStatus,
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now();
    final nowIso = now.toIso8601String();

    return _database.transaction((txn) async {
      final students = await txn.query(
        'students',
        where: 'estado = 1',
        orderBy: 'CAST(id AS INTEGER) ASC',
      );
      final results = <AttendanceRecord>[];

      for (final studentRow in students) {
        final studentId = studentRow['id'].toString();
        final existingRows = await txn.query(
          'attendance',
          where: 'student_id = ? AND fecha = ?',
          whereArgs: <Object>[studentId, date],
          limit: 1,
        );

        int attendanceId;
        String previousStatus;

        if (existingRows.isEmpty) {
          previousStatus = 'sin_registro';
          attendanceId = await txn.insert('attendance', <String, dynamic>{
            'student_id': studentId,
            'fecha': date,
            'estado': newStatus.dbValue,
            'updated_at': nowIso,
          });
        } else {
          final existing = existingRows.first;
          attendanceId = (existing['id'] as num).toInt();
          previousStatus = existing['estado'].toString();
          await txn.update(
            'attendance',
            <String, dynamic>{
              'estado': newStatus.dbValue,
              'updated_at': nowIso,
            },
            where: 'id = ?',
            whereArgs: <Object>[attendanceId],
          );
        }

        if (previousStatus != newStatus.dbValue) {
          await txn.insert('attendance_audit', <String, dynamic>{
            'attendance_id': attendanceId,
            'estado_anterior': previousStatus,
            'estado_nuevo': newStatus.dbValue,
            'fecha_modificacion': nowIso,
          });
        }

        results.add(
          AttendanceRecord(
            id: attendanceId,
            studentId: studentId,
            studentName: studentRow['nombre'].toString(),
            enrollmentCode: studentRow['matricula'].toString(),
            date: date,
            status: newStatus,
            updatedAt: now,
          ),
        );
      }

      return List<AttendanceRecord>.unmodifiable(results);
    });
  }

  @override
  Future<List<AttendanceRecord>> getAttendanceHistory({
    String? studentId,
    String? date,
  }) async {
    final whereClauses = <String>[];
    final args = <Object>[];

    if (studentId != null && studentId.trim().isNotEmpty) {
      whereClauses.add('a.student_id = ?');
      args.add(studentId.trim());
    }
    if (date != null && date.trim().isNotEmpty) {
      whereClauses.add('a.fecha = ?');
      args.add(date.trim());
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await _database.rawQuery(
      '''
      SELECT a.id, a.student_id, a.fecha, a.estado, a.updated_at,
             s.nombre AS student_name, s.matricula AS enrollment_code
      FROM attendance a
      INNER JOIN students s ON s.id = a.student_id
      $whereSql
      ORDER BY a.fecha DESC, a.updated_at DESC
      ''',
      args,
    );

    return rows.map(AttendanceRecord.fromMap).toList(growable: false);
  }

  @override
  Future<List<AttendanceAuditEntry>> getAuditHistory({
    String? studentId,
    int? attendanceId,
  }) async {
    final whereClauses = <String>[];
    final args = <Object>[];

    if (studentId != null && studentId.trim().isNotEmpty) {
      whereClauses.add('a.student_id = ?');
      args.add(studentId.trim());
    }
    if (attendanceId != null) {
      whereClauses.add('au.attendance_id = ?');
      args.add(attendanceId);
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await _database.rawQuery(
      '''
      SELECT au.id, au.attendance_id, au.estado_anterior, au.estado_nuevo,
             au.fecha_modificacion, a.student_id, a.fecha, s.nombre AS student_name
      FROM attendance_audit au
      INNER JOIN attendance a ON a.id = au.attendance_id
      INNER JOIN students s ON s.id = a.student_id
      $whereSql
      ORDER BY au.fecha_modificacion DESC, au.id DESC
      ''',
      args,
    );

    return rows.map(AttendanceAuditEntry.fromMap).toList(growable: false);
  }

  @override
  Future<List<String>> getAvailableAttendanceDates() async {
    final rows = await _database.rawQuery(
      'SELECT DISTINCT fecha FROM attendance ORDER BY fecha DESC',
    );
    return rows.map((row) => row['fecha'].toString()).toList(growable: false);
  }

  @override
  Future<int> countAttendanceRecords() async {
    return sqflite.Sqflite.firstIntValue(
          await _database.rawQuery('SELECT COUNT(*) FROM attendance'),
        ) ??
        0;
  }

  @override
  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }
}
