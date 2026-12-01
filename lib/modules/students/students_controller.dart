import 'dart:async';

import 'package:get/get.dart';

import '../../models/student.dart';
import '../../services/attendance_service.dart';

/// Controlador reactivo (`RxList`, `RxString`, `RxBool`, `Rx<AttendanceFilter>`)
/// para el catálogo de estudiantes, filtros persistentes y detalle sincronizado.
class StudentsController extends GetxController {
  final AttendanceService _service;

  StudentsController({required AttendanceService service}) : _service = service;

  final RxList<Student> students = <Student>[].obs;
  final RxString searchQuery = ''.obs;
  final Rx<AttendanceFilter> selectedFilter = AttendanceFilter.all.obs;
  final RxnString selectedStudentId = RxnString();

  final RxBool isLoading = false.obs;
  final RxBool hasError = false.obs;
  final RxString errorTitle = 'Ocurrió un error al cargar la lista'.obs;
  final RxString errorMessage =
      'No se pudo conectar con el servidor escolar.'.obs;

  StreamSubscription<List<Student>>? _studentsSub;

  List<Student> get filteredStudents => _service.filterStudents(
        students,
        query: searchQuery.value,
        filter: selectedFilter.value,
      );

  @override
  void onInit() {
    super.onInit();
    selectedFilter.value = _service.getLastAttendanceFilter();
    _studentsSub = _service.eventBus.studentsUpdatesStream.listen(
      students.assignAll,
    );
    fetchStudents();
  }

  @override
  void onClose() {
    _studentsSub?.cancel();
    super.onClose();
  }

  Future<void> fetchStudents({
    bool forceRefresh = false,
    bool forceError = false,
  }) async {
    isLoading.value = true;
    hasError.value = false;
    try {
      final loaded = await _service.fetchStudents(
        forceRefresh: forceRefresh,
        forceError: forceError,
      );
      students.assignAll(loaded);
      isLoading.value = false;
    } on AttendanceServiceException catch (error) {
      isLoading.value = false;
      hasError.value = true;
      errorTitle.value = error.title;
      errorMessage.value = error.message;
    }
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
  }

  Future<void> setAttendanceFilter(AttendanceFilter filter) async {
    selectedFilter.value = filter;
    await _service.setLastAttendanceFilter(filter);
  }

  Future<void> clearFilters() async {
    searchQuery.value = '';
    selectedFilter.value = AttendanceFilter.all;
    await _service.setLastAttendanceFilter(AttendanceFilter.all);
  }

  void selectStudent(String studentId) {
    selectedStudentId.value = studentId;
  }

  Student? findLocalStudent(String id) {
    for (final s in students) {
      if (s.hasId(id)) return s;
    }
    return null;
  }

  Future<void> toggleAttendance(String studentId) async {
    await _service.toggleStudentAttendance(studentId);
  }

  Future<void> updateAttendance(String studentId, bool isPresent) async {
    await _service.registerAttendance(
      studentId: studentId,
      isPresent: isPresent,
    );
  }

  Future<void> markAll({required bool isPresent}) async {
    await _service.registerBulkAttendance(isPresent: isPresent);
  }

  Future<Student> addStudent({
    required String name,
    required String enrollmentCode,
    required String group,
  }) {
    return _service.createStudent(
      name: name,
      enrollmentCode: enrollmentCode,
      group: group,
    );
  }
}
