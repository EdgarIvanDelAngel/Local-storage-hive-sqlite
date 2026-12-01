import 'dart:async';

import '../models/student.dart';

/// Evento emitido por el Stream de cambios de asistencia.
class AttendanceChangeEvent {
  final String? studentId;
  final String studentName;
  final String date;
  final bool isPresent;
  final bool isBulk;
  final DateTime timestamp;

  const AttendanceChangeEvent({
    required this.studentId,
    required this.studentName,
    required this.date,
    required this.isPresent,
    required this.isBulk,
    required this.timestamp,
  });

  String get summaryMessage => isBulk
      ? 'Registro grupal ($date): todos marcados como ${isPresent ? 'Presentes' : 'Ausentes'}'
      : '$studentName ($date): ${isPresent ? 'Presente' : 'Ausente'}';
}

/// Bus de eventos basado en Dart `StreamController.broadcast()`.
///
/// Diferencia arquitectónica respecto a Observables (`Rx` / `Obx`):
/// - Los **Observables** (`RxBool`, `RxList`, `RxInt`, etc.) mantienen el último estado
///   síncrono de presentación en un controlador y reconstruyen widgets puntuales con `Obx`.
/// - Los **Streams** aquí implementados propagan *eventos temporales asíncronos*
///   (cambios de asistencia y actualizaciones de estudiantes) a cualquier vista o
///   controlador suscrito mediante `StreamBuilder` o `StreamSubscription`, con
///   cancelación controlada en `onClose()` / `dispose()`.
class AttendanceEventBus {
  final StreamController<AttendanceChangeEvent> _attendanceChangesController =
      StreamController<AttendanceChangeEvent>.broadcast();

  final StreamController<List<Student>> _studentsUpdatesController =
      StreamController<List<Student>>.broadcast();

  final List<AttendanceChangeEvent> _recentEvents = <AttendanceChangeEvent>[];

  Stream<AttendanceChangeEvent> get attendanceChangesStream =>
      _attendanceChangesController.stream;

  Stream<List<Student>> get studentsUpdatesStream =>
      _studentsUpdatesController.stream;

  List<AttendanceChangeEvent> get recentEvents =>
      List<AttendanceChangeEvent>.unmodifiable(_recentEvents);

  bool get isClosed =>
      _attendanceChangesController.isClosed &&
      _studentsUpdatesController.isClosed;

  void emitAttendanceChange(AttendanceChangeEvent event) {
    if (_attendanceChangesController.isClosed) return;
    _recentEvents.insert(0, event);
    if (_recentEvents.length > 20) {
      _recentEvents.removeLast();
    }
    _attendanceChangesController.add(event);
  }

  void emitStudentsUpdate(List<Student> students) {
    if (_studentsUpdatesController.isClosed) return;
    _studentsUpdatesController.add(List<Student>.unmodifiable(students));
  }

  /// Libera los `StreamController` al finalizar el ciclo de vida.
  Future<void> dispose() async {
    if (!_attendanceChangesController.isClosed) {
      await _attendanceChangesController.close();
    }
    if (!_studentsUpdatesController.isClosed) {
      await _studentsUpdatesController.close();
    }
  }
}
