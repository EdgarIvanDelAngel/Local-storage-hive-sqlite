import 'package:get/get.dart';

import '../../services/attendance_service.dart';
import '../../services/theme_service.dart';
import '../access/access_binding.dart';
import '../access/access_controller.dart';
import 'profile_controller.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    AccessBinding().dependencies();
    Get.lazyPut<ProfileController>(
      () => ProfileController(
        service: Get.find<AttendanceService>(),
        accessController: Get.find<AccessController>(),
        themeService: Get.find<ThemeService>(),
      ),
    );
  }
}
