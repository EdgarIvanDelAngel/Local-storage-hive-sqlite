import 'dart:async';

import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import '../../models/attendance_record.dart';
import '../../models/attendance_summary.dart';
import '../../models/student.dart';
import '../../repositories/student_repository.dart';
import '../../services/attendance_event_bus.dart';
import '../../services/attendance_service.dart';

/// Controlador reactivo del Dashboard avanzado.
///
/// Combina **Observables** (`RxInt`, `RxDouble`, `RxString`, `RxBool`) para las métricas
/// del panel y una **StreamSubscription** controlada al `AttendanceEventBus` (cancelada
/// en `onClose()`) para actualizarse automáticamente ante cualquier cambio de asistencia.
class DashboardController extends GetxController {
  final AttendanceService _service;

  DashboardController({required AttendanceService service})
      : _service = service;

  final RxInt totalStudents = 0.obs;
  final RxInt presentStudents = 0.obs;
  final RxInt absentStudents = 0.obs;
  final RxDouble attendanceRatio = 0.0.obs;
  final RxString formattedPercentage = '0%'.obs;
  final RxString statusSummaryText = ''.obs;

  final RxString databaseEngine = ''.obs;
  final RxString lastDataSource = ''.obs;
  final RxBool cacheIsValid = false.obs;
  final RxInt totalAttendanceRecords = 0.obs;

  final RxList<AttendanceRecord> recentRecords = <AttendanceRecord>[].obs;
  final RxMap<String, int> recordsByDate = <String, int>{}.obs;
  final RxBool isLoading = false.obs;

  StreamSubscription<List<Student>>? _studentsSub;
  StreamSubscription<AttendanceChangeEvent>? _changesSub;

  Stream<AttendanceChangeEvent> get liveEventsStream =>
      _service.eventBus.attendanceChangesStream;

  List<AttendanceChangeEvent> get recentStreamEvents =>
      _service.eventBus.recentEvents;

  @override
  void onInit() {
    super.onInit();
    _studentsSub = _service.eventBus.studentsUpdatesStream.listen(
      (students) {
        _applySummary(students);
        _refreshStorageIndicators();
      },
    );
    _changesSub = _service.eventBus.attendanceChangesStream.listen((_) {
      _refreshRecentHistory();
    });
    loadDashboard();
  }

  @override
  void onClose() {
    _studentsSub?.cancel();
    _changesSub?.cancel();
    super.onClose();
  }

  Future<void> loadDashboard({bool forceRefresh = false}) async {
    isLoading.value = true;
    try {
      final students = await _service.fetchStudents(
        forceRefresh: forceRefresh,
        date: DateUtilsHelper.todayKey(),
      );
      _applySummary(students);
      await _refreshRecentHistory();
      await _refreshStorageIndicators();
    } finally {
      isLoading.value = false;
    }
  }

  void _applySummary(List<Student> students) {
    final summary = AttendanceSummary.fromStudents(students);
    totalStudents.value = summary.totalStudents;
    presentStudents.value = summary.presentStudents;
    absentStudents.value = summary.absentStudents;
    attendanceRatio.value = summary.attendanceRatio;
    formattedPercentage.value = summary.formattedPercentage;
    statusSummaryText.value = summary.statusSummaryText;
  }

  Future<void> _refreshRecentHistory() async {
    final history = await _service.getAttendanceHistory();
    recentRecords.assignAll(history.take(6));

    final byDate = <String, int>{};
    for (final rec in history) {
      byDate[rec.date] = (byDate[rec.date] ?? 0) + 1;
    }
    recordsByDate.assignAll(byDate);
  }

  Future<void> _refreshStorageIndicators() async {
    final CacheStatusInfo status = _service.getCacheStatus();
    databaseEngine.value = status.databaseEngine;
    lastDataSource.value = status.lastDataSource;
    cacheIsValid.value = status.isValid;
    totalAttendanceRecords.value = await _service.countAttendanceRecords();
  }

  Future<void> markAllStudents({required bool isPresent}) async {
    await _service.registerBulkAttendance(isPresent: isPresent);
    await _refreshRecentHistory();
    await _refreshStorageIndicators();
  }
}
