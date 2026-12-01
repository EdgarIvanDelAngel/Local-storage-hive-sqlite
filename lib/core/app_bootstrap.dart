import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../data/providers/academic_database_provider.dart';
import '../data/providers/hive_storage_provider.dart';
import '../data/providers/sqlite_academic_database_provider.dart';
import '../data/providers/web_academic_database_provider.dart';
import '../repositories/student_repository.dart';
import '../repositories/user_repository.dart';
import '../services/app_info_service.dart';
import '../services/attendance_event_bus.dart';
import '../services/attendance_service.dart';
import '../services/csv_export_service.dart';
import '../services/theme_service.dart';

/// Inicialización centralizada de almacenamiento (Hive + SQLite/Web),
/// repositorios, bus de Streams y servicios compartidos.
class AppBootstrap {
  AppBootstrap._();

  static Future<void> initialize({
    bool useFlutterHiveInit = true,
    String? customHivePath,
    String? customSqlitePath,
    Duration loginDelay = const Duration(milliseconds: 350),
    Duration simulatedErrorDelay = const Duration(milliseconds: 500),
    bool forceWebProvider = false,
  }) async {
    final hiveProvider = HiveStorageProvider();
    if (useFlutterHiveInit) {
      await hiveProvider.initializeFlutter();
    } else if (customHivePath != null) {
      await hiveProvider.initializeAtPath(
        customHivePath,
        openWebBox: kIsWeb || forceWebProvider,
      );
    } else {
      await hiveProvider.initializeFlutter();
    }
    Get.put<HiveStorageProvider>(hiveProvider, permanent: true);

    final AcademicDatabaseProvider dbProvider = (kIsWeb || forceWebProvider)
        ? WebAcademicDatabaseProvider(hiveProvider)
        : SqliteAcademicDatabaseProvider(customDbPath: customSqlitePath);
    await dbProvider.initialize();
    Get.put<AcademicDatabaseProvider>(dbProvider, permanent: true);

    final studentRepo = PersistentStudentRepository(
      databaseProvider: dbProvider,
      hiveProvider: hiveProvider,
      simulatedErrorDelay: simulatedErrorDelay,
    );
    Get.put<StudentRepository>(studentRepo, permanent: true);

    final userRepo = UserRepository(
      databaseProvider: dbProvider,
      hiveProvider: hiveProvider,
    );
    Get.put<UserRepository>(userRepo, permanent: true);

    final eventBus = AttendanceEventBus();
    Get.put<AttendanceEventBus>(eventBus, permanent: true);

    final attendanceService = AttendanceService(
      repository: studentRepo,
      userRepository: userRepo,
      eventBus: eventBus,
      loginDelay: loginDelay,
    );
    Get.put<AttendanceService>(attendanceService, permanent: true);

    Get.put<CsvExportService>(const CsvExportService(), permanent: true);
    Get.put<AppInfoService>(
      AppInfoService(attendanceService: attendanceService),
      permanent: true,
    );

    final themeService = ThemeService(userRepository: userRepo);
    Get.put<ThemeService>(themeService, permanent: true);
  }

  /// Libera Streams y cierra conexiones de almacenamiento (útil en pruebas).
  static Future<void> disposeAll() async {
    if (Get.isRegistered<AttendanceEventBus>()) {
      await Get.find<AttendanceEventBus>().dispose();
    }
    if (Get.isRegistered<AcademicDatabaseProvider>()) {
      await Get.find<AcademicDatabaseProvider>().close();
    }
    if (Get.isRegistered<HiveStorageProvider>()) {
      await Get.find<HiveStorageProvider>().close();
    }
  }
}
