import 'student.dart';

/// Registro histórico de asistencia almacenado en SQLite (`attendance`).
class AttendanceRecord {
  final int? id;
  final String studentId;
  final String studentName;
  final String enrollmentCode;
  final String date; // YYYY-MM-DD
  final AttendanceStatus status;
  final DateTime updatedAt;

  const AttendanceRecord({
    this.id,
    required this.studentId,
    this.studentName = '',
    this.enrollmentCode = '',
    required this.date,
    required this.status,
    required this.updatedAt,
  });

  bool get isPresent => status.isPresent;

  Map<String, dynamic> toDbMap() => <String, dynamic>{
        if (id != null) 'id': id,
        'student_id': studentId,
        'fecha': date,
        'estado': status.dbValue,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory AttendanceRecord.fromMap(Map<dynamic, dynamic> map) {
    return AttendanceRecord(
      id: (map['id'] as num?)?.toInt(),
      studentId: map['student_id'].toString(),
      studentName: (map['student_name'] ?? map['nombre'] ?? '').toString(),
      enrollmentCode:
          (map['enrollment_code'] ?? map['matricula'] ?? '').toString(),
      date: map['fecha'].toString(),
      status: AttendanceStatus.fromDbValue(map['estado'].toString()),
      updatedAt: DateTime.parse(map['updated_at'].toString()),
    );
  }
}

/// Registro de auditoría de cambios de asistencia (`attendance_audit`).
class AttendanceAuditEntry {
  final int? id;
  final int attendanceId;
  final String studentId;
  final String studentName;
  final String date;
  final String previousStatus;
  final String newStatus;
  final DateTime modifiedAt;

  const AttendanceAuditEntry({
    this.id,
    required this.attendanceId,
    this.studentId = '',
    this.studentName = '',
    this.date = '',
    required this.previousStatus,
    required this.newStatus,
    required this.modifiedAt,
  });

  Map<String, dynamic> toDbMap() => <String, dynamic>{
        if (id != null) 'id': id,
        'attendance_id': attendanceId,
        'estado_anterior': previousStatus,
        'estado_nuevo': newStatus,
        'fecha_modificacion': modifiedAt.toIso8601String(),
      };

  factory AttendanceAuditEntry.fromMap(Map<dynamic, dynamic> map) {
    return AttendanceAuditEntry(
      id: (map['id'] as num?)?.toInt(),
      attendanceId: (map['attendance_id'] as num).toInt(),
      studentId: (map['student_id'] ?? '').toString(),
      studentName: (map['student_name'] ?? map['nombre'] ?? '').toString(),
      date: (map['fecha'] ?? '').toString(),
      previousStatus: map['estado_anterior'].toString(),
      newStatus: map['estado_nuevo'].toString(),
      modifiedAt: DateTime.parse(map['fecha_modificacion'].toString()),
    );
  }
}
