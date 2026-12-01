import 'package:get/get.dart';

import '../../repositories/student_repository.dart';
import '../../services/attendance_service.dart';
import '../../services/theme_service.dart';

/// Controlador de preferencias visuales (tema claro/oscuro) y administración de caché Hive.
class SettingsController extends GetxController {
  final AttendanceService _service;
  final ThemeService _themeService;

  SettingsController({
    required AttendanceService service,
    required ThemeService themeService,
  })  : _service = service,
        _themeService = themeService;

  final Rxn<CacheStatusInfo> cacheStatus = Rxn<CacheStatusInfo>();
  final RxInt cacheTtlMinutes = 5.obs;
  final RxBool isWorking = false.obs;

  RxBool get isDarkMode => _themeService.isDarkMode;

  @override
  void onInit() {
    super.onInit();
    refreshStatus();
  }

  void refreshStatus() {
    cacheTtlMinutes.value = _service.getCacheTtlMinutes();
    cacheStatus.value = _service.getCacheStatus();
  }

  Future<void> setDarkMode(bool value) => _themeService.setDarkMode(value);

  Future<void> updateCacheTtl(int minutes) async {
    await _service.setCacheTtlMinutes(minutes);
    refreshStatus();
  }

  Future<void> clearCacheOnly() async {
    isWorking.value = true;
    try {
      await _service.clearCacheOnly();
      refreshStatus();
    } finally {
      isWorking.value = false;
    }
  }

  Future<void> reloadFromSqlite() async {
    isWorking.value = true;
    try {
      await _service.fetchStudents(forceRefresh: true);
      refreshStatus();
    } finally {
      isWorking.value = false;
    }
  }
}
