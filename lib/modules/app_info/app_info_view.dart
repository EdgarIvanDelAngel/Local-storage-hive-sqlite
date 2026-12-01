import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import 'app_info_controller.dart';

class AppInfoView extends StatelessWidget {
  const AppInfoView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppInfoController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Información del Sistema'),
        actions: [
          IconButton(
            tooltip: 'Actualizar información',
            icon: const Icon(Icons.refresh),
            onPressed: controller.loadInfo,
          ),
        ],
      ),
      body: Obx(() {
        final info = controller.snapshot.value;
        if (controller.isLoading.value || info == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.apps_outlined),
                    title: const Text('Nombre de la aplicación'),
                    subtitle: Text(info.appName),
                  ),
                  ListTile(
                    leading: const Icon(Icons.tag),
                    title: const Text('Versión y compilación'),
                    subtitle: Text(
                      'v${info.version} (Build ${info.buildNumber})',
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.devices_outlined),
                    title: const Text('Plataforma'),
                    subtitle: Text(info.platform),
                  ),
                  ListTile(
                    leading: const Icon(Icons.login),
                    title: const Text('Inicio de la sesión actual'),
                    subtitle: Text(
                      info.sessionStartedAt != null
                          ? DateUtilsHelper.formatDateTime(
                              info.sessionStartedAt!,
                            )
                          : 'Sin sesión activa',
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.storage_outlined),
                    title: const Text('Estado de almacenamiento'),
                    subtitle: Text('Activo · ${info.databaseEngine}'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.bolt_outlined),
                    title: const Text('Estado de caché (Hive)'),
                    subtitle: Text(
                      info.cacheIsValid
                          ? 'Válida (TTL: ${info.cacheTtlMinutes} min) · '
                              'Última actualización: ${info.cacheUpdatedAt != null ? DateUtilsHelper.formatDateTime(info.cacheUpdatedAt!) : 'N/A'}'
                          : 'Sin caché activa (TTL: ${info.cacheTtlMinutes} min)',
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.people_outline),
                    title: const Text('Estudiantes registrados'),
                    subtitle: Text('${info.totalStudents}'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.fact_check_outlined),
                    title: const Text('Registros de asistencia'),
                    subtitle: Text('${info.totalAttendanceRecords}'),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}
