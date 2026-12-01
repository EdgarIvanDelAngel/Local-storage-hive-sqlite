import 'package:get/get.dart';

import '../../services/attendance_service.dart';
import 'access_controller.dart';

class AccessBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AccessController>()) {
      Get.put<AccessController>(
        AccessController(service: Get.find<AttendanceService>()),
        permanent: true,
      );
    }
  }
}
