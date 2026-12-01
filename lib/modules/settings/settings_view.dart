import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import 'settings_controller.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración y Caché')),
      body: Obx(() {
        final status = controller.cacheStatus.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Preferencias Visuales',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Tema oscuro'),
                      subtitle: const Text(
                        'Se guarda en Hive y se aplica automáticamente al reiniciar.',
                      ),
                      value: controller.isDarkMode.value,
                      onChanged: controller.setDarkMode,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Administración de Caché (Hive)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        (status?.isValid ?? false)
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        color: (status?.isValid ?? false)
                            ? Colors.green
                            : Colors.orange,
                      ),
                      title: const Text('Estado actual de la caché'),
                      subtitle: Text(
                        (status?.isValid ?? false)
                            ? 'Válida y sincronizada'
                            : 'Vacía o expirada (se recuperará desde SQLite)',
                      ),
                    ),
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.update),
                      title: const Text('Última actualización'),
                      subtitle: Text(
                        status?.lastUpdatedAt != null
                            ? DateUtilsHelper.formatDateTime(
                                status!.lastUpdatedAt!,
                              )
                            : 'Sin caché registrada',
                      ),
                    ),
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.storage_outlined),
                      title: const Text('Fuente principal'),
                      subtitle: Text(status?.databaseEngine ?? ''),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: controller.cacheTtlMinutes.value,
                      decoration: const InputDecoration(
                        labelText: 'Tiempo de expiración de caché (TTL)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('1 minuto')),
                        DropdownMenuItem(value: 5, child: Text('5 minutos')),
                        DropdownMenuItem(value: 15, child: Text('15 minutos')),
                        DropdownMenuItem(value: 60, child: Text('60 minutos')),
                      ],
                      onChanged: (val) {
                        if (val != null) controller.updateCacheTtl(val);
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: controller.isWorking.value
                                ? null
                                : () async {
                                    await controller.clearCacheOnly();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Caché limpiada sin eliminar estudiantes ni historial en SQLite.',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.cleaning_services_outlined),
                            label: const Text('Limpiar caché'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: controller.isWorking.value
                                ? null
                                : () async {
                                    await controller.reloadFromSqlite();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Datos recuperados desde SQLite y caché actualizada.',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Recuperar SQLite'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
