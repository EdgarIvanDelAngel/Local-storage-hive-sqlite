import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import 'access_controller.dart';

class AccessView extends StatefulWidget {
  const AccessView({super.key});

  @override
  State<AccessView> createState() => _AccessViewState();
}

class _AccessViewState extends State<AccessView> {
  final _emailController = TextEditingController(text: 'profesor@colegio.com');
  final _passwordController = TextEditingController(text: '123456');

  Future<void> _handleLogin(AccessController controller) async {
    final success = await controller.login(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (!success) {
      final msg = controller.errorMessage.value ??
          'Credenciales inválidas. Verifica correo y contraseña.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.orange.shade800),
      );
      return;
    }

    Get.offAllNamed(AppRoutes.dashboard);
  }

  void _fillDemoCredentials(String email, String password) {
    _emailController.text = email;
    _passwordController.text = password;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AccessController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ingreso al Sistema'),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.school,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Portal Docente',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Inicio de sesión local persistente con Hive y SQLite',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  onSubmitted: (_) => _handleLogin(controller),
                ),
                const SizedBox(height: 18),
                Obx(
                  () => controller.isLoading.value
                      ? const CircularProgressIndicator()
                      : SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton(
                            onPressed: () => _handleLogin(controller),
                            child: const Text('Iniciar Sesión'),
                          ),
                        ),
                ),
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Usuarios de demostración',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.person_outline, size: 18),
                      label: const Text('Docente (profesor@colegio.com)'),
                      onPressed: () => _fillDemoCredentials(
                          'profesor@colegio.com', '123456'),
                    ),
                    ActionChip(
                      avatar:
                          const Icon(Icons.verified_user_outlined, size: 18),
                      label:
                          const Text('Coordinador (coordinador@colegio.com)'),
                      onPressed: () => _fillDemoCredentials(
                        'coordinador@colegio.com',
                        'admin123',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
