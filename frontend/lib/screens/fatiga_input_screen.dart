import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/fatigue_calculations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/metric_help_button.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'fatiga_resultado_screen.dart';

class _MetricFieldSpec {
  const _MetricFieldSpec({
    required this.key,
    required this.label,
    required this.help,
    this.unit = '',
    this.isQuestion = false,
    this.tramo,
    required this.groupIndex,
    required this.isInt,
    this.demoValue,
  });

  final String key;
  final String label;
  final MetricHelp help;
  final String unit;
  final bool isQuestion;
  final int? tramo;
  final int groupIndex;
  final bool isInt;
  final num? demoValue;

  // Los campos calculados no tienen un valor de prueba independiente.
  bool get isCalculated => demoValue == null;

  String get fullLabel =>
      tramo == null ? label : '$label (tramo $tramo)';

  num? parse(String? input) {
    final raw = input?.trim().replaceAll(',', '.') ?? '';
    return isInt ? int.tryParse(raw) : double.tryParse(raw);
  }

  String? validate(String? input) {
    if (input == null || input.trim().isEmpty) return 'Falta completar este dato.';
    final value = parse(input);
    if (value == null || !value.isFinite) {
      return isInt ? 'Escribe un número entero.' : 'Escribe un número válido.';
    }
    if (key.startsWith('segmento_') && value <= 0) {
      return 'La duración debe ser mayor que cero.';
    }
    if (key == 'step_balance_l' && (value < 0 || value > 100)) {
      return 'Ingresa un porcentaje entre 0 y 100.';
    }
    if (value < 0) return 'El valor debe ser cero o mayor.';
    return null;
  }

  String displayValue(String input) {
    if (isQuestion) return input == '1' ? 'Sí' : 'No';
    if (validate(input) != null) return 'Por corregir';
    return unit.isEmpty ? input : '$input $unit';
  }

