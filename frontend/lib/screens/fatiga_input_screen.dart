import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'fatiga_resultado_screen.dart';

class _MetricFieldSpec {
  const _MetricFieldSpec({
    required this.key,
    required this.label,
    required this.unit,
    required this.group,
    required this.isInt,
    required this.demoValue,
  });

  final String key;
  final String label;
  final String unit;
  final String group;
  final bool isInt;
  final num demoValue;
}

class FatigaInputScreen extends StatefulWidget {
  const FatigaInputScreen({
    super.key,
    this.initialJugadorId,
    this.initialJugadorNombre,
    this.embedded = false,
  });

  final int? initialJugadorId;
  final String? initialJugadorNombre;
  final bool embedded;

  @override
  State<FatigaInputScreen> createState() => _FatigaInputScreenState();
}

class _FatigaInputScreenState extends State<FatigaInputScreen> {
  static const List<String> _groups = [
    'Sesión',
    'Distancias y velocidades',
    'Aceleraciones e impactos',
    'Intensidad',
    'Balance de paso',
  ];

  static const List<_MetricFieldSpec> _specs = [
    // 1. Sesión (9)
    _MetricFieldSpec(
      key: 'parte',
      label: 'Parte de la sesión',
      unit: 'índice',
      group: 'Sesión',
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'tipo_f11',
      label: 'Tipo Fútbol 11',
      unit: '0 / 1',
      group: 'Sesión',
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'tipo_fsala',
      label: 'Tipo Fútbol Sala',
      unit: '0 / 1',
      group: 'Sesión',
      isInt: true,
      demoValue: 0,
    ),
    _MetricFieldSpec(
      key: 'tipo_entreno',
      label: 'Tipo Entrenamiento',
      unit: '0 / 1',
      group: 'Sesión',
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'segmento_1',
      label: 'Segmento 1',
      unit: 'min',
      group: 'Sesión',
      isInt: true,
      demoValue: 15,
    ),
    _MetricFieldSpec(
      key: 'segmento_2',
      label: 'Segmento 2',
      unit: 'min',
      group: 'Sesión',
      isInt: true,
      demoValue: 15,
    ),
    _MetricFieldSpec(
      key: 'segmento_3',
      label: 'Segmento 3',
      unit: 'min',
      group: 'Sesión',
      isInt: true,
      demoValue: 15,
    ),
    _MetricFieldSpec(
      key: 'subsegmento',
      label: 'Subsegmento',
      unit: 'índice',
      group: 'Sesión',
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'tiempo_restante',
      label: 'Tiempo restante',
      unit: 'min',
      group: 'Sesión',
      isInt: true,
      demoValue: 10,
    ),

    // 2. Distancias y velocidades (14)
    _MetricFieldSpec(
      key: 'dist_total_1',
      label: 'Distancia total 1',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 2500.0,
    ),
    _MetricFieldSpec(
      key: 'correr_alta_vel_1',
      label: 'Correr alta velocidad 1',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 400.0,
    ),
    _MetricFieldSpec(
      key: 'dist_alta_int_1',
      label: 'Distancia alta intensidad 1',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 600.0,
    ),
    _MetricFieldSpec(
      key: 'dist_por_min_1',
      label: 'Distancia por minuto 1',
      unit: 'm/min',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 85.0,
    ),
    _MetricFieldSpec(
      key: 'dist_total_2',
      label: 'Distancia total 2',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 2300.0,
    ),
    _MetricFieldSpec(
      key: 'correr_alta_vel_2',
      label: 'Correr alta velocidad 2',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 350.0,
    ),
    _MetricFieldSpec(
      key: 'dist_alta_int_2',
      label: 'Distancia alta intensidad 2',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 550.0,
    ),
    _MetricFieldSpec(
      key: 'dist_por_min_2',
      label: 'Distancia por minuto 2',
      unit: 'm/min',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 80.0,
    ),
    _MetricFieldSpec(
      key: 'dist_total_3',
      label: 'Distancia total 3',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 2000.0,
    ),
    _MetricFieldSpec(
      key: 'correr_alta_vel_3',
      label: 'Correr alta velocidad 3',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 300.0,
    ),
    _MetricFieldSpec(
      key: 'dist_alta_int_3',
      label: 'Distancia alta intensidad 3',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 500.0,
    ),
    _MetricFieldSpec(
      key: 'dist_por_min_3',
      label: 'Distancia por minuto 3',
      unit: 'm/min',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 75.0,
    ),
    _MetricFieldSpec(
      key: 'velocidad_max',
      label: 'Velocidad máxima',
      unit: 'km/h',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 28.5,
    ),
    _MetricFieldSpec(
      key: 'dist_sprint',
      label: 'Distancia en sprint',
      unit: 'm',
      group: 'Distancias y velocidades',
      isInt: false,
      demoValue: 180.0,
    ),

    // 3. Aceleraciones e impactos (4)
    _MetricFieldSpec(
      key: 'impactos',
      label: 'Impactos',
      unit: 'conteo',
      group: 'Aceleraciones e impactos',
      isInt: true,
      demoValue: 25,
    ),
    _MetricFieldSpec(
      key: 'num_sprints',
      label: 'Número de sprints',
      unit: 'conteo',
      group: 'Aceleraciones e impactos',
      isInt: true,
      demoValue: 8,
    ),
    _MetricFieldSpec(
      key: 'aceleraciones',
      label: 'Aceleraciones',
      unit: 'conteo',
      group: 'Aceleraciones e impactos',
      isInt: true,
      demoValue: 35,
    ),
    _MetricFieldSpec(
      key: 'desaceleraciones',
      label: 'Desaceleraciones',
      unit: 'conteo',
      group: 'Aceleraciones e impactos',
      isInt: true,
      demoValue: 30,
    ),

    // 4. Intensidad (4)
    _MetricFieldSpec(
      key: 'calorias',
      label: 'Calorías',
      unit: 'kcal',
      group: 'Intensidad',
      isInt: false,
      demoValue: 450.0,
    ),
    _MetricFieldSpec(
      key: 'hsr_por_min',
      label: 'HSR por minuto',
      unit: 'm/min',
      group: 'Intensidad',
      isInt: false,
      demoValue: 12.5,
    ),
    _MetricFieldSpec(
      key: 'hid_por_min',
      label: 'HID por minuto',
      unit: 'm/min',
      group: 'Intensidad',
      isInt: false,
      demoValue: 8.3,
    ),
    _MetricFieldSpec(
      key: 'dist_sprint_por_min',
      label: 'Distancia sprint por minuto',
      unit: 'm/min',
      group: 'Intensidad',
      isInt: false,
      demoValue: 6.2,
    ),

    // 5. Balance de paso (2)
    _MetricFieldSpec(
      key: 'step_balance_l',
      label: 'Balance de paso izquierdo',
      unit: '%',
      group: 'Balance de paso',
      isInt: false,
      demoValue: 50.2,
    ),
    _MetricFieldSpec(
      key: 'step_balance_r',
      label: 'Balance de paso derecho',
      unit: '%',
      group: 'Balance de paso',
      isInt: false,
      demoValue: 49.8,
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};

  bool _modoFormulario = true;
  bool _loading = false;
  String? _error;

  List<Map<String, dynamic>> _jugadores = [];
  int? _selectedJugadorId;
  bool _loadingJugadores = true;

  @override
  void initState() {
    super.initState();
    _selectedJugadorId = widget.initialJugadorId;
    for (final spec in _specs) {
      _controllers[spec.key] = TextEditingController(
        text: spec.demoValue.toString(),
      );
    }
    _cargarJugadores();
  }

  @override
  void dispose() {
    for (final ctrl in _controllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarJugadores() async {
    try {
      final raw = await ApiService.listarJugadores(activo: true);
      if (!mounted) return;
      setState(() {
        _jugadores = raw.cast<Map<String, dynamic>>();
        _loadingJugadores = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingJugadores = false);
    }
  }

  void _cargarValoresPrueba() {
    for (final spec in _specs) {
      _controllers[spec.key]!.text = spec.demoValue.toString();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Se cargaron los 33 valores de prueba de referencia.'),
      ),
    );
  }

  Map<String, dynamic> _buildPayload() {
    final payload = <String, dynamic>{};
    if (_modoFormulario) {
      for (final spec in _specs) {
        final raw = _controllers[spec.key]!.text.trim().replaceAll(',', '.');
        payload[spec.key] =
            spec.isInt ? int.parse(raw) : double.parse(raw);
      }
    } else {
      for (final spec in _specs) {
        payload[spec.key] = spec.demoValue;
      }
    }
    if (_selectedJugadorId != null) {
      payload['jugador_id'] = _selectedJugadorId;
    }
    return payload;
  }

  String? _selectedJugadorNombre() {
    if (_selectedJugadorId == null) return null;
    for (final j in _jugadores) {
      if (j['id'] == _selectedJugadorId) {
        return j['nombre']?.toString();
      }
    }
    return widget.initialJugadorNombre;
  }

  Future<void> _revisarYEnviar() async {
    if (_modoFormulario) {
      final valid = _formKey.currentState?.validate() ?? false;
      if (!valid) {
        setState(() {
          _error = 'Revisa los campos marcados antes de enviar la evaluación.';
        });
        return;
      }
    }
    setState(() => _error = null);
    final payload = _buildPayload();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final jugadorNombre = _selectedJugadorNombre();
        return AlertDialog(
          title: const Text('Confirmar evaluación física'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _modoFormulario
                      ? 'Se enviarán las 33 variables validadas al modelo de fatiga.'
                      : 'Se enviarán los 33 valores de demostración al modelo de fatiga.',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummaryRow(
                  label: 'Jugador',
                  value: jugadorNombre ?? 'Sin asociar (solo estimación)',
                ),
                _SummaryRow(
                  label: 'Velocidad máxima',
                  value: '${payload['velocidad_max']} km/h',
                ),
                _SummaryRow(
                  label: 'Sprints / Impactos',
                  value:
                      '${payload['num_sprints']} sprints · ${payload['impactos']} impactos',
                ),
                _SummaryRow(
                  label: 'Calorías',
                  value: '${payload['calorias']} kcal',
                ),
                _SummaryRow(
                  label: 'Balance de paso',
                  value:
                      '${payload['step_balance_l']}% / ${payload['step_balance_r']}%',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Revisar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Enviar evaluación'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _predecir(payload);
    }
  }

  Future<void> _predecir(Map<String, dynamic> payload) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resultado = await ApiService.predecirFatiga(payload);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FatigaResultadoScreen(
            resultado: resultado,
            jugadorNombre: _selectedJugadorNombre(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      child: ResponsiveContentContainer(
        maxWidth: 860,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildModeSelector(context),
              const SizedBox(height: AppSpacing.md),
              _buildPlayerSelector(context),
              const SizedBox(height: AppSpacing.md),
              if (!_modoFormulario) ...[
                const FmsNoticeBanner(
                  badge: 'Demostración',
                  title: 'Flujo de prueba rápida',
                  message:
                      'Enviará los 33 valores de demostración predefinidos (distancias, impactos, velocidad, sprints, aceleraciones y balance de paso). Cambia a "Formulario (33)" para editar cada métrica.',
                  accentColor: AppColors.fatigueModerate,
                  icon: Icons.science_outlined,
                ),
              ] else ...[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '33 variables agrupadas por dimensión',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    OutlinedButton.icon(
                      onPressed: _cargarValoresPrueba,
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: const Text('Valores de prueba'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final group in _groups) ...[
                  _buildGroupCard(context, group),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.fatigueHigh.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(
                      color: AppColors.fatigueHigh.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _revisarYEnviar,
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.onPrimaryDark,
                          ),
                        )
                      : const Icon(Icons.analytics_outlined),
                  label: Text(
                    _loading
                        ? 'Calculando estimación...'
                        : (_modoFormulario
                            ? 'Revisar y predecir fatiga'
                            : 'Predecir fatiga (demostración)'),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: const FmsAppBar(title: 'Evaluación física (33 variables)'),
      body: body,
    );
  }

  Widget _buildModeSelector(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Modo de evaluación',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ChoiceChip(
                  label: const Text('Formulario editable (33)'),
                  selected: _modoFormulario,
                  onSelected: (_) => setState(() => _modoFormulario = true),
                ),
                ChoiceChip(
                  label: const Text('Demostración (prueba)'),
                  selected: !_modoFormulario,
                  onSelected: (_) => setState(() => _modoFormulario = false),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerSelector(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Asociar a futbolista (opcional)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Al seleccionar un jugador, la predicción se registra en su historial.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_loadingJugadores)
              const LinearProgressIndicator(color: AppColors.primaryLime)
            else
              DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: _jugadores.any((j) => j['id'] == _selectedJugadorId)
                    ? _selectedJugadorId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Jugador',
                  prefixIcon: Icon(Icons.person_search_outlined),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Sin asociar (solo prueba)'),
                  ),
                  ..._jugadores.map(
                    (j) => DropdownMenuItem<int?>(
                      value: j['id'] as int,
                      child: Text(
                        '${j['nombre'] ?? 'Jugador'} (ID ${j['id']})',
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _selectedJugadorId = v),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, String group) {
    final fields = _specs.where((s) => s.group == group).toList();
    return Card(
      child: ExpansionTile(
        initiallyExpanded: group == 'Sesión' || group == 'Balance de paso',
        title: Text(
          group,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(
          '${fields.length} variables',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 560;
              final itemWidth = twoCols
                  ? (constraints.maxWidth - AppSpacing.sm) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: fields.map((spec) {
                  return SizedBox(
                    width: itemWidth,
                    child: TextFormField(
                      controller: _controllers[spec.key],
                      keyboardType: TextInputType.numberWithOptions(
                        decimal: !spec.isInt,
                      ),
                      decoration: InputDecoration(
                        labelText: spec.label,
                        helperText: '${spec.key} · ${spec.unit}',
                        suffixText: spec.unit,
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Requerido';
                        }
                        final clean = v.trim().replaceAll(',', '.');
                        if (spec.isInt) {
                          final n = int.tryParse(clean);
                          if (n == null) return 'Entero requerido';
                          if (n < 0) return 'No negativo';
                        } else {
                          final n = double.tryParse(clean);
                          if (n == null) return 'Número inválido';
                          if (n < 0) return 'No negativo';
                        }
                        return null;
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
