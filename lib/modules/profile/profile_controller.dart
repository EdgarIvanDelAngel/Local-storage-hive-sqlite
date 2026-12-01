import 'package:get/get.dart';

import '../../models/user_profile.dart';
import '../../routes/app_routes.dart';
import '../../services/attendance_service.dart';
import '../../services/theme_service.dart';
import '../access/access_controller.dart';

/// Controlador reactivo del perfil de usuario ampliado (nombre editable persistente).
class ProfileController extends GetxController {
  final AttendanceService _service;
  final AccessController _accessController;
  final ThemeService _themeService;

  ProfileController({
    required AttendanceService service,
    required AccessController accessController,
    required ThemeService themeService,
  })  : _service = service,
        _accessController = accessController,
        _themeService = themeService;

  final Rxn<UserProfile> profile = Rxn<UserProfile>();
  final RxBool isSaving = false.obs;
  final RxnString errorMessage = RxnString();

  bool get isDarkMode => _themeService.isDarkMode.value;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  Future<void> loadProfile() async {
    profile.value = await _service.getCurrentUserProfile();
  }

  Future<bool> updateDisplayName(String newName) async {
    errorMessage.value = null;
    isSaving.value = true;
    try {
      final updated = await _service.updateProfileName(newName);
      profile.value = updated;
      _accessController.refreshSessionFromService();
      isSaving.value = false;
      return true;
    } on AttendanceServiceException catch (error) {
      isSaving.value = false;
      errorMessage.value = error.message;
      return false;
    }
  }

  Future<void> toggleDarkMode(bool value) => _themeService.setDarkMode(value);

  Future<void> logout() async {
    await _accessController.logout();
    Get.offAllNamed(AppRoutes.login);
  }
}
