import 'package:flutter/material.dart';
import '../services/api_service.dart';

class JugadorFormScreen extends StatefulWidget {
  final Map<String, dynamic>? jugador;

  const JugadorFormScreen({super.key, this.jugador});

  @override
  State<JugadorFormScreen> createState() => _JugadorFormScreenState();
}

class _JugadorFormScreenState extends State<JugadorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _edadCtrl = TextEditingController();
  final _posicionCtrl = TextEditingController();
  final _pesoCtrl = TextEditingController();
  final _tallaCtrl = TextEditingController();

  bool _editando = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    if (widget.jugador != null) {
      _editando = true;
      _nombreCtrl.text = widget.jugador!['nombre'] as String? ?? '';
      final edad = widget.jugador!['edad'];
      if (edad != null) _edadCtrl.text = edad.toString();
      _posicionCtrl.text = widget.jugador!['posicion'] as String? ?? '';
      final peso = widget.jugador!['peso'];
      if (peso != null) _pesoCtrl.text = peso.toString();
      final talla = widget.jugador!['talla'];
      if (talla != null) _tallaCtrl.text = talla.toString();
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _edadCtrl.dispose();
    _posicionCtrl.dispose();
    _pesoCtrl.dispose();
    _tallaCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final nombre = _nombreCtrl.text.trim();
      final edad = _edadCtrl.text.isEmpty ? null : int.tryParse(_edadCtrl.text);
      final posicion = _posicionCtrl.text.trim().isEmpty
          ? null
          : _posicionCtrl.text.trim();
      final peso =
          _pesoCtrl.text.isEmpty ? null : double.tryParse(_pesoCtrl.text);
      final talla =
          _tallaCtrl.text.isEmpty ? null : double.tryParse(_tallaCtrl.text);

      if (_editando) {
        await ApiService.actualizarJugador(
          id: widget.jugador!['id'] as int,
          nombre: nombre,
          edad: edad,
          posicion: posicion,
          peso: peso,
          talla: talla,
        );
      } else {
        await ApiService.crearJugador(
          nombre: nombre,
          edad: edad,
          posicion: posicion,
          peso: peso,
          talla: talla,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _editando ? 'Jugador actualizado' : 'Jugador creado',
          ),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar jugador' : 'Crear jugador'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Obligatorio';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _edadCtrl,
                decoration: const InputDecoration(
                  labelText: 'Edad (opcional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.numbers),
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  final n = int.tryParse(v);
                  if (n == null) return 'Debe ser un número';
                  if (n <= 0) return 'Debe ser positivo';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _posicionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Posición (opcional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.sports_soccer),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pesoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Peso kg (opcional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.monitor_weight),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  final n = double.tryParse(v);
                  if (n == null) return 'Debe ser un número';
                  if (n <= 0) return 'Debe ser positivo';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _tallaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Talla m (opcional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.height),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  final n = double.tryParse(v);
                  if (n == null) return 'Debe ser un número';
                  if (n <= 0) return 'Debe ser positivo';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _guardando ? null : _guardar,
                  child: _guardando
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _editando ? 'Actualizar' : 'Crear jugador',
                          style: const TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}