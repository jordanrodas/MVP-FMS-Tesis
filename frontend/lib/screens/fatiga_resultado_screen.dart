import 'package:flutter/material.dart';

class FatigaResultadoScreen extends StatelessWidget {
  const FatigaResultadoScreen({super.key, required this.resultado});

  final Map<String, dynamic> resultado;

  String _valor(dynamic valor) {
    if (valor == null) return 'No disponible';
    if (valor is num) return valor.toStringAsFixed(2);
    return valor.toString();
  }

  @override
  Widget build(BuildContext context) {
    final dsl = _valor(resultado['dsl_estimado']);
    final nivel = _valor(resultado['nivel_fatiga']);
    final recomendacion = _valor(resultado['recomendacion']);
    final version = _valor(resultado['modelo_version']);

    final Color nivelColor;
    switch (nivel.toLowerCase()) {
      case 'bajo':
        nivelColor = Colors.green;
        break;
      case 'moderado':
        nivelColor = Colors.orange;
        break;
      case 'alto':
        nivelColor = Colors.red;
        break;
      default:
        nivelColor = Colors.grey;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resultado de fatiga'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _tarjeta('DSL estimado', dsl, Icons.speed, null),
            const SizedBox(height: 12),
            _tarjeta('Nivel de fatiga', nivel, Icons.monitor_heart_outlined,
                nivelColor),
            const SizedBox(height: 12),
            _tarjeta(
                'Recomendación técnica', recomendacion, Icons.lightbulb_outline,
                null),
            const SizedBox(height: 12),
            _tarjeta(
                'Versión del modelo', version, Icons.info_outline, null),
            const Spacer(),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Volver'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _tarjeta(String titulo, String valor, IconData icono, Color? color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(icono, color: color, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    valor,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
