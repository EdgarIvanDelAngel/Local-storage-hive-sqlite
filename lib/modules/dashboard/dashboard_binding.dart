import 'package:get/get.dart';

import '../../services/attendance_service.dart';
import '../access/access_binding.dart';
import 'dashboard_controller.dart';

class DashboardBinding extends Bindings {
  @override
  void dependencies() {
    AccessBinding().dependencies();
    if (!Get.isRegistered<DashboardController>()) {
      Get.put<DashboardController>(
        DashboardController(service: Get.find<AttendanceService>()),
      );
    }
  }
}
