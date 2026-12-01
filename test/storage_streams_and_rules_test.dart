import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:pantallas_navegacion/main.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late String hiveDirPath;
  late String sqliteFilePath;

  Future<void> boot({Duration loginDelay = Duration.zero}) async {
    Get.reset();
    await AppBootstrap.initialize(
      useFlutterHiveInit: false,
      customHivePath: hiveDirPath,
      customSqlitePath: sqliteFilePath,
      loginDelay: loginDelay,
      simulatedErrorDelay: Duration.zero,
    );
  }

  setUp(() async {
    Get.testMode = true;
    tempDir = await Directory.systemTemp.createTemp('asistencia_final_test_');
    hiveDirPath = p.join(tempDir.path, 'hive');
    await Directory(hiveDirPath).create(recursive: true);
    sqliteFilePath = p.join(tempDir.path, 'asistencia_test.db');
    await boot();
  });

  tearDown(() async {
    await AppBootstrap.disposeAll();
    Get.reset();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Hive, Preferencias, Sesión y Seguridad Local (PBKDF2)', () {
    test(
        '1-2-16. Inicialización de Hive, persistencia de preferencias y tema visual tras reinicio',
        () async {
      final hive = Get.find<HiveStorageProvider>();
      final theme = Get.find<ThemeService>();
      final service = Get.find<AttendanceService>();

      expect(hive.isInitialized, isTrue);
      expect(theme.isDarkMode.value, isFalse);

      await theme.setDarkMode(true);
      await service.setCacheTtlMinutes(15);
      await service.setLastAttendanceFilter(AttendanceFilter.present);

      // Reinicio real cerrando Hive y SQLite
      await AppBootstrap.disposeAll();
      await boot();

      expect(Get.find<ThemeService>().isDarkMode.value, isTrue);
      expect(Get.find<AttendanceService>().getCacheTtlMinutes(), 15);
      expect(
        Get.find<AttendanceService>().getLastAttendanceFilter(),
        AttendanceFilter.present,
      );
    });

    test(
        '3-4-5. Inicio de sesión válido/inválido, persistencia de sesión y cierre sin borrar datos académicos',
        () async {
      final service = Get.find<AttendanceService>();

      // Contraseña inválida rechazada
      await expectLater(
        () => service.signIn(email: 'profesor@colegio.com', password: 'wrong'),
        throwsA(isA<AttendanceServiceException>()),
      );
      expect(service.isAuthenticated, isFalse);

      // Hash PBKDF2 en SQLite no es texto plano
      final dbUser = await Get.find<AcademicDatabaseProvider>()
          .getUserByEmail('profesor@colegio.com');
      expect(dbUser, isNotNull);
      expect(dbUser!.passwordHash.startsWith('pbkdf2_sha256\$'), isTrue);
      expect(dbUser.passwordHash.contains('123456'), isFalse);

      // Inicio de sesión válido y edición de perfil
      final session = await service.signIn(
        email: 'profesor@colegio.com',
        password: '123456',
      );
      expect(session.isAuthenticated, isTrue);
      await service.updateProfileName('Prof. Rafael Domínguez');

      // Reinicio real: conserva sesión y nombre editado
      await AppBootstrap.disposeAll();
      await boot();
      final restored = Get.find<AttendanceService>();
      expect(restored.isAuthenticated, isTrue);
      expect(restored.currentSession?.teacherName, 'Prof. Rafael Domínguez');

      // Cierre de sesión: limpia sesión pero conserva estudiantes e historial
      await restored.signOut();
      expect(restored.isAuthenticated, isFalse);
      expect(await restored.countStudents(), 5);
      expect(await restored.countAttendanceRecords(), greaterThanOrEqualTo(5));
    });
  });

  group('SQLite, Transacciones, Auditoría, Caché y CSV', () {
    test(
        '6-7-13-14. Creación de estudiantes, asistencia, transacciones, integridad y auditoría',
        () async {
      final service = Get.find<AttendanceService>();

      final created = await service.createStudent(
        name: 'Elena Navarro',
        enrollmentCode: 'MAT-006',
        group: '3C',
        isPresent: false,
      );
      expect(created.enrollmentCode, 'MAT-006');
      expect(await service.countStudents(), 6);

      // Cambiar asistencia de Ausente a Presente genera auditoría en transacción
      final record = await service.registerAttendance(
        studentId: created.id,
        isPresent: true,
      );
      expect(record.isPresent, isTrue);

      final audits = await service.getAuditHistory(studentId: created.id);
      expect(audits, isNotEmpty);
      expect(audits.first.previousStatus, 'ausente');
      expect(audits.first.newStatus, 'presente');

      // Integridad: estudiante inexistente falla sin corromper registros
      await expectLater(
        () => service.registerAttendance(studentId: '9999', isPresent: true),
        throwsA(isA<AttendanceServiceException>()),
      );
    });

    test(
        '11-12-17. Estrategia de caché Hive: invalidación, recuperación desde SQLite y conservación tras reinicio',
        () async {
      final service = Get.find<AttendanceService>();

      // Primera carga llena la caché desde SQLite
      await service.fetchStudents(forceRefresh: true);
      expect(service.getCacheStatus().isValid, isTrue);

      // Segunda carga lee desde caché Hive
      await service.fetchStudents(forceRefresh: false);
      expect(service.getCacheStatus().lastDataSource, contains('Caché Hive'));

      // Limpiar únicamente la caché no elimina estudiantes ni historial
      await service.clearCacheOnly();
      expect(service.getCacheStatus().isValid, isFalse);
      expect(await service.countStudents(), 5);

      // Recuperar nuevamente desde SQLite
      final recovered = await service.fetchStudents();
      expect(recovered.length, 5);
      expect(service.getCacheStatus().isValid, isTrue);

      // Modificar asistencia invalida y refresca caché inmediatamente
      await service.registerAttendance(studentId: '2', isPresent: true);

      // Reinicio completo conserva cambio en SQLite
      await AppBootstrap.disposeAll();
      await boot();
      final afterRestart =
          await Get.find<AttendanceService>().getStudentDetail('2');
      expect(afterRestart.isPresent, isTrue);
    });

    test(
        '15. Exportación CSV genera encabezado, escapa campos y guarda archivo',
        () async {
      final service = Get.find<AttendanceService>();
      final csvService = Get.find<CsvExportService>();

      final history = await service.getAttendanceHistory();
      final result = await csvService.exportRecords(
        history,
        customDirectoryPath: tempDir.path,
      );

      expect(result.rowCount, history.length);
      expect(result.csvContent, contains(CsvExportService.csvHeader));
      expect(result.csvContent, contains('Ana García'));
      expect(result.savedFilePath, isNotNull);
      expect(await File(result.savedFilePath!).exists(), isTrue);
    });
  });

  group('Streams y Observables Reactivos', () {
    test(
        '8-9-10. Emisión de eventos por Streams, cancelación de suscripciones y actualización reactiva de estadísticas',
        () async {
      final service = Get.find<AttendanceService>();
      final dashboard = Get.put(DashboardController(service: service));
      await dashboard.loadDashboard(forceRefresh: true);

      final receivedEvents = <AttendanceChangeEvent>[];
      final StreamSubscription<AttendanceChangeEvent> sub =
          service.eventBus.attendanceChangesStream.listen(receivedEvents.add);

      final initialPresent = dashboard.presentStudents.value;
      await service.registerAttendance(studentId: '2', isPresent: true);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(receivedEvents.length, 1);
      expect(receivedEvents.first.studentId, '2');
      expect(dashboard.presentStudents.value, initialPresent + 1);

      // Cancelar suscripción detiene la recepción de eventos posteriores
      await sub.cancel();
      await service.registerAttendance(studentId: '2', isPresent: false);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(receivedEvents.length, 1);

      Get.delete<DashboardController>();
    });
  });
}
