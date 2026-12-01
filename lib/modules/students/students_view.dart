import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/student.dart';
import '../../routes/app_routes.dart';
import '../../services/attendance_service.dart';
import '../access/access_controller.dart';
import 'students_controller.dart';

class StudentsView extends StatefulWidget {
  const StudentsView({super.key});

  @override
  State<StudentsView> createState() => _StudentsViewState();
}

class _StudentsViewState extends State<StudentsView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateStudentDialog(
    BuildContext context,
    StudentsController controller,
  ) async {
    final nameCtrl = TextEditingController();
    final matCtrl = TextEditingController();
    final groupCtrl = TextEditingController(text: '3A');
    String? errorMsg;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Registrar Estudiante'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (errorMsg != null) ...[
                  Text(errorMsg!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: matCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Matrícula (ej. MAT-006)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: groupCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Grupo (ej. 3A)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await controller.addStudent(
                    name: nameCtrl.text,
                    enrollmentCode: matCtrl.text,
                    group: groupCtrl.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                } on AttendanceServiceException catch (e) {
                  setDialogState(() => errorMsg = e.message);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    matCtrl.dispose();
    groupCtrl.dispose();

    if (created == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Estudiante guardado en SQLite.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<StudentsController>();
    final accessController = Get.find<AccessController>();

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final email = accessController.session.value?.email ?? '';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Control de Asistencia',
                  style: TextStyle(fontSize: 18)),
              Text(
                'Docente: $email',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        }),
        actions: [
          IconButton(
            tooltip: 'Registrar nuevo estudiante',
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onPressed: () => _openCreateStudentDialog(context, controller),
          ),
          IconButton(
            tooltip: 'Simular Error de Carga',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () => controller.fetchStudents(forceError: true),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 14),
                Text('Sincronizando lista...'),
              ],
            ),
          );
        }

        if (controller.hasError.value) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 60, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(
                    controller.errorTitle.value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(controller.errorMessage.value,
                      textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () =>
                        controller.fetchStudents(forceRefresh: true),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        final filtered = controller.filteredStudents;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: controller.setSearchQuery,
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre, matrícula o ID...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: controller.searchQuery.value.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                controller.setSearchQuery('');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ...AttendanceFilter.values.map(
                        (filter) => ChoiceChip(
                          label: Text(filter.label),
                          selected: controller.selectedFilter.value == filter,
                          onSelected: (_) =>
                              controller.setAttendanceFilter(filter),
                        ),
                      ),
                      Text(
                        'Mostrando ${filtered.length} de ${controller.students.length}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_off, size: 54),
                          const SizedBox(height: 10),
                          const Text(
                            'No se encontraron coincidencias',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              controller.clearFilters();
                            },
                            child: const Text('Restablecer filtros'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final student = filtered[index];
                        final isPresent = student.isPresent;

                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isPresent
                                  ? Colors.green.shade100
                                  : Colors.red.shade100,
                              child: Icon(
                                isPresent ? Icons.check : Icons.close,
                                color: isPresent
                                    ? Colors.green.shade800
                                    : Colors.red.shade800,
                              ),
                            ),
                            title: Text(
                              student.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${student.enrollmentCode} · ${student.group} · ${student.attendanceStateText}',
                            ),
                            trailing: ActionChip(
                              avatar: Icon(
                                isPresent ? Icons.check_circle : Icons.cancel,
                                size: 18,
                                color: isPresent ? Colors.green : Colors.red,
                              ),
                              label: Text(student.attendanceLabel),
                              onPressed: () =>
                                  controller.toggleAttendance(student.id),
                            ),
                            onTap: () {
                              controller.selectStudent(student.id);
                              Get.toNamed(
                                AppRoutes.studentDetail,
                                arguments: student.id,
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }
}
