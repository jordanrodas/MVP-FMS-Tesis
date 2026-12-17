import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'admin_usuario_form_screen.dart';

class AdminUsuariosScreen extends StatefulWidget {
  const AdminUsuariosScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AdminUsuariosScreen> createState() => _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends State<AdminUsuariosScreen> {
  final _searchCtrl = TextEditingController();
  List<dynamic> _usuarios = [];
  bool _loading = true;
  String? _error;
  String _filtroRol = 'todos';

  static const _roles = ['todos', 'admin', 'profesor', 'jugador'];

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
    final activo = usuario['activo'] == 1 || usuario['activo'] == true;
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
              prefixIcon: Icon(Icons.lock_outline_rounded),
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
    ctrl.dispose();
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

  List<Map<String, dynamic>> get _filtrados {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _usuarios
        .cast<Map<String, dynamic>>()
        .where((u) {
          if (q.isEmpty) return true;
          final username = (u['username']?.toString() ?? '').toLowerCase();
          final rol = (u['rol']?.toString() ?? '').toLowerCase();
          return username.contains(q) || rol.contains(q);
        })
        .toList();
  }

  Color _colorRol(String rol) {
    switch (rol) {
      case 'admin':
        return AppColors.primaryLime;
      case 'profesor':
        return AppColors.infoBlue;
      case 'jugador':
        return AppColors.fatigueModerate;
      default:
        return AppColors.fatigueUnknown;
    }
  }

  IconData _iconRol(String rol) {
    switch (rol) {
      case 'admin':
        return Icons.admin_panel_settings_outlined;
      case 'profesor':
        return Icons.sports_rounded;
      case 'jugador':
        return Icons.directions_run_rounded;
      default:
        return Icons.person_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (widget.embedded) return body;

    return Scaffold(
      appBar: const FmsAppBar(title: 'Gestión de usuarios'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navegarACrear,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nuevo usuario'),
      ),
      body: body,
    );
  }

  Widget _buildBody(BuildContext context) {
    return ResponsiveContentContainer(
      maxWidth: 900,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Buscar usuario...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Limpiar búsqueda',
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    if (widget.embedded) ...[
                      const SizedBox(width: AppSpacing.xs),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: _navegarACrear,
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: const Text('Nuevo'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final r in _roles)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: ChoiceChip(
                            label: Text(
                              r == 'todos'
                                  ? 'Todos'
                                  : '${r[0].toUpperCase()}${r.substring(1)}',
                            ),
                            selected: _filtroRol == r,
                            onSelected: (_) {
                              setState(() => _filtroRol = r);
                              _cargarUsuarios();
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildLista()),
        ],
      ),
    );
  }

  Widget _buildLista() {
    if (_loading) {
      return const FmsLoadingView(message: 'Cargando usuarios...');
    }
    if (_error != null) {
      return FmsErrorView(message: _error!, onRetry: _cargarUsuarios);
    }
    final items = _filtrados;
    if (_usuarios.isEmpty) {
      return FmsEmptyView(
        icon: Icons.manage_accounts_outlined,
        title: 'No hay usuarios',
        description: 'Crea un nuevo usuario para otorgar acceso al sistema.',
        action: ElevatedButton.icon(
          onPressed: _navegarACrear,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Crear usuario'),
        ),
      );
    }
    if (items.isEmpty) {
      return const FmsEmptyView(
        icon: Icons.search_off_rounded,
        title: 'Sin coincidencias',
        description: 'Ajusta el texto de búsqueda o el filtro de rol.',
      );
    }

    return RefreshIndicator(
      onRefresh: _cargarUsuarios,
      color: AppColors.primaryLime,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          96,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _buildCard(items[index]),
          );
        },
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> u) {
    final username = (u['username'] ?? '').toString();
    final rol = (u['rol'] ?? '').toString();
    final activo = u['activo'] == 1 || u['activo'] == true;
    final jugadorId = u['jugador_id'];
    final roleColor = _colorRol(rol);
    final statusColor = activo ? AppColors.fatigueLow : AppColors.fatigueHigh;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: roleColor.withValues(alpha: 0.14),
                  child: Icon(_iconRol(rol), color: roleColor, size: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        jugadorId != null
                            ? 'Jugador vinculado: ID $jugadorId'
                            : 'Sin jugador vinculado',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.16),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        border: Border.all(
                          color: roleColor.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        rol,
                        style: TextStyle(
                          color: roleColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          activo ? Icons.check_circle : Icons.cancel,
                          size: 14,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          activo ? 'Activo' : 'Inactivo',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Editar'),
                  onPressed: () => _navegarAEditar(u),
                ),
                OutlinedButton.icon(
                  icon: Icon(
                    activo
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline,
                    size: 18,
                    color: activo ? AppColors.fatigueHigh : AppColors.fatigueLow,
                  ),
                  label: Text(activo ? 'Desactivar' : 'Activar'),
                  onPressed: () => _toggleEstado(u),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.lock_reset_rounded, size: 18),
                  label: const Text('Contraseña'),
                  onPressed: () => _cambiarPassword(u),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