  String calculatedText(num? value) {
    if (value == null) return 'Pendiente';
    final number = value.toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '')
        .replaceAll('.', ',');
    return '$number $unit';
  }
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
  static const _stepTitles = [
    'Sesión',
    'Distancias y velocidades',
    'Aceleraciones, frenadas e impactos',
    'Intensidad y equilibrio de la pisada',
    'Revisión de la evaluación',
  ];

  // Las mismas mediciones se repiten en los tres tramos de la sesión.
  static const MetricHelp _durationHelp = (
    meaning: 'Los minutos que duró este tramo de la sesión.',
    source: 'Resta el minuto de inicio al de fin. Los tres tramos deben cubrir la sesión sin repetir minutos.',
    example: 'Del minuto 15 al 30 transcurren 15 min. Ingresa 15.',
  );
  static const MetricHelp _distanceHelp = (
    meaning: 'Todos los metros que recorrió el jugador en este tramo, desde caminar hasta correr a máxima velocidad.',
    source: 'Selecciona el tramo en el informe GPS del jugador y busca la distancia total. Si está en kilómetros, multiplica por 1000.',
    example: 'Si recorrió 1,2 km en este tramo, ingresa 1200 m.',
  );
  static const MetricHelp _fastRunningHelp = (
    meaning: 'Los metros que el jugador recorrió en la zona de alta velocidad durante este tramo.',
    source: 'Busca la distancia de carrera a alta velocidad (HSR) del tramo en el informe GPS. Usa la zona configurada por tu equipo.',
    example: 'Si hizo tres carreras de 60 m en esa zona, ingresa 180 m.',
  );
  static const MetricHelp _highIntensityHelp = (
    meaning: 'Los metros que el sistema de seguimiento clasificó como esfuerzo de alta intensidad en este tramo.',
    source: 'Busca la distancia de alta intensidad (HID) del tramo. Puede diferir de la distancia a alta velocidad (HSR).',
    example: 'Si el informe indica 240 m de alta intensidad, ingresa 240.',
  );
  static const MetricHelp _paceHelp = (
    meaning: 'Los metros que el jugador recorrió en promedio por cada minuto de este tramo.',
    source: 'Se calcula dividiendo la distancia total de este tramo entre su duración en minutos.',
    example: '1200 m en 15 min equivalen a 80 m/min.',
  );

  static const List<_MetricFieldSpec> _specs = [
    // Paso 1: Sesión (9)
    _MetricFieldSpec(
      key: 'parte',
      help: (
        meaning: 'La parte de la sesión a la que pertenecen los datos del jugador.',
        source: 'Busca en el plan o en el informe el número de la parte evaluada. Una parte puede incluir varios tramos.',
        example: 'Si evalúas la segunda parte del partido, ingresa 2.',
      ),
      label: 'Parte de la sesión evaluada',
      groupIndex: 0,
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'tipo_f11',
      help: (
        meaning: 'Indica si la sesión corresponde a la modalidad de fútbol 11.',
        source: 'Comprueba la modalidad en la ficha de la sesión, aunque se haya trabajado en grupos pequeños.',
        example: 'Para una práctica del equipo de fútbol 11, marca Sí.',
      ),
      label: '¿Se jugó fútbol 11?',
      isQuestion: true,
      groupIndex: 0,
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'tipo_fsala',
      help: (
        meaning: 'Indica si la sesión corresponde a fútbol sala o futsal.',
        source: 'Revisa la modalidad de la sesión en el plan del equipo. El tamaño de la cancha por sí solo no la determina.',
        example: 'Si fue un partido de futsal, marca Sí. Para fútbol 11, marca No.',
      ),
      label: '¿Se jugó fútbol sala?',
      isQuestion: true,
      groupIndex: 0,
      isInt: true,
      demoValue: 0,
    ),
    _MetricFieldSpec(
      key: 'tipo_entreno',
      help: (
        meaning: 'Distingue una práctica de un partido.',
        source: 'Consulta cómo se registró la actividad en el calendario del equipo.',
        example: 'Para una práctica táctica, marca Sí. Para un partido de liga, marca No.',
      ),
      label: '¿Fue un entrenamiento?',
      isQuestion: true,
      groupIndex: 0,
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'segmento_1',
      help: _durationHelp,
      label: 'Duración del tramo 1',
      unit: 'min',
      groupIndex: 0,
      isInt: true,
      demoValue: 15,
    ),
    _MetricFieldSpec(
      key: 'segmento_2',
      help: _durationHelp,
      label: 'Duración del tramo 2',
      unit: 'min',
      groupIndex: 0,
      isInt: true,
      demoValue: 15,
    ),
    _MetricFieldSpec(
      key: 'segmento_3',
      help: _durationHelp,
      label: 'Duración del tramo 3',
      unit: 'min',
      groupIndex: 0,
      isInt: true,
      demoValue: 15,
    ),
    _MetricFieldSpec(
      key: 'subsegmento',
      help: (
        meaning: 'El número que identifica el intervalo evaluado dentro de un tramo.',
        source: 'Consulta el orden de los intervalos en el registro de la sesión. Usa su número, no los minutos que duró.',
        example: 'En un tramo de tres intervalos de 5 min, el segundo intervalo se registra como 2.',
      ),
      label: 'Número de intervalo dentro del tramo',
      groupIndex: 0,
      isInt: true,
      demoValue: 1,
    ),
    _MetricFieldSpec(
      key: 'tiempo_restante',
      help: (
        meaning: 'Los minutos que faltaban para terminar la sesión al tomar la medición.',
        source: 'Resta el tiempo transcurrido a la duración prevista de la sesión.',
        example: 'En una sesión de 60 min, si ya pasaron 50 min, ingresa 10.',
      ),
      label: 'Tiempo restante de la sesión',
      unit: 'min',
      groupIndex: 0,
      isInt: true,
      demoValue: 10,
    ),

    // Paso 2: Distancias y velocidades (14)
    _MetricFieldSpec(
      key: 'dist_total_1',
      help: _distanceHelp,
      label: 'Distancia Total Recorrida',
      tramo: 1,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 2500.0,
    ),
    _MetricFieldSpec(
      key: 'correr_alta_vel_1',
      help: _fastRunningHelp,
      label: 'Distancia a alta velocidad',
      tramo: 1,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 400.0,
    ),
    _MetricFieldSpec(
      key: 'dist_alta_int_1',
      help: _highIntensityHelp,
      label: 'Distancia a alta intensidad',
      tramo: 1,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 600.0,
    ),
    _MetricFieldSpec(
      key: 'dist_por_min_1',
      help: _paceHelp,
      label: 'Distancia recorrida por minuto',
      tramo: 1,
      unit: 'm/min',
      groupIndex: 1,
      isInt: false,
    ),
    _MetricFieldSpec(
      key: 'dist_total_2',
      help: _distanceHelp,
      label: 'Distancia Total Recorrida',
      tramo: 2,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 2300.0,
    ),
    _MetricFieldSpec(
      key: 'correr_alta_vel_2',
      help: _fastRunningHelp,
      label: 'Distancia a alta velocidad',
      tramo: 2,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 350.0,
    ),
    _MetricFieldSpec(
      key: 'dist_alta_int_2',
      help: _highIntensityHelp,
      label: 'Distancia a alta intensidad',
      tramo: 2,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 550.0,
    ),
    _MetricFieldSpec(
      key: 'dist_por_min_2',
      help: _paceHelp,
      label: 'Distancia recorrida por minuto',
      tramo: 2,
      unit: 'm/min',
      groupIndex: 1,
      isInt: false,
    ),
    _MetricFieldSpec(
      key: 'dist_total_3',
      help: _distanceHelp,
      label: 'Distancia Total Recorrida',
      tramo: 3,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 2000.0,
    ),
    _MetricFieldSpec(
      key: 'correr_alta_vel_3',
      help: _fastRunningHelp,
      label: 'Distancia a alta velocidad',
      tramo: 3,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 300.0,
    ),
    _MetricFieldSpec(
      key: 'dist_alta_int_3',
      help: _highIntensityHelp,
      label: 'Distancia a alta intensidad',
      tramo: 3,
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 500.0,
    ),
    _MetricFieldSpec(
      key: 'dist_por_min_3',
      help: _paceHelp,
      label: 'Distancia recorrida por minuto',
      tramo: 3,
      unit: 'm/min',
      groupIndex: 1,
      isInt: false,
    ),
    _MetricFieldSpec(
      key: 'velocidad_max',
      help: (
        meaning: 'La velocidad más alta que alcanzó el jugador en la sesión.',
        source: 'Busca la velocidad máxima en el resumen del GPS, en km/h. Si está en m/s, multiplícala por 3,6.',
        example: 'Si el registro máximo fue 8 m/s, ingresa 28,8 km/h.',
      ),
      label: 'Velocidad máxima alcanzada',
      unit: 'km/h',
      groupIndex: 1,
      isInt: false,
      demoValue: 28.5,
    ),
    _MetricFieldSpec(
      key: 'dist_sprint',
      help: (
        meaning: 'La suma de los metros que el jugador recorrió en sprints durante la sesión.',
        source: 'Usa la distancia de sprint del informe GPS o suma los metros de las carreras que el sistema clasificó como sprints.',
        example: 'Si hizo 6 sprints de 20 m cada uno, ingresa 120 m.',
      ),
      label: 'Distancia recorrida en sprints',
      unit: 'm',
      groupIndex: 1,
      isInt: false,
      demoValue: 180.0,
    ),

    // Paso 3: Aceleraciones e impactos (4)
    _MetricFieldSpec(
      key: 'impactos',
      help: (
        meaning: 'La cantidad de impactos que detectó el sensor del jugador durante la sesión.',
        source: 'Busca el total de impactos en el informe del sensor. Los choques que viste en la cancha no equivalen al conteo del dispositivo.',
        example: 'Si el sensor registró 25 impactos, ingresa 25.',
      ),
      label: 'Número de impactos registrados',
      groupIndex: 2,
      isInt: true,
      demoValue: 25,
    ),
    _MetricFieldSpec(
      key: 'num_sprints',
      help: (
        meaning: 'Cuántas carreras de máxima velocidad registró el jugador durante la sesión.',
        source: 'Consulta el número de sprints del informe GPS. Cuenta cada carrera una vez, sin sumar sus metros.',
        example: 'Si completó 6 sprints de 20 m, ingresa 6.',
      ),
      label: 'Número de sprints',
      groupIndex: 2,
      isInt: true,
      demoValue: 8,
    ),
    _MetricFieldSpec(
      key: 'aceleraciones',
      help: (
        meaning: 'Las veces que el jugador aumentó la velocidad lo suficiente para que el sistema registrara una aceleración.',
        source: 'Busca el total de aceleraciones en el informe de la sesión. Usa la cantidad de eventos, no la aceleración máxima.',
        example: 'Si el informe muestra 35 aceleraciones, ingresa 35.',
      ),
      label: 'Número de aceleraciones',
      groupIndex: 2,
      isInt: true,
      demoValue: 35,
    ),
    _MetricFieldSpec(
      key: 'desaceleraciones',
      help: (
        meaning: 'Las veces que el jugador frenó o bajó el ritmo y el sistema registró una desaceleración.',
        source: 'Busca el total de desaceleraciones en el informe del jugador. Una frenada puede contar aunque siga corriendo.',
        example: 'Si el sistema contó 30 desaceleraciones, ingresa 30.',
      ),
      label: 'Veces que redujo la velocidad',
      groupIndex: 2,
      isInt: true,
      demoValue: 30,
    ),

    // Paso 4: Intensidad y balance de paso (6)
    _MetricFieldSpec(
      key: 'calorias',
      help: (
        meaning: 'La energía que el dispositivo estima que el jugador gastó durante la sesión.',
        source: 'Busca el gasto energético de esta actividad en el reloj o en el informe del jugador, en kilocalorías (kcal). Evita usar el total del día.',
        example: 'Si la actividad registra 450 kcal, ingresa 450.',
      ),
      label: 'Calorías quemadas',
      unit: 'kcal',
      groupIndex: 3,
      isInt: false,
      demoValue: 450.0,
    ),
    _MetricFieldSpec(
      key: 'hsr_por_min',
      help: (
        meaning: 'Los metros de carrera a alta velocidad que el jugador promedió por minuto de sesión.',
        source: 'Se suman los metros a alta velocidad de los tres tramos y se dividen entre la suma de sus minutos.',
        example: '750 m a alta velocidad en 60 min equivalen a 12,5 m/min.',
      ),
      label: 'Metros a alta velocidad por minuto',
      unit: 'm/min',
      groupIndex: 3,
      isInt: false,
    ),
    _MetricFieldSpec(
      key: 'hid_por_min',
      help: (
        meaning: 'Los metros de esfuerzo de alta intensidad que el jugador promedió por minuto de sesión.',
        source: 'Se suman los metros a alta intensidad de los tres tramos y se dividen entre la suma de sus minutos.',
        example: '900 m a alta intensidad en 60 min equivalen a 15 m/min.',
      ),
      label: 'Metros a alta intensidad por minuto',
      unit: 'm/min',
      groupIndex: 3,
      isInt: false,
    ),
    _MetricFieldSpec(
      key: 'dist_sprint_por_min',
      help: (
        meaning: 'Los metros en sprint que el jugador promedió por cada minuto de sesión.',
        source: 'Se divide la distancia total en sprints entre los minutos de los tres tramos, incluidos los minutos sin sprints.',
        example: '120 m en sprints durante 60 min equivalen a 2 m/min.',
      ),
      label: 'Metros en sprint por minuto',
      unit: 'm/min',
      groupIndex: 3,
      isInt: false,
    ),
    _MetricFieldSpec(
      key: 'step_balance_l',
      help: (
        meaning: 'El porcentaje del equilibrio de la pisada que el sensor atribuye al pie izquierdo.',
        source: 'Busca el balance de pisada en el informe de carrera. Usa el porcentaje izquierdo, identificado como L o izquierda.',
        example: 'Si el informe muestra 50,2 % a la izquierda y 49,8 % a la derecha, ingresa 50,2.',
      ),
      label: 'Equilibrio de la pisada izquierda',
      unit: '%',
      groupIndex: 3,
      isInt: false,
      demoValue: 50.2,
    ),
    _MetricFieldSpec(
      key: 'step_balance_r',
      help: (
        meaning: 'El porcentaje del equilibrio de la pisada que el sensor atribuye al pie derecho.',
        source: 'Se resta el porcentaje de la pisada izquierda del total de 100 %.',
        example: 'Si el pie izquierdo representa el 50,2 %, al derecho le corresponde el 49,8 %.',
      ),
      label: 'Equilibrio de la pisada derecha',
      unit: '%',
      groupIndex: 3,
      isInt: false,
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  static final _inputs = _specs.where((spec) => !spec.isCalculated).toList();

  int _step = 0; // 0..4 (5 pasos estilo Stitch)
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
    for (final spec in _inputs) {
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
    for (final spec in _inputs) {
      _controllers[spec.key]!.text = spec.demoValue.toString();
    }
    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Se cargaron los 33 valores de prueba de referencia.'),
      ),
    );
  }

  Map<String, num> _measurements() {
    final values = <String, num>{};
    for (final spec in _inputs) {
      final value = _modoFormulario
          ? spec.parse(_controllers[spec.key]!.text)
          : spec.demoValue;
      if (value != null) values[spec.key] = value;
    }
    return values..addAll(calculateFatigueMetrics(values));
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

  void _siguientePaso() {
    if (_step < 4) {
      final valid = _formKey.currentState?.validate() ?? true;
      if (!valid) {
        setState(() {
          _error = 'Corrige los campos del paso actual antes de continuar.';
        });
        return;
      }
      setState(() {
        _error = null;
        _step++;
      });
    }
  }

  Future<void> _enviarEvaluacion() async {
    if (_modoFormulario) {
      for (final spec in _inputs) {
        final error = spec.validate(_controllers[spec.key]!.text);
        if (error != null) {
          setState(() {
            _step = spec.groupIndex;
            _error = '${spec.fullLabel}: $error';
          });
          return;
        }
      }
    }
    final payload = _measurements();
    if (payload.length != _specs.length) {
      setState(() {
        _error = 'Hay cálculos pendientes. Revisa las distancias, los tiempos y la pisada.';
      });
      return;
    }
    if (_selectedJugadorId != null) {
      payload['jugador_id'] = _selectedJugadorId!;
    }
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
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo estimar la fatiga. Revisa los datos y vuelve a intentarlo.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey((_modoFormulario, _step)),
            child: ResponsiveContentContainer(
              maxWidth: 760,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildModeHeader(context),
                    const SizedBox(height: AppSpacing.md),
                    _buildPlayerSelector(context),
                    const SizedBox(height: AppSpacing.md),
                    if (!_modoFormulario) ...[
                      const FmsNoticeBanner(
                        badge: 'Demostración',
                        title: 'Evaluación de ejemplo',
                        message:
                            'Se usarán los datos de una sesión de ejemplo.',
                        accentColor: AppColors.fatigueModerate,
                        icon: Icons.science_outlined,
                      ),
                    ] else ...[
                      _buildProgressIndicator(context),
                      const SizedBox(height: AppSpacing.md),
                      if (_step < 4)
                        _buildStepFields(context, _step)
                      else
                        _buildReviewStep(context),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: AppColors.fatigueHighContainer,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          border: Border.all(
                            color: AppColors.fatigueHigh.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.fatigueHighOnContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        _buildBottomActionBar(context),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: const FmsAppBar(title: 'Evaluación de fatiga'),
      body: SafeArea(child: body),
    );
  }

  Widget _buildModeHeader(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Datos de la sesión',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (_modoFormulario)
                  OutlinedButton.icon(
                    onPressed: _cargarValoresPrueba,
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Valores de prueba'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ChoiceChip(
                  label: const Text('Formulario'),
                  selected: _modoFormulario,
                  onSelected: (_) => setState(() => _modoFormulario = true),
                ),
                ChoiceChip(
                  label: const Text('Demostración'),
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
              'Jugador evaluado (opcional)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              'Si seleccionas un jugador, la predicción se guarda en su historial.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_loadingJugadores)
              const LinearProgressIndicator(color: AppColors.primaryLime)
            else
              DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue:
                    _jugadores.any((j) => j['id'] == _selectedJugadorId)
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

  Widget _buildProgressIndicator(BuildContext context) {
    final pct = ((_step + 1) * 20);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Paso ${_step + 1} de 5 · ${_stepTitles[_step]}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.primaryLime,
                    ),
              ),
            ),
            Text(
              '$pct%',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: List.generate(5, (idx) {
            final active = idx <= _step;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: idx < 4 ? 6 : 0),
                child: InkWell(
                  onTap: () => setState(() {
                    _error = null;
                    _step = idx;
                  }),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color:
                          active ? AppColors.primaryLime : AppColors.inputFill,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildMetric(BuildContext context, _MetricFieldSpec spec, num? value) {
    final helpButton = MetricHelpButton(label: spec.fullLabel, help: spec.help);
    if (spec.isQuestion) {
      final controller = _controllers[spec.key]!;
      final active = controller.text == '1';
      return Row(
        children: [
          Expanded(
            child: SwitchListTile(
              key: ValueKey(spec.key),
              contentPadding: EdgeInsets.zero,
              title: Text(spec.label, style: Theme.of(context).textTheme.titleSmall),
              subtitle: Text(active ? 'Sí' : 'No'),
              value: active,
              onChanged: (value) => setState(() => controller.text = value ? '1' : '0'),
            ),
          ),
          helpButton,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: Text(spec.label, style: Theme.of(context).textTheme.titleSmall),
              ),
            ),
            helpButton,
          ],
        ),
        if (spec.isCalculated)
          Semantics(
            label: spec.fullLabel,
            liveRegion: true,
            child: InputDecorator(
              key: ValueKey(spec.key),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.calculate_outlined, color: AppColors.primaryLime),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  Text(spec.calculatedText(value), style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    'Automático',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.primaryLime),
                  ),
                ],
              ),
            ),
          )
        else
          Semantics(
            label: spec.fullLabel,
            child: TextFormField(
              key: ValueKey(spec.key),
              controller: _controllers[spec.key],
              keyboardType: TextInputType.numberWithOptions(decimal: !spec.isInt),
              decoration: InputDecoration(
                suffixText: spec.unit.isEmpty ? null : spec.unit,
                errorMaxLines: 2,
              ),
              validator: spec.validate,
              onChanged: (_) => setState(() => _error = null),
            ),
          ),
      ],
    );
  }

  // El formulario y la revisión comparten la misma agrupación por tramo.
  Widget _buildGroup(BuildContext context, int groupIndex, {bool review = false}) {
    final fields = _specs.where((s) => s.groupIndex == groupIndex);
    final tramos = fields.map((s) => s.tramo).toSet();
    final values = _measurements();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final itemWidth = width >= 540 ? (width - AppSpacing.sm) / 2 : width;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final tramo in tramos) ...[
              if (tramos.length > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    tramo == null ? 'Toda la sesión' : 'Tramo $tramo',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.primaryLime,
                        ),
                  ),
                ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: review ? 0 : AppSpacing.md,
                children: [
                  for (final spec in fields.where((s) => s.tramo == tramo))
                    if (review)
                      _SummaryRow(
                        label: spec.label,
                        value: spec.isCalculated
                            ? spec.calculatedText(values[spec.key])
                            : spec.displayValue(_controllers[spec.key]!.text),
                        helpButton: MetricHelpButton(label: spec.fullLabel, help: spec.help),
                      )
                    else
                      SizedBox(
                        width: itemWidth,
                        child: _buildMetric(context, spec, values[spec.key]),
                      ),
                ],
              ),
              if (tramo != tramos.last)
                const Divider(height: AppSpacing.xl),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStepFields(BuildContext context, int groupIndex) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: _buildGroup(context, groupIndex),
      ),
    );
  }

  Widget _buildReviewStep(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SummaryRow(
              label: 'Jugador',
              value: _selectedJugadorNombre() ?? 'Sin asociar (solo prueba)',
            ),
            for (var step = 0; step < 4; step++) ...[
              const Divider(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _stepTitles[step],
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Editar: ${_stepTitles[step]}',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: _loading ? null : () => setState(() {
                      _error = null;
                      _step = step;
                    }),
                  ),
                ],
              ),
              _buildGroup(context, step, review: true),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.backgroundSecondary,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: !_modoFormulario || _step == 4
              ? Row(
                  children: [
                    if (_modoFormulario) ...[
                      OutlinedButton(
                        onPressed: _loading
                            ? null
                            : () => setState(() {
                                  _error = null;
                                  _step = 3;
                                }),
                        child: const Text('Anterior'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _loading ? null : _enviarEvaluacion,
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
                            _loading ? 'Calculando...' : 'Estimar fatiga',
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    OutlinedButton(
                      onPressed: _step == 0
                          ? null
                          : () => setState(() {
                                _error = null;
                                _step--;
                              }),
                      child: const Text('Anterior'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _siguientePaso,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const Text('Siguiente'),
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value, this.helpButton});

  final String label;
  final String value;
  final MetricHelpButton? helpButton;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            flex: 2,
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.end,
            ),
          ),
          ?helpButton,
        ],
      ),
    );
  }
}
