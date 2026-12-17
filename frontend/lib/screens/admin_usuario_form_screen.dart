import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/responsive_layout.dart';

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
  bool _obscurePassword = true;

  static const _roles = ['admin', 'profesor', 'jugador'];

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
      final jugadorId = _jugadorIdCtrl.text.trim().isEmpty
          ? null
          : int.tryParse(_jugadorIdCtrl.text.trim());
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
      appBar: FmsAppBar(
        title: _editando ? 'Editar usuario' : 'Crear usuario',
      ),
      body: SingleChildScrollView(
        child: ResponsiveContentContainer(
          maxWidth: 600,
          child: Form(
            key: _formKey,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _editando
                          ? 'Actualizar cuenta de acceso'
                          : 'Nueva cuenta de acceso',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _usernameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Username *',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Obligatorio';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue:
                          _roles.contains(_rol) ? _rol : 'profesor',
                      decoration: const InputDecoration(
                        labelText: 'Rol *',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items: _roles
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: Text(r),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _rol = v);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: _jugadorIdCtrl,
                      textInputAction: _editando
                          ? TextInputAction.done
                          : TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Jugador ID (opcional)',
                        helperText:
                            'Requerido para vincular una cuenta de rol jugador con su ficha.',
                        prefixIcon: Icon(Icons.tag_rounded),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final parsed = int.tryParse(v.trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Debe ser un entero positivo';
                        }
                        return null;
                      },
                    ),
                    if (!_editando) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: 'Contraseña *',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Mostrar contraseña'
                                : 'Ocultar contraseña',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Obligatorio';
                          if (v.length < 4) return 'Mínimo 4 caracteres';
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _guardando ? null : _guardar,
                        icon: _guardando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.onPrimaryDark,
                                ),
                              )
                            : Icon(
                                _editando
                                    ? Icons.save_outlined
                                    : Icons.person_add_alt_1_rounded,
                              ),
                        label: Text(
                          _guardando
                              ? 'Guardando...'
                              : (_editando ? 'Actualizar' : 'Crear usuario'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
