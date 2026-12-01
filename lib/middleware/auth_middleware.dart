import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/attendance_service.dart';

/// Middleware de protección de navegación conectado a la sesión persistente en Hive.
class AuthMiddleware extends GetMiddleware {
  AuthMiddleware({super.priority = 1});

  bool _hasActiveSession() {
    if (!Get.isRegistered<AttendanceService>()) return false;
    return Get.find<AttendanceService>().isAuthenticated;
  }

  @override
  RouteSettings? redirect(String? route) {
    final isAuthenticated = _hasActiveSession();
    final isLoginRoute = route == AppRoutes.login;

    if (!isAuthenticated && !isLoginRoute) {
      return const RouteSettings(name: AppRoutes.login);
    }

    if (isAuthenticated && isLoginRoute) {
      return const RouteSettings(name: AppRoutes.dashboard);
    }

    return null;
  }
}
