import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../repositories/user_repository.dart';

/// Servicio reactivo (`RxBool`) para gestionar y persistir el tema claro/oscuro en Hive.
class ThemeService extends GetxService {
  final UserRepository _userRepository;

  ThemeService({required UserRepository userRepository})
      : _userRepository = userRepository;

  final RxBool isDarkMode = false.obs;

  ThemeMode get themeMode =>
      isDarkMode.value ? ThemeMode.dark : ThemeMode.light;

  @override
  void onInit() {
    super.onInit();
    isDarkMode.value = _userRepository.isDarkMode();
  }

  Future<void> setDarkMode(bool dark) async {
    isDarkMode.value = dark;
    await _userRepository.setDarkMode(dark);
    Get.changeThemeMode(themeMode);
  }

  Future<void> toggleTheme() => setDarkMode(!isDarkMode.value);
}
