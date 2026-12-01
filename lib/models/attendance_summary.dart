import 'student.dart';

/// Modelo de dominio enriquecido para las métricas de asistencia del Dashboard.
class AttendanceSummary {
  final int totalStudents;
  final int presentStudents;
  final int absentStudents;

  const AttendanceSummary({
    required this.totalStudents,
    required this.presentStudents,
    required this.absentStudents,
  });

  factory AttendanceSummary.fromStudents(List<Student> students) {
    final total = students.length;
    final present = students.where((student) => student.isPresent).length;
    final absent = total - present;

    return AttendanceSummary(
      totalStudents: total,
      presentStudents: present,
      absentStudents: absent,
    );
  }

  double get attendanceRatio =>
      totalStudents == 0 ? 0.0 : presentStudents / totalStudents;

  double get attendancePercentage => attendanceRatio * 100.0;
  String get formattedPercentage => '${attendancePercentage.round()}%';
  bool get allPresent => totalStudents > 0 && presentStudents == totalStudents;
  bool get allAbsent => totalStudents > 0 && absentStudents == totalStudents;

  String get statusSummaryText {
    if (totalStudents == 0) {
      return 'Sin estudiantes registrados en el grupo.';
    }
    if (allPresent) {
      return 'Asistencia completa registrada ($presentStudents de $totalStudents).';
    }
    if (allAbsent) {
      return 'Ningún estudiante marcado como presente.';
    }
    return '$presentStudents de $totalStudents estudiantes presentes ($formattedPercentage).';
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'totalStudents': totalStudents,
        'presentStudents': presentStudents,
        'absentStudents': absentStudents,
      };

  factory AttendanceSummary.fromMap(Map<dynamic, dynamic> map) {
    return AttendanceSummary(
      totalStudents: (map['totalStudents'] as num).toInt(),
      presentStudents: (map['presentStudents'] as num).toInt(),
      absentStudents: (map['absentStudents'] as num).toInt(),
    );
  }
}
