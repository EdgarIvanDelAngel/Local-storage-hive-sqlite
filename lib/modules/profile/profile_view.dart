import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/date_utils_helper.dart';
import '../../services/theme_service.dart';
import 'profile_controller.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final TextEditingController _nameController = TextEditingController();
  bool _seededName = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveName(ProfileController controller) async {
    final ok = await controller.updateDisplayName(_nameController.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Nombre de perfil actualizado y guardado en SQLite y Hive.'
              : (controller.errorMessage.value ?? 'No se pudo actualizar.'),
        ),
        backgroundColor: ok ? Colors.green.shade700 : Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProfileController>();
    final themeService = Get.find<ThemeService>();

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil del Docente')),
      body: Obx(() {
        final user = controller.profile.value;
        if (user == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!_seededName) {
          _nameController.text = user.name;
          _seededName = true;
        }

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CircleAvatar(
                        radius: 40,
                        child: Icon(
                          Icons.person_pin,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${user.role} · Sesión activa',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.green.shade700),
                      ),
                      const Divider(height: 28),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del docente (editable)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.edit_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: controller.isSaving.value
                            ? null
                            : () => _saveName(controller),
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Guardar cambios del perfil'),
                      ),
                      const Divider(height: 28),
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.email_outlined),
                        title: const Text('Correo electrónico (solo sistema)'),
                        subtitle: Text(user.email),
                      ),
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.badge_outlined),
                        title: const Text('Rol asignado (solo sistema)'),
                        subtitle: Text(user.role),
                      ),
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Fecha de creación'),
                        subtitle: Text(
                            DateUtilsHelper.formatDateTime(user.createdAt)),
                      ),
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.access_time_outlined),
                        title: const Text('Último acceso'),
                        subtitle: Text(
                          user.lastAccessAt != null
                              ? DateUtilsHelper.formatDateTime(
                                  user.lastAccessAt!,
                                )
                              : 'Sesión actual',
                        ),
                      ),
                      Obx(
                        () => SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Modo oscuro (preferencia)'),
                          value: themeService.isDarkMode.value,
                          onChanged: controller.toggleDarkMode,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                        ),
                        onPressed: controller.logout,
                        icon: const Icon(Icons.logout),
                        label: const Text('Cerrar Sesión'),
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
