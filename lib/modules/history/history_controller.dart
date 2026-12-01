import 'dart:async';

import 'package:get/get.dart';

import '../../models/attendance_record.dart';
import '../../models/student.dart';
import '../../services/attendance_event_bus.dart';
import '../../services/attendance_service.dart';
import '../../services/csv_export_service.dart';

/// Controlador del módulo `history`: historial de asistencia, auditoría y exportación CSV.
class HistoryController extends GetxController {
  final AttendanceService _service;
  final CsvExportService _csvExportService;

  HistoryController({
    required AttendanceService service,
    required CsvExportService csvExportService,
  })  : _service = service,
        _csvExportService = csvExportService;

  final RxList<AttendanceRecord> records = <AttendanceRecord>[].obs;
  final RxList<AttendanceAuditEntry> auditEntries =
      <AttendanceAuditEntry>[].obs;
  final RxList<Student> students = <Student>[].obs;
  final RxList<String> availableDates = <String>[].obs;

  final RxnString selectedStudentId = RxnString();
  final RxnString selectedDate = RxnString();
  final RxBool isLoading = false.obs;

  StreamSubscription<AttendanceChangeEvent>? _changesSub;

  @override
  void onInit() {
    super.onInit();
    _changesSub = _service.eventBus.attendanceChangesStream.listen((_) {
      loadHistory();
    });
    loadHistory();
  }

  @override
  void onClose() {
    _changesSub?.cancel();
    super.onClose();
  }

  Future<void> loadHistory() async {
    isLoading.value = true;
    try {
      students.assignAll(await _service.fetchStudents());
      availableDates.assignAll(await _service.getAvailableDates());
      records.assignAll(
        await _service.getAttendanceHistory(
          studentId: selectedStudentId.value,
          date: selectedDate.value,
        ),
      );
      auditEntries.assignAll(
        await _service.getAuditHistory(studentId: selectedStudentId.value),
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> filterByStudent(String? studentId) async {
    selectedStudentId.value = studentId;
    await loadHistory();
  }

  Future<void> filterByDate(String? date) async {
    selectedDate.value = date;
    await loadHistory();
  }

  Future<void> clearFilters() async {
    selectedStudentId.value = null;
    selectedDate.value = null;
    await loadHistory();
  }

  Future<CsvExportResult> exportCsv() {
    return _csvExportService.exportRecords(records);
  }
}
