import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/profesor_dashboard_screen.dart';
import 'screens/jugador_dashboard_screen.dart';

void main() {
  runApp(const FatigueApp());
}

class FatigueApp extends StatelessWidget {
  const FatigueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FatigueMetricSoccer (FMS)',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      initialRoute: '/login',
      routes: {
        '/login': (_) => const LoginScreen(),
        '/admin-dashboard': (_) => const AdminDashboardScreen(),
        '/profesor-dashboard': (_) => const ProfesorDashboardScreen(),
        '/jugador-dashboard': (_) => const JugadorDashboardScreen(),
      },
    );
  }
}
