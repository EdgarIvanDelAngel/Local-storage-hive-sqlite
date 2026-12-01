import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core/app_bootstrap.dart';
import 'core/app_theme.dart';
import 'modules/access/access_binding.dart';
import 'routes/app_routes.dart';
import 'services/attendance_service.dart';
import 'services/theme_service.dart';

export 'core/app_bootstrap.dart';
export 'core/date_utils_helper.dart';
export 'core/password_hasher.dart';
export 'core/storage_constants.dart';
export 'data/providers/academic_database_provider.dart';
export 'data/providers/hive_storage_provider.dart';
export 'data/providers/sqlite_academic_database_provider.dart';
export 'data/providers/web_academic_database_provider.dart';
export 'middleware/auth_middleware.dart';
export 'models/attendance_record.dart';
export 'models/attendance_summary.dart';
export 'models/student.dart';
export 'models/teacher_session.dart';
export 'models/user_profile.dart';
export 'modules/access/access_binding.dart';
export 'modules/access/access_controller.dart';
export 'modules/access/access_view.dart';
export 'modules/app_info/app_info_binding.dart';
export 'modules/app_info/app_info_controller.dart';
export 'modules/app_info/app_info_view.dart';
export 'modules/attendance/attendance_binding.dart';
export 'modules/attendance/attendance_controller.dart';
export 'modules/attendance/attendance_view.dart';
export 'modules/dashboard/dashboard_binding.dart';
export 'modules/dashboard/dashboard_controller.dart';
export 'modules/dashboard/dashboard_view.dart';
export 'modules/history/history_binding.dart';
export 'modules/history/history_controller.dart';
export 'modules/history/history_view.dart';
export 'modules/profile/profile_binding.dart';
export 'modules/profile/profile_controller.dart';
export 'modules/profile/profile_view.dart';
export 'modules/settings/settings_binding.dart';
export 'modules/settings/settings_controller.dart';
export 'modules/settings/settings_view.dart';
export 'modules/students/student_detail_view.dart';
export 'modules/students/students_binding.dart';
export 'modules/students/students_controller.dart';
export 'modules/students/students_view.dart';
export 'repositories/student_repository.dart';
export 'repositories/user_repository.dart';
export 'routes/app_routes.dart';
export 'services/app_info_service.dart';
export 'services/attendance_event_bus.dart';
export 'services/attendance_service.dart';
export 'services/csv_export_service.dart';
export 'services/theme_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppBootstrap.initialize(useFlutterHiveInit: true);

  final hasSession = Get.find<AttendanceService>().isAuthenticated;
  runApp(
    AttendanceApp(
      initialRoute: hasSession ? AppRoutes.dashboard : AppRoutes.login,
    ),
  );
}

class AttendanceApp extends StatelessWidget {
  final String initialRoute;

  const AttendanceApp({
    super.key,
    this.initialRoute = AppRoutes.login,
  });

  @override
  Widget build(BuildContext context) {
    final themeService = Get.find<ThemeService>();

    return Obx(
      () => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Control de Asistencia',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeService.themeMode,
        initialBinding: AccessBinding(),
        initialRoute: initialRoute,
        getPages: AppRoutes.pages,
      ),
    );
  }
}
