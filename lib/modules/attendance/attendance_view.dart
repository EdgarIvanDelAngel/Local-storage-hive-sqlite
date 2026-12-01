import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import 'attendance_controller.dart';

class AttendanceView extends StatelessWidget {
  const AttendanceView({super.key});

  Future<void> _pickDate(
    BuildContext context,
    AttendanceModuleController controller,
  ) async {
    final current =
        DateTime.tryParse(controller.selectedDate.value) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      await controller.loadForDate(DateUtilsHelper.toDateKey(picked));
    }
  }

  Future<void> _confirmBulk(
    BuildContext context,
    AttendanceModuleController controller, {
    required bool markPresent,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar registro grupal'),
        content: Text(
          '¿Marcar a todos como ${markPresent ? 'Presentes' : 'Ausentes'} para ${controller.selectedDate.value}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await controller.markAll(isPresent: markPresent);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Registro grupal aplicado para ${controller.selectedDate.value}.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AttendanceModuleController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de Asistencia'),
        actions: [
          IconButton(
            tooltip: 'Cambiar fecha',
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: () => _pickDate(context, controller),
          ),
        ],
      ),
      body: Obx(() {
        final summary = controller.summary;
        return Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Fecha: ${controller.selectedDate.value}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Chip(
                            label: Text(
                              'Asistencia: ${summary.formattedPercentage}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _confirmBulk(
                                context,
                                controller,
                                markPresent: true,
                              ),
                              icon: const Icon(Icons.done_all),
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
                              icon: const Icon(Icons.remove_done),
                              label: const Text('Todos Ausentes'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: controller.isLoading.value
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        itemCount: controller.students.length,
                        itemBuilder: (_, index) {
                          final student = controller.students[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: SwitchListTile(
                              title: Text(student.name),
                              subtitle: Text(
                                '${student.enrollmentCode} · ${student.attendanceStateText}',
                              ),
                              value: student.isPresent,
                              onChanged: (val) => controller
                                  .setStudentAttendance(student.id, val),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
