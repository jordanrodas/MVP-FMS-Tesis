import 'package:flutter/material.dart';
import '../services/api_service.dart';

class FatigaHistorialScreen extends StatefulWidget {
  const FatigaHistorialScreen({super.key});

  @override
  State<FatigaHistorialScreen> createState() => _FatigaHistorialScreenState();
}

class _FatigaHistorialScreenState extends State<FatigaHistorialScreen> {
  late Future<List<Map<String, dynamic>>> _historial;

  @override
  void initState() {
    super.initState();
    _historial = ApiService.obtenerHistorialFatiga();
  }

  Color _nivelColor(String nivel) {
    switch (nivel) {
      case 'bajo':
        return Colors.green;
      case 'moderado':
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  String _formatoFecha(String? fecha) {
    if (fecha == null) return '—';
    return fecha.substring(0, 16).replaceAll('T', ' ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de fatiga'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historial,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error: ${snapshot.error.toString().replaceFirst('Exception: ', '')}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          }
          final data = snapshot.data ?? [];
          if (data.isEmpty) {
            return const Center(
              child: Text(
                'No hay predicciones registradas.\n'
                'Envía una predicción con jugador_id para ver el historial.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: data.length,
            itemBuilder: (context, index) {
              final p = data[index];
              final nivel = (p['nivel_fatiga'] ?? '').toString();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Jugador: ${p['jugador_nombre'] ?? p['jugador_id']}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          Text(
                            _formatoFecha(p['fecha']),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _indicador('DSL', p['dsl_estimado']?.toStringAsFixed(1) ?? '—'),
                          const SizedBox(width: 24),
                          _indicador('Nivel', nivel),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p['recomendacion'] ?? '',
                        style: const TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      Text(
                        'Modelo: ${p['modelo_version'] ?? '—'}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _indicador(String label, String valor) {
    final Color? color = label == 'Nivel' ? _nivelColor(valor) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          valor,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
