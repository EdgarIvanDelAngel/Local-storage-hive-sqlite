import 'package:get/get.dart';

import '../../services/app_info_service.dart';

class AppInfoController extends GetxController {
  final AppInfoService _appInfoService;

  AppInfoController({required AppInfoService appInfoService})
      : _appInfoService = appInfoService;

  final Rxn<AppInfoSnapshot> snapshot = Rxn<AppInfoSnapshot>();
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadInfo();
  }

  Future<void> loadInfo() async {
    isLoading.value = true;
    try {
      snapshot.value = await _appInfoService.loadSnapshot();
    } finally {
      isLoading.value = false;
    }
  }
}
