import '../core/date_utils_helper.dart';
import '../models/attendance_record.dart';
import 'csv_file_writer_web.dart'
    if (dart.library.io) 'csv_file_writer_io.dart';

/// Resultado de la exportación de historial de asistencia a CSV.
class CsvExportResult {
  final String fileName;
  final String csvContent;
  final String? savedFilePath;
  final int rowCount;

  const CsvExportResult({
    required this.fileName,
    required this.csvContent,
    required this.savedFilePath,
    required this.rowCount,
  });
}

/// Servicio para generar y exportar el historial de asistencia en formato CSV.
class CsvExportService {
  const CsvExportService();

  static const String csvHeader =
      'Nombre del estudiante,Matrícula,Fecha,Estado,Última modificación';

  /// Genera una cadena CSV compatible con RFC-4180.
  String buildCsvContent(List<AttendanceRecord> records) {
    final buffer = StringBuffer()..writeln(csvHeader);
    for (final record in records) {
      final fields = <String>[
        _escapeField(record.studentName),
        _escapeField(record.enrollmentCode),
        _escapeField(record.date),
        _escapeField(record.status.label),
        _escapeField(DateUtilsHelper.formatDateTime(record.updatedAt)),
      ];
      buffer.writeln(fields.join(','));
    }
    return buffer.toString();
  }

  /// Genera el CSV y lo guarda en disco cuando la plataforma soporta sistema de archivos.
  Future<CsvExportResult> exportRecords(
    List<AttendanceRecord> records, {
    String? customDirectoryPath,
  }) async {
    final content = buildCsvContent(records);
    final stamp = DateUtilsHelper.todayKey();
    final fileName = 'asistencia_$stamp.csv';
    final savedPath = await saveCsvFileToPlatform(
      fileName,
      content,
      customDirectoryPath: customDirectoryPath,
    );

    return CsvExportResult(
      fileName: fileName,
      csvContent: content,
      savedFilePath: savedPath,
      rowCount: records.length,
    );
  }

  String _escapeField(String value) {
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
