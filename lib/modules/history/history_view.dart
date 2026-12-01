import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import 'history_controller.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  Future<void> _handleExportCsv(
    BuildContext context,
    HistoryController controller,
  ) async {
    final result = await controller.exportCsv();
    await Clipboard.setData(ClipboardData(text: result.csvContent));
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Exportación CSV generada'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Archivo: ${result.fileName}'),
              Text('Registros exportados: ${result.rowCount}'),
              if (result.savedFilePath != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Guardado en:\n${result.savedFilePath}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
              const SizedBox(height: 8),
              const Text(
                'El contenido CSV también fue copiado al portapapeles.',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  result.csvContent,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HistoryController>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Historial y Auditoría'),
          actions: [
            IconButton(
              tooltip: 'Exportar CSV',
              icon: const Icon(Icons.download_outlined),
              onPressed: () => _handleExportCsv(context, controller),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.history), text: 'Asistencias'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Auditoría'),
            ],
          ),
        ),
        body: Column(
          children: [
            Obx(
              () => Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<String?>(
                        isExpanded: true,
                        initialValue: controller.selectedStudentId.value,
                        decoration: const InputDecoration(
                          labelText: 'Filtrar por estudiante',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todos los estudiantes'),
                          ),
                          ...controller.students.map(
                            (s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child:
                                  Text(s.name, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: controller.filterByStudent,
                      ),
                    ),
                    SizedBox(
                      width: 170,
                      child: DropdownButtonFormField<String?>(
                        isExpanded: true,
                        initialValue: controller.selectedDate.value,
                        decoration: const InputDecoration(
                          labelText: 'Filtrar por fecha',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todas las fechas'),
                          ),
                          ...controller.availableDates.map(
                            (d) => DropdownMenuItem<String?>(
                              value: d,
                              child: Text(d),
                            ),
                          ),
                        ],
                        onChanged: controller.filterByDate,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _handleExportCsv(context, controller),
                      icon: const Icon(Icons.table_view_outlined, size: 18),
                      label: const Text('Exportar CSV'),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (controller.records.isEmpty) {
                      return const Center(
                        child: Text(
                            'No hay registros para los filtros aplicados.'),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: controller.records.length,
                      itemBuilder: (_, index) {
                        final rec = controller.records[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(
                              rec.isPresent ? Icons.check_circle : Icons.cancel,
                              color: rec.isPresent ? Colors.green : Colors.red,
                            ),
                            title: Text(
                              '${rec.studentName} (${rec.enrollmentCode})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Fecha: ${rec.date} · Actualizado: ${DateUtilsHelper.formatDateTime(rec.updatedAt)}',
                            ),
                            trailing: Chip(label: Text(rec.status.label)),
                          ),
                        );
                      },
                    );
                  }),
                  Obx(() {
                    if (controller.auditEntries.isEmpty) {
                      return const Center(
                        child: Text(
                          'Aún no se registran modificaciones en auditoría.',
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: controller.auditEntries.length,
                      itemBuilder: (_, index) {
                        final audit = controller.auditEntries[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: const Icon(Icons.track_changes_outlined),
                            title: Text(
                              '${audit.studentName} (${audit.date})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Anterior: ${audit.previousStatus} → Nuevo: ${audit.newStatus}\n'
                              'Modificado: ${DateUtilsHelper.formatDateTime(audit.modifiedAt)}',
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
