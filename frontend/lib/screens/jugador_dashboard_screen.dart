import 'package:flutter/material.dart';
import '../services/auth_session.dart';

class JugadorDashboardScreen extends StatelessWidget {
  const JugadorDashboardScreen({super.key});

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
        title: const Text('FMS — Rol Jugador'),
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
            icon: Icons.person,
            titulo: 'Mi perfil',
            descripcion: 'Ver información de mi perfil',
            onTap: () => _mostrarPendiente(context, 'Mi perfil'),
          ),
          _tarjeta(
            icon: Icons.history,
            titulo: 'Mi historial',
            descripcion: 'Consultar mis predicciones anteriores',
            onTap: () => _mostrarPendiente(context, 'Mi historial'),
          ),
          _tarjeta(
            icon: Icons.assessment,
            titulo: 'Mis resultados',
            descripcion: 'Ver resultados de fatiga registrados',
            onTap: () => _mostrarPendiente(context, 'Mis resultados'),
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
