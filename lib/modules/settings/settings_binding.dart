import 'package:get/get.dart';

import '../../services/attendance_service.dart';
import '../../services/theme_service.dart';
import '../access/access_binding.dart';
import 'settings_controller.dart';

class SettingsBinding extends Bindings {
  @override
  void dependencies() {
    AccessBinding().dependencies();
    Get.lazyPut<SettingsController>(
      () => SettingsController(
        service: Get.find<AttendanceService>(),
        themeService: Get.find<ThemeService>(),
      ),
    );
  }
}
