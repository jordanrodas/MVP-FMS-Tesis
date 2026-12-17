import 'package:flutter/material.dart';
import '../services/auth_session.dart';
import 'admin_usuarios_screen.dart';
import 'fatiga_input_screen.dart';
import 'jugadores_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  void _cerrarSesion(BuildContext context) {
    AuthSession.cerrarSesion();
    Navigator.pushReplacementNamed(context, '/login');
  }

  void _mostrarPendiente(BuildContext context, String modulo) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$modulo — Módulo pendiente')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final username = AuthSession.obtenerUsername() ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('FMS — Rol Admin'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Text(
                username,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () => _cerrarSesion(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _tarjeta(
            icon: Icons.group,
            titulo: 'Gestionar usuarios',
            descripcion: 'Crear, editar y administrar usuarios del sistema',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AdminUsuariosScreen(),
              ),
            ),
          ),
          _tarjeta(
            icon: Icons.people,
            titulo: 'Gestionar jugadores',
            descripcion: 'Administrar perfiles de jugadores',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const JugadoresScreen(),
              ),
            ),
          ),
          _tarjeta(
            icon: Icons.monitor_heart_outlined,
            titulo: 'Predicción de fatiga',
            descripcion: 'Ejecutar estimación de fatiga deportiva',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const FatigaInputScreen(),
              ),
            ),
          ),
          _tarjeta(
            icon: Icons.model_training,
            titulo: 'Modelo',
            descripcion: 'Información y estado del modelo de fatiga',
            onTap: () => _mostrarPendiente(context, 'Modelo'),
          ),
        ],
      ),
    );
  }

  Widget _tarjeta({
    required IconData icon,
    required String titulo,
    required String descripcion,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(descripcion, style: const TextStyle(fontSize: 13)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
