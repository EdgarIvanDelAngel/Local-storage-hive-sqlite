import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'students_controller.dart';

class StudentDetailView extends StatelessWidget {
  const StudentDetailView({super.key});

  String _resolveId(StudentsController controller) {
    final arg = Get.arguments;
    if (arg is String && arg.trim().isNotEmpty) return arg.trim();
    return controller.selectedStudentId.value ??
        (controller.students.isNotEmpty ? controller.students.first.id : '1');
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<StudentsController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del Alumno')),
      body: Obx(() {
        final student = controller.findLocalStudent(_resolveId(controller));
        if (student == null) {
          return const Center(child: Text('Estudiante no encontrado.'));
        }
        final isPresent = student.isPresent;

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: isPresent
                            ? Colors.green.shade100
                            : Colors.red.shade100,
                        child: Icon(
                          Icons.person,
                          size: 52,
                          color: isPresent
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        student.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(student.formattedEnrollmentId),
                      Text('Grupo: ${student.group}'),
                      const Divider(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            student.attendanceLabel,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isPresent
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                            ),
                          ),
                          Switch(
                            value: isPresent,
                            onChanged: (val) =>
                                controller.updateAttendance(student.id, val),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              controller.toggleAttendance(student.id),
                          icon: const Icon(Icons.swap_horiz),
                          label: const Text('Alternar Asistencia'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Get.back(result: isPresent),
                          child: const Text('Guardar y Volver'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
