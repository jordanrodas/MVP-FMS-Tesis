import 'package:flutter/material.dart';
import '../services/auth_session.dart';
import 'fatiga_input_screen.dart';
import 'jugadores_screen.dart';

class ProfesorDashboardScreen extends StatelessWidget {
  const ProfesorDashboardScreen({super.key});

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
        title: const Text('FMS — Rol Profesor'),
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
            icon: Icons.people,
            titulo: 'Mis jugadores',
            descripcion: 'Ver lista de jugadores a cargo',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const JugadoresScreen(),
              ),
            ),
          ),
          _tarjeta(
            icon: Icons.fitness_center,
            titulo: 'Registrar métricas',
            descripcion: 'Ingresar métricas físicas de jugadores',
            onTap: () => _mostrarPendiente(context, 'Registrar métricas'),
          ),
          _tarjeta(
            icon: Icons.monitor_heart_outlined,
            titulo: 'Predecir fatiga',
            descripcion: 'Ejecutar estimación de fatiga deportiva',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const FatigaInputScreen(),
              ),
            ),
          ),
          _tarjeta(
            icon: Icons.history,
            titulo: 'Historial',
            descripcion: 'Consultar historial de predicciones',
            onTap: () => _mostrarPendiente(context, 'Historial'),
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
