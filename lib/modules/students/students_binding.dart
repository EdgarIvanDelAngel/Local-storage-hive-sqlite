import 'package:get/get.dart';

import '../../services/attendance_service.dart';
import '../access/access_binding.dart';
import 'students_controller.dart';

class StudentsBinding extends Bindings {
  @override
  void dependencies() {
    AccessBinding().dependencies();
    if (!Get.isRegistered<StudentsController>()) {
      Get.put<StudentsController>(
        StudentsController(service: Get.find<AttendanceService>()),
      );
    }
  }
}
