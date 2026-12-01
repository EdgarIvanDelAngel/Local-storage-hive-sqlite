import 'package:get/get.dart';

import '../../models/teacher_session.dart';
import '../../models/user_profile.dart';
import '../../services/attendance_service.dart';

/// Controlador reactivo (`Rx` / `Obx`) del módulo `access` para inicio y cierre de sesión persistente.
class AccessController extends GetxController {
  final AttendanceService _service;

  AccessController({required AttendanceService service}) : _service = service;

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();
  final Rxn<TeacherSession> session = Rxn<TeacherSession>();
  final RxList<UserProfile> demoUsers = <UserProfile>[].obs;

  bool get isAuthenticated => _service.isAuthenticated;

  @override
  void onInit() {
    super.onInit();
    session.value = _service.restoreSession();
    _loadDemoUsers();
  }

  Future<void> _loadDemoUsers() async {
    final users = await _service.getDemoUsers();
    demoUsers.assignAll(users);
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    errorMessage.value = null;
    isLoading.value = true;

    try {
      final created = await _service.signIn(email: email, password: password);
      session.value = created;
      isLoading.value = false;
      return true;
    } on AttendanceServiceException catch (error) {
      isLoading.value = false;
      errorMessage.value = error.message;
      return false;
    }
  }

  Future<void> logout() async {
    await _service.signOut();
    session.value = null;
    errorMessage.value = null;
    isLoading.value = false;
  }

  void refreshSessionFromService() {
    session.value = _service.currentSession;
  }
}
