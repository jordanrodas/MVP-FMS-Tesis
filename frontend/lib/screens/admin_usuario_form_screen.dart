import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AdminUsuarioFormScreen extends StatefulWidget {
  final Map<String, dynamic>? usuario;

  const AdminUsuarioFormScreen({super.key, this.usuario});

  @override
  State<AdminUsuarioFormScreen> createState() => _AdminUsuarioFormScreenState();
}

class _AdminUsuarioFormScreenState extends State<AdminUsuarioFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _jugadorIdCtrl = TextEditingController();

  String _rol = 'profesor';
  bool _editando = false;
  bool _guardando = false;

  final _roles = ['admin', 'profesor', 'jugador'];

  @override
  void initState() {
    super.initState();
    if (widget.usuario != null) {
      _editando = true;
      _usernameCtrl.text = widget.usuario!['username'] ?? '';
      _rol = widget.usuario!['rol'] ?? 'profesor';
      final jid = widget.usuario!['jugador_id'];
      if (jid != null) _jugadorIdCtrl.text = jid.toString();
    }
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _jugadorIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final jugadorId = _jugadorIdCtrl.text.isEmpty
          ? null
          : int.tryParse(_jugadorIdCtrl.text);
      if (_editando) {
        await ApiService.actualizarUsuario(
          id: widget.usuario!['id'] as int,
          username: _usernameCtrl.text.trim(),
          rol: _rol,
          jugadorId: jugadorId,
        );
      } else {
        await ApiService.registrarUsuario(
          username: _usernameCtrl.text.trim(),
          password: _passwordCtrl.text,
          rol: _rol,
          jugadorId: jugadorId,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_editando ? 'Usuario actualizado' : 'Usuario creado'),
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
        title: Text(_editando ? 'Editar usuario' : 'Crear usuario'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _usernameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Username',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Obligatorio';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _rol,
                decoration: const InputDecoration(
                  labelText: 'Rol',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
                items: _roles
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text(r),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _rol = v);
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _jugadorIdCtrl,
                decoration: const InputDecoration(
                  labelText: 'Jugador ID (opcional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.tag),
                ),
                keyboardType: TextInputType.number,
              ),
              if (!_editando) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Obligatorio';
                    if (v.length < 4) return 'Mínimo 4 caracteres';
                    return null;
                  },
                ),
              ],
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
                          _editando ? 'Actualizar' : 'Crear usuario',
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
