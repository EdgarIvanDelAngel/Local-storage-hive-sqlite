/// Estado de asistencia de un estudiante en el dominio.
enum AttendanceStatus {
  present,
  absent;

  bool get isPresent => this == AttendanceStatus.present;

  String get label => isPresent ? 'Presente' : 'Ausente';

  String get dbValue => isPresent ? 'presente' : 'ausente';

  String get stateDescription => 'Estado: $label';

  AttendanceStatus toggled() =>
      isPresent ? AttendanceStatus.absent : AttendanceStatus.present;

  static AttendanceStatus fromBool(bool isPresent) =>
      isPresent ? AttendanceStatus.present : AttendanceStatus.absent;

  static AttendanceStatus fromDbValue(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized == 'presente' || normalized == '1' || normalized == 'true'
        ? AttendanceStatus.present
        : AttendanceStatus.absent;
  }
}

/// Filtro de dominio para el estado de asistencia en listados.
enum AttendanceFilter {
  all,
  present,
  absent;

  String get label {
    switch (this) {
      case AttendanceFilter.all:
        return 'Todos';
      case AttendanceFilter.present:
        return 'Presentes';
      case AttendanceFilter.absent:
        return 'Ausentes';
    }
  }

  static AttendanceFilter fromKey(String? key) {
    switch (key?.trim().toLowerCase()) {
      case 'present':
        return AttendanceFilter.present;
      case 'absent':
        return AttendanceFilter.absent;
      default:
        return AttendanceFilter.all;
    }
  }
}

/// Modelo de dominio enriquecido (Modelo Gordo) para Estudiante.
///
/// Evolucionado para soportar persistencia relacional en SQLite (`matrícula`,
/// `grupo`, `estado`) conservando todas las reglas de negocio anteriores.
class Student {
  final String id;
  final String name;
  final String enrollmentCode;
  final String group;
  final bool isActive;
  AttendanceStatus _status;

  Student({
    required String id,
    required String name,
    String? enrollmentCode,
    String group = 'Grupo A',
    this.isActive = true,
    bool isPresent = false,
    AttendanceStatus? status,
  })  : id = _validateId(id),
        name = _validateName(name),
        enrollmentCode =
            (enrollmentCode == null || enrollmentCode.trim().isEmpty)
                ? 'MAT-${id.trim().padLeft(3, '0')}'
                : enrollmentCode.trim().toUpperCase(),
        group = group.trim().isEmpty ? 'Grupo A' : group.trim(),
        _status = status ?? AttendanceStatus.fromBool(isPresent);

  static String _validateId(String rawId) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError(
        'El identificador del estudiante no puede estar vacío.',
      );
    }
    return trimmed;
  }

  static String _validateName(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('El nombre del estudiante no puede estar vacío.');
    }
    if (trimmed.length < 2) {
      throw ArgumentError(
        'El nombre del estudiante debe tener al menos 2 caracteres.',
      );
    }
    return trimmed;
  }

  AttendanceStatus get status => _status;
  bool get isPresent => _status.isPresent;

  set isPresent(bool value) {
    updateAttendance(value);
  }

  String get attendanceLabel => _status.label;
  String get attendanceStateText => _status.stateDescription;
  String get formattedEnrollmentId => 'Matrícula / ID: #$id ($enrollmentCode)';

  void markPresent() => _status = AttendanceStatus.present;
  void markAbsent() => _status = AttendanceStatus.absent;
  void updateAttendance(bool present) =>
      _status = AttendanceStatus.fromBool(present);

  bool toggleAttendance() {
    _status = _status.toggled();
    return _status.isPresent;
  }

  bool hasId(String candidateId) => id == candidateId.trim();

  bool matchesQuery(String rawQuery) {
    final query = rawQuery.trim().toLowerCase();
    if (query.isEmpty) return true;

    final normalizedIdQuery =
        query.startsWith('#') ? query.substring(1).trim() : query;

    final matchesName = name.toLowerCase().contains(query);
    final matchesId = normalizedIdQuery.isNotEmpty &&
        id.toLowerCase().contains(normalizedIdQuery);
    final matchesEnrollment = enrollmentCode.toLowerCase().contains(query);
    final matchesGroup = group.toLowerCase().contains(query);

    return matchesName || matchesId || matchesEnrollment || matchesGroup;
  }

  bool matchesFilter(AttendanceFilter filter) {
    switch (filter) {
      case AttendanceFilter.all:
        return true;
      case AttendanceFilter.present:
        return isPresent;
      case AttendanceFilter.absent:
        return !isPresent;
    }
  }

  Student copyWith({
    String? id,
    String? name,
    String? enrollmentCode,
    String? group,
    bool? isActive,
    bool? isPresent,
    AttendanceStatus? status,
  }) {
    return Student(
      id: id ?? this.id,
      name: name ?? this.name,
      enrollmentCode: enrollmentCode ?? this.enrollmentCode,
      group: group ?? this.group,
      isActive: isActive ?? this.isActive,
      status: status ??
          (isPresent != null ? AttendanceStatus.fromBool(isPresent) : _status),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'nombre': name,
        'matricula': enrollmentCode,
        'grupo': group,
        'estado': isActive ? 1 : 0,
        'isPresent': isPresent,
      };

  factory Student.fromMap(Map<dynamic, dynamic> map, {bool? isPresent}) {
    final rawEstado = map['estado'];
    final active = rawEstado is bool
        ? rawEstado
        : (rawEstado is num ? rawEstado != 0 : true);
    final resolvedPresent = isPresent ?? (map['isPresent'] as bool? ?? false);

    return Student(
      id: map['id'].toString(),
      name: (map['nombre'] ?? map['name']).toString(),
      enrollmentCode: (map['matricula'] ?? map['enrollmentCode'])?.toString(),
      group: (map['grupo'] ?? map['group'] ?? 'Grupo A').toString(),
      isActive: active,
      isPresent: resolvedPresent,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Student &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          enrollmentCode == other.enrollmentCode &&
          group == other.group &&
          isActive == other.isActive &&
          _status == other._status;

  @override
  int get hashCode =>
      Object.hash(id, name, enrollmentCode, group, isActive, _status);
}
