import 'package:get/get.dart';

import '../middleware/auth_middleware.dart';
import '../modules/access/access_binding.dart';
import '../modules/access/access_view.dart';
import '../modules/app_info/app_info_binding.dart';
import '../modules/app_info/app_info_view.dart';
import '../modules/attendance/attendance_binding.dart';
import '../modules/attendance/attendance_view.dart';
import '../modules/dashboard/dashboard_binding.dart';
import '../modules/dashboard/dashboard_view.dart';
import '../modules/history/history_binding.dart';
import '../modules/history/history_view.dart';
import '../modules/profile/profile_binding.dart';
import '../modules/profile/profile_view.dart';
import '../modules/settings/settings_binding.dart';
import '../modules/settings/settings_view.dart';
import '../modules/students/student_detail_view.dart';
import '../modules/students/students_binding.dart';
import '../modules/students/students_view.dart';

/// Rutas centralizadas de la aplicación modular con Bindings y AuthMiddleware.
class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String students = '/students';
  static const String studentDetail = '/student-detail';
  static const String attendance = '/attendance';
  static const String history = '/history';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String appInfo = '/app-info';

  static List<GetPage<dynamic>> get pages => <GetPage<dynamic>>[
        GetPage<dynamic>(
          name: login,
          page: () => const AccessView(),
          binding: AccessBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: dashboard,
          page: () => const DashboardView(),
          binding: DashboardBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: students,
          page: () => const StudentsView(),
          binding: StudentsBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: studentDetail,
          page: () => const StudentDetailView(),
          binding: StudentsBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: attendance,
          page: () => const AttendanceView(),
          binding: AttendanceBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: history,
          page: () => const HistoryView(),
          binding: HistoryBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: profile,
          page: () => const ProfileView(),
          binding: ProfileBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: settings,
          page: () => const SettingsView(),
          binding: SettingsBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
        GetPage<dynamic>(
          name: appInfo,
          page: () => const AppInfoView(),
          binding: AppInfoBinding(),
          middlewares: <GetMiddleware>[AuthMiddleware()],
        ),
      ];
}
