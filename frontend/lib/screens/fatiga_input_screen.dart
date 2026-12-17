import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'fatiga_resultado_screen.dart';

class FatigaInputScreen extends StatefulWidget {
  const FatigaInputScreen({super.key});

  @override
  State<FatigaInputScreen> createState() => _FatigaInputScreenState();
}

class _FatigaInputScreenState extends State<FatigaInputScreen> {
  bool _loading = false;
  String? _error;

  final Map<String, dynamic> _payload = {
    'parte': 1,
    'tipo_f11': 1,
    'tipo_fsala': 0,
    'tipo_entreno': 1,
    'dist_total_1': 2500.0,
    'correr_alta_vel_1': 400.0,
    'dist_alta_int_1': 600.0,
    'dist_por_min_1': 85.0,
    'segmento_1': 15,
    'dist_total_2': 2300.0,
    'correr_alta_vel_2': 350.0,
    'dist_alta_int_2': 550.0,
    'dist_por_min_2': 80.0,
    'segmento_2': 15,
    'dist_total_3': 2000.0,
    'correr_alta_vel_3': 300.0,
    'dist_alta_int_3': 500.0,
    'dist_por_min_3': 75.0,
    'segmento_3': 15,
    'subsegmento': 1,
    'tiempo_restante': 10,
    'impactos': 25,
    'velocidad_max': 28.5,
    'num_sprints': 8,
    'dist_sprint': 180.0,
    'aceleraciones': 35,
    'desaceleraciones': 30,
    'calorias': 450.0,
    'hsr_por_min': 12.5,
    'hid_por_min': 8.3,
    'dist_sprint_por_min': 6.2,
    'step_balance_l': 50.2,
    'step_balance_r': 49.8,
  };

  Future<void> _predecir() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final resultado = await ApiService.predecirFatiga(_payload);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FatigaResultadoScreen(resultado: resultado),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error: ${e.toString().replaceFirst('Exception: ', '')}';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estimación de fatiga'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Se enviarán métricas físicas de prueba al backend '
              'para estimar el nivel de fatiga.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              '33 variables: distancias, impactos, velocidad, sprints, '
              'aceleraciones, balance de paso y más.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const Spacer(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _loading ? null : _predecir,
                child: _loading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Predecir fatiga',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
