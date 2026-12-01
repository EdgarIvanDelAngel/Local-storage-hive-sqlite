import 'package:get/get.dart';

import '../../services/attendance_service.dart';
import '../access/access_binding.dart';
import 'attendance_controller.dart';

class AttendanceBinding extends Bindings {
  @override
  void dependencies() {
    AccessBinding().dependencies();
    Get.lazyPut<AttendanceModuleController>(
      () => AttendanceModuleController(service: Get.find<AttendanceService>()),
    );
  }
}
