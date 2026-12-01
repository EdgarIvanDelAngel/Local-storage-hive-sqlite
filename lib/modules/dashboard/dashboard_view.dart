import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import '../../routes/app_routes.dart';
import '../../services/attendance_event_bus.dart';
import '../access/access_controller.dart';
import 'dashboard_controller.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  Future<void> _confirmBulk(
    BuildContext context,
    DashboardController controller, {
    required bool markPresent,
  }) async {
    final label = markPresent ? 'presentes' : 'ausentes';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirmar registro grupal'),
        content: Text('¿Deseas marcar a todos los estudiantes como $label?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.markAllStudents(isPresent: markPresent);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            markPresent
                ? 'Todos los estudiantes marcados como Presentes.'
                : 'Todos los estudiantes marcados como Ausentes.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accessController = Get.find<AccessController>();
    final controller = Get.find<DashboardController>();

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final session = accessController.session.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Panel de Asistencia', style: TextStyle(fontSize: 18)),
              Text(
                'Docente: ${session?.email ?? ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        }),
        actions: [
          IconButton(
            tooltip: 'Configuración y Caché',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              await Get.toNamed(AppRoutes.settings);
              controller.loadDashboard();
            },
          ),
          IconButton(
            tooltip: 'Información del Sistema',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Get.toNamed(AppRoutes.appInfo),
          ),
          IconButton(
            tooltip: 'Perfil del Docente',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Get.toNamed(AppRoutes.profile),
          ),
        ],
      ),
      body: Obx(() {
        final teacherName =
            accessController.session.value?.teacherName ?? 'Docente';

        return RefreshIndicator(
          onRefresh: () => controller.loadDashboard(forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withValues(alpha: 0.65),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                              child: Icon(
                                Icons.analytics_outlined,
                                color: Theme.of(context).colorScheme.onPrimary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    teacherName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(controller.statusSummaryText.value),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _MetricTile(
                          title: 'Total de Estudiantes',
                          value: '${controller.totalStudents.value}',
                          icon: Icons.groups_outlined,
                          color: Colors.indigo,
                        ),
                        _MetricTile(
                          title: 'Presentes Hoy',
                          value: '${controller.presentStudents.value}',
                          icon: Icons.check_circle_outline,
                          color: Colors.green.shade700,
                        ),
                        _MetricTile(
                          title: 'Ausentes Hoy',
                          value: '${controller.absentStudents.value}',
                          icon: Icons.cancel_outlined,
                          color: Colors.red.shade700,
                        ),
                        _MetricTile(
                          title: 'Porcentaje Asistencia',
                          value: controller.formattedPercentage.value,
                          icon: Icons.pie_chart_outline,
                          color: Colors.teal.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Distribución de Presentes y Ausentes',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  controller.formattedPercentage.value,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: controller.attendanceRatio.value,
                                minHeight: 12,
                                backgroundColor: Colors.red.shade100,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.green.shade600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Indicadores de almacenamiento (SQLite + Hive Caché)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Indicadores de Almacenamiento y Caché',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Chip(
                                  avatar: const Icon(Icons.storage, size: 16),
                                  label: Text(
                                    'Motor: ${controller.databaseEngine.value}',
                                  ),
                                ),
                                Chip(
                                  avatar: Icon(
                                    controller.cacheIsValid.value
                                        ? Icons.bolt
                                        : Icons.sync,
                                    size: 16,
                                  ),
                                  label: Text(
                                    controller.cacheIsValid.value
                                        ? 'Caché Hive: Activa'
                                        : 'Caché Hive: Invalidada',
                                  ),
                                ),
                                Chip(
                                  avatar: const Icon(Icons.history, size: 16),
                                  label: Text(
                                    'Registros: ${controller.totalAttendanceRecords.value}',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Última fuente: ${controller.lastDataSource.value}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // StreamBuilder en vivo conectado al Stream de cambios de asistencia
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.stream, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Eventos de Asistencia en Tiempo Real (Stream)',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            StreamBuilder<AttendanceChangeEvent>(
                              stream: controller.liveEventsStream,
                              builder: (context, snapshot) {
                                final event = snapshot.data ??
                                    (controller.recentStreamEvents.isNotEmpty
                                        ? controller.recentStreamEvents.first
                                        : null);
                                if (event == null) {
                                  return Text(
                                    'Sin modificaciones emitidas en esta sesión. Registra una asistencia para observar el Stream.',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  );
                                }
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                    event.isPresent
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    color: event.isPresent
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                  title: Text(event.summaryMessage),
                                  subtitle: Text(
                                    DateUtilsHelper.formatDateTime(
                                      event.timestamp,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Módulos y Acciones Rápidas',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => Get.toNamed(AppRoutes.students),
                          icon: const Icon(Icons.people_outline),
                          label: const Text('Estudiantes'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => Get.toNamed(AppRoutes.attendance),
                          icon: const Icon(Icons.fact_check_outlined),
                          label: const Text('Registro Grupal'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Get.toNamed(AppRoutes.history),
                          icon: const Icon(Icons.history),
                          label: const Text('Historial y CSV'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Get.toNamed(AppRoutes.settings),
                          icon: const Icon(Icons.tune),
                          label: const Text('Caché y Tema'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Get.toNamed(AppRoutes.appInfo),
                          icon: const Icon(Icons.info_outline),
                          label: const Text('Info de la App'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _confirmBulk(
                              context,
                              controller,
                              markPresent: true,
                            ),
                            icon:
                                const Icon(Icons.done_all, color: Colors.green),
                            label: const Text('Todos Presentes'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _confirmBulk(
                              context,
                              controller,
                              markPresent: false,
                            ),
                            icon: const Icon(Icons.remove_done,
                                color: Colors.red),
                            label: const Text('Todos Ausentes'),
                          ),
                        ),
                      ],
                    ),
                    if (controller.recordsByDate.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Resumen por Fecha',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              ...controller.recordsByDate.entries.take(5).map(
                                    (entry) => Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(entry.key),
                                          Text(
                                            '${entry.value} registro(s)',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
