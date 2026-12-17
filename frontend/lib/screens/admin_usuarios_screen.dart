import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'admin_usuario_form_screen.dart';

class AdminUsuariosScreen extends StatefulWidget {
  const AdminUsuariosScreen({super.key});

  @override
  State<AdminUsuariosScreen> createState() => _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends State<AdminUsuariosScreen> {
  List<dynamic> _usuarios = [];
  bool _loading = true;
  String? _error;
  String _filtroRol = 'todos';

  final _roles = ['todos', 'admin', 'profesor', 'jugador'];

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  Future<void> _cargarUsuarios() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rol = _filtroRol == 'todos' ? null : _filtroRol;
      _usuarios = await ApiService.listarUsuarios(rol: rol);
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleEstado(Map<String, dynamic> usuario) async {
    final id = usuario['id'] as int;
    final activo = usuario['activo'] == 1;
    try {
      await ApiService.cambiarEstadoUsuario(id: id, activo: !activo);
      _cargarUsuarios();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _cambiarPassword(Map<String, dynamic> usuario) async {
    final id = usuario['id'] as int;
    final username = usuario['username'] ?? '';
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cambiar contraseña: $username'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Nueva contraseña',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Obligatorio';
              if (v.length < 4) return 'Mínimo 4 caracteres';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, ctrl.text);
              }
            },
            child: const Text('Cambiar'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    try {
      await ApiService.cambiarPasswordUsuario(id: id, nuevaPassword: result);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contraseña actualizada')),
      );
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
        builder: (_) => const AdminUsuarioFormScreen(),
      ),
    );
    if (result == true) _cargarUsuarios();
  }

  Future<void> _navegarAEditar(Map<String, dynamic> usuario) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AdminUsuarioFormScreen(usuario: usuario),
      ),
    );
    if (result == true) _cargarUsuarios();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de usuarios'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navegarACrear,
        child: const Icon(Icons.person_add),
      ),
      body: Column(
        children: [
          _buildFiltro(),
          Expanded(child: _buildLista()),
        ],
      ),
    );
  }

  Widget _buildFiltro() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Text('Filtrar por rol: '),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: _filtroRol,
            items: _roles
                .map((r) => DropdownMenuItem(
                      value: r,
                      child: Text(r == 'todos' ? 'Todos' : r),
                    ))
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              setState(() => _filtroRol = v);
              _cargarUsuarios();
            },
          ),
          const Spacer(),
          if (_loading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }

  Widget _buildLista() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Colors.red)),
      );
    }
    if (_usuarios.isEmpty) {
      return const Center(
        child: Text('No hay usuarios', style: TextStyle(color: Colors.grey)),
      );
    }
    return RefreshIndicator(
      onRefresh: _cargarUsuarios,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _usuarios.length,
        itemBuilder: (context, index) {
          final u = _usuarios[index];
          return _buildCard(u);
        },
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> u) {
    final username = u['username'] ?? '';
    final rol = u['rol'] ?? '';
    final activo = u['activo'] == 1;
    final jugadorId = u['jugador_id'];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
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
                    username,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _colorRol(rol),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    rol,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (jugadorId != null) ...[
              const SizedBox(height: 4),
              Text(
                'Jugador ID: $jugadorId',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  height: 32,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Editar', style: TextStyle(fontSize: 12)),
                    onPressed: () => _navegarAEditar(u),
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
                    onPressed: () => _toggleEstado(u),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 32,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.lock, size: 16),
                    label: const Text('Password', style: TextStyle(fontSize: 12)),
                    onPressed: () => _cambiarPassword(u),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _colorRol(String rol) {
    switch (rol) {
      case 'admin':
        return Colors.teal;
      case 'profesor':
        return Colors.blue;
      case 'jugador':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }
}
