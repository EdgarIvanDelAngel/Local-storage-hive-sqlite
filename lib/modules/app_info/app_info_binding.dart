import 'package:get/get.dart';

import '../../services/app_info_service.dart';
import '../access/access_binding.dart';
import 'app_info_controller.dart';

class AppInfoBinding extends Bindings {
  @override
  void dependencies() {
    AccessBinding().dependencies();
    Get.lazyPut<AppInfoController>(
      () => AppInfoController(appInfoService: Get.find<AppInfoService>()),
    );
  }
}
