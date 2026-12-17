import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'jugador_form_screen.dart';

class JugadoresScreen extends StatefulWidget {
  const JugadoresScreen({super.key});

  @override
  State<JugadoresScreen> createState() => _JugadoresScreenState();
}

class _JugadoresScreenState extends State<JugadoresScreen> {
  List<dynamic> _jugadores = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarJugadores();
  }

  Future<void> _cargarJugadores() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _jugadores = await ApiService.listarJugadores();
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleEstado(Map<String, dynamic> jugador) async {
    final id = jugador['id'] as int;
    final activo = jugador['activo'] == 1;
    try {
      await ApiService.cambiarEstadoJugador(id: id, activo: !activo);
      _cargarJugadores();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _navegarACrear() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const JugadorFormScreen(),
      ),
    );
    if (result == true) _cargarJugadores();
  }

  Future<void> _navegarAEditar(Map<String, dynamic> jugador) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JugadorFormScreen(jugador: jugador),
      ),
    );
    if (result == true) _cargarJugadores();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Jugadores deportivos'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navegarACrear,
        child: const Icon(Icons.person_add),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Colors.red)),
      );
    }
    if (_jugadores.isEmpty) {
      return const Center(
        child: Text(
          'No hay jugadores registrados',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargarJugadores,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _jugadores.length,
        itemBuilder: (context, index) {
          return _buildCard(_jugadores[index] as Map<String, dynamic>);
        },
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> j) {
    final id = j['id'] as int;
    final nombre = j['nombre'] as String? ?? '';
    final edad = j['edad'] as int?;
    final posicion = j['posicion'] as String?;
    final peso = j['peso'];
    final talla = j['talla'];
    final activo = j['activo'] == 1;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  activo ? Icons.check_circle : Icons.cancel,
                  color: activo ? Colors.green : Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'ID: $id',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (edad != null) ...[
              const SizedBox(height: 2),
              Text('Edad: $edad años', style: const TextStyle(fontSize: 14)),
            ],
            if (posicion != null && posicion.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('Posición: $posicion', style: const TextStyle(fontSize: 14)),
            ],
            if (peso != null) ...[
              const SizedBox(height: 2),
              Text('Peso: $peso kg', style: const TextStyle(fontSize: 14)),
            ],
            if (talla != null) ...[
              const SizedBox(height: 2),
              Text('Talla: $talla m', style: const TextStyle(fontSize: 14)),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  height: 32,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Editar', style: TextStyle(fontSize: 12)),
                    onPressed: () => _navegarAEditar(j),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 32,
                  child: OutlinedButton.icon(
                    icon: Icon(
                      activo ? Icons.block : Icons.check,
                      size: 16,
                    ),
                    label: Text(
                      activo ? 'Desactivar' : 'Activar',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _toggleEstado(j),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}