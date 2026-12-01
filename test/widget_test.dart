import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:pantallas_navegacion/main.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  Future<void> settleAsync(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  setUp(() async {
    Get.testMode = true;
    Get.reset();
    tempDir = await Directory.systemTemp.createTemp('asistencia_widget_test_');
    final hivePath = p.join(tempDir.path, 'hive');
    await Directory(hivePath).create(recursive: true);
    await AppBootstrap.initialize(
      useFlutterHiveInit: false,
      customHivePath: hivePath,
      loginDelay: Duration.zero,
      simulatedErrorDelay: Duration.zero,
      forceWebProvider: true,
    );
  });

  tearDown(() async {
    Get.reset();
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  testWidgets(
    'Flujo modular UI: AuthMiddleware -> Login -> Dashboard (Stream) -> Estudiantes -> Historial -> Configuración -> Info App -> Perfil',
    timeout: const Timeout(Duration(seconds: 30)),
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const AttendanceApp(initialRoute: AppRoutes.dashboard),
      );
      await tester.pumpAndSettle();

      // Sin sesión activa, AuthMiddleware redirige a /login
      expect(find.text('Ingreso al Sistema'), findsOneWidget);

      // Iniciar sesión con usuario demo precargado
      await tester.ensureVisible(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Iniciar Sesión'));
      await settleAsync(tester);

      // Dashboard avanzado visible con estadísticas e indicadores de almacenamiento
      expect(find.text('Panel de Asistencia'), findsOneWidget);
      expect(
        find.text('Eventos de Asistencia en Tiempo Real (Stream)'),
        findsOneWidget,
      );

      // Navegar a Estudiantes y marcar presente a Carlos López
      await tester.ensureVisible(find.text('Estudiantes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Estudiantes'));
      await settleAsync(tester);

      expect(find.text('Control de Asistencia'), findsOneWidget);
      expect(find.text('Carlos López'), findsOneWidget);

      // Navegar a Historial y Auditoría
      Get.toNamed(AppRoutes.history);
      await settleAsync(tester);
      expect(find.text('Historial y Auditoría'), findsOneWidget);

      // Navegar a Configuración y Caché
      Get.toNamed(AppRoutes.settings);
      await settleAsync(tester);
      expect(find.text('Configuración y Caché'), findsOneWidget);

      // Navegar a Información del Sistema
      Get.toNamed(AppRoutes.appInfo);
      await settleAsync(tester);
      expect(find.text('Información del Sistema'), findsOneWidget);

      // Navegar a Perfil y cerrar sesión
      Get.toNamed(AppRoutes.profile);
      await settleAsync(tester);
      expect(find.text('Perfil del Docente'), findsOneWidget);

      await tester.ensureVisible(find.text('Cerrar Sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cerrar Sesión'));
      await settleAsync(tester);
      expect(find.text('Ingreso al Sistema'), findsOneWidget);
    },
  );
}
