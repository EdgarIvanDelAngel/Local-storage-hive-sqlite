import 'dart:async';

import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import '../../models/attendance_summary.dart';
import '../../models/student.dart';
import '../../services/attendance_service.dart';

/// Controlador reactivo del módulo `attendance` para registro individual y grupal por fecha.
class AttendanceModuleController extends GetxController {
  final AttendanceService _service;

  AttendanceModuleController({required AttendanceService service})
      : _service = service;

  final RxString selectedDate = DateUtilsHelper.todayKey().obs;
  final RxList<Student> students = <Student>[].obs;
  final RxBool isLoading = false.obs;

  StreamSubscription<List<Student>>? _studentsSub;

  AttendanceSummary get summary => AttendanceSummary.fromStudents(students);

  @override
  void onInit() {
    super.onInit();
    _studentsSub = _service.eventBus.studentsUpdatesStream.listen((updated) {
      if (selectedDate.value == DateUtilsHelper.todayKey()) {
        students.assignAll(updated);
      }
    });
    loadForDate(selectedDate.value);
  }

  @override
  void onClose() {
    _studentsSub?.cancel();
    super.onClose();
  }

  Future<void> loadForDate(String date) async {
    selectedDate.value = date;
    isLoading.value = true;
    try {
      final loaded = await _service.fetchStudents(
        forceRefresh: date != DateUtilsHelper.todayKey(),
        date: date,
      );
      students.assignAll(loaded);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> setStudentAttendance(String studentId, bool isPresent) async {
    await _service.registerAttendance(
      studentId: studentId,
      isPresent: isPresent,
      date: selectedDate.value,
    );
    if (selectedDate.value != DateUtilsHelper.todayKey()) {
      await loadForDate(selectedDate.value);
    }
  }

  Future<void> markAll({required bool isPresent}) async {
    await _service.registerBulkAttendance(
      isPresent: isPresent,
      date: selectedDate.value,
    );
    if (selectedDate.value != DateUtilsHelper.todayKey()) {
      await loadForDate(selectedDate.value);
    }
  }
}
