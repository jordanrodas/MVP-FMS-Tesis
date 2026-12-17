import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/responsive_layout.dart';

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

  static const List<String> _posicionesSugeridas = [
    'Portero',
    'Defensa',
    'Mediocampista',
    'Delantero',
  ];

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
      final edad = _edadCtrl.text.trim().isEmpty
          ? null
          : int.tryParse(_edadCtrl.text.trim());
      final posicion = _posicionCtrl.text.trim().isEmpty
          ? null
          : _posicionCtrl.text.trim();
      final peso = _pesoCtrl.text.trim().isEmpty
          ? null
          : double.tryParse(_pesoCtrl.text.trim().replaceAll(',', '.'));
      final talla = _tallaCtrl.text.trim().isEmpty
          ? null
          : double.tryParse(_tallaCtrl.text.trim().replaceAll(',', '.'));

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
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: FmsAppBar(
        title: _editando ? 'Editar jugador' : 'Registro de jugador',
      ),
      body: SingleChildScrollView(
        child: ResponsiveContentContainer(
          maxWidth: 640,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Identidad deportiva',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Completa los datos disponibles del futbolista.',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _nombreCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo *',
                            hintText: 'Ej. Carlos Méndez',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'El nombre es obligatorio';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _posicionCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Posición (opcional)',
                            hintText: 'Ej. Mediocampista',
                            prefixIcon: Icon(Icons.sports_soccer_rounded),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: _posicionesSugeridas.map((pos) {
                            final selected =
                                _posicionCtrl.text.trim().toLowerCase() ==
                                    pos.toLowerCase();
                            return ChoiceChip(
                              label: Text(pos),
                              selected: selected,
                              onSelected: (_) {
                                setState(() => _posicionCtrl.text = pos);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Datos antropométricos',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Campos opcionales en unidades estándar (años, kg, m).',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _edadCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Edad (años, opcional)',
                            hintText: 'Ej. 22',
                            prefixIcon: Icon(Icons.cake_outlined),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            final n = int.tryParse(v.trim());
                            if (n == null) return 'Debe ser un número entero';
                            if (n <= 0) return 'Debe ser mayor a 0';
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _pesoCtrl,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Peso (kg)',
                                  hintText: 'Ej. 74.5',
                                  prefixIcon:
                                      Icon(Icons.monitor_weight_outlined),
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return null;
                                  }
                                  final n = double.tryParse(
                                    v.trim().replaceAll(',', '.'),
                                  );
                                  if (n == null) return 'Número inválido';
                                  if (n <= 0) return 'Mayor a 0';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: TextFormField(
                                controller: _tallaCtrl,
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: 'Talla (m)',
                                  hintText: 'Ej. 1.78',
                                  prefixIcon: Icon(Icons.height_rounded),
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return null;
                                  }
                                  final n = double.tryParse(
                                    v.trim().replaceAll(',', '.'),
                                  );
                                  if (n == null) return 'Número inválido';
                                  if (n <= 0) return 'Mayor a 0';
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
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
                          : (_editando
                              ? 'Actualizar jugador'
                              : 'Registrar jugador'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
