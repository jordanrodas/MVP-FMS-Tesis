import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/dsl_charts.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'fatiga_resultado_screen.dart';

class FatigaHistorialScreen extends StatefulWidget {
  const FatigaHistorialScreen({
    super.key,
    this.jugadorId,
    this.jugadorNombre,
    this.embedded = false,
  });

  final int? jugadorId;
  final String? jugadorNombre;
  final bool embedded;

  @override
  State<FatigaHistorialScreen> createState() => _FatigaHistorialScreenState();
}

class _FatigaHistorialScreenState extends State<FatigaHistorialScreen> {
  List<Map<String, dynamic>> _registros = [];
  bool _loading = true;
  String? _error;
  String _filtroNivel = 'todos';

  int? get _effectiveJugadorId {
    if (widget.jugadorId != null) return widget.jugadorId;
    if (AuthSession.obtenerRol() == 'jugador') {
      return AuthSession.obtenerJugadorId();
    }
    return null;
  }

  bool get _isPlayerRoleWithoutProfile =>
      AuthSession.obtenerRol() == 'jugador' && _effectiveJugadorId == null;

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  Future<void> _cargarHistorial() async {
    if (_isPlayerRoleWithoutProfile) {
      setState(() {
        _loading = false;
        _error = null;
        _registros = [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final jid = _effectiveJugadorId;
      final data = jid != null
          ? await ApiService.obtenerHistorialFatigaPorJugador(jid)
          : await ApiService.obtenerHistorialFatiga();
      if (!mounted) return;
      setState(() {
        _registros = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _formatoFecha(dynamic fecha) {
    if (fecha == null) return 'Sin fecha';
    final text = fecha.toString();
    if (text.length >= 16) {
      return text.substring(0, 16).replaceAll('T', ' ');
    }
    return text;
  }

  String _shortFecha(dynamic fecha) {
    if (fecha == null) return '—';
    final text = fecha.toString();
    if (text.length >= 10) {
      return text.substring(5, 10);
    }
    return text;
  }

  List<Map<String, dynamic>> get _filtrados {
    if (_filtroNivel == 'todos') return _registros;
    return _registros.where((p) {
      final lvl = FatigueLevel.fromRaw(p['nivel_fatiga']);
      return lvl.label.toLowerCase() == _filtroNivel;
    }).toList();
  }

  List<DslChartPoint> _buildChartPoints(List<Map<String, dynamic>> items) {
    final valid = <DslChartPoint>[];
    for (final p in items.take(12).toList().reversed) {
      final dsl = p['dsl_estimado'];
      if (dsl is num) {
        valid.add(
          DslChartPoint(
            label: _shortFecha(p['fecha']),
            dsl: dsl.toDouble(),
            level: FatigueLevel.fromRaw(p['nivel_fatiga']),
          ),
        );
      }
    }
    return valid;
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (widget.embedded) return body;

    final title = widget.jugadorNombre != null
        ? 'Historial · ${widget.jugadorNombre}'
        : (_effectiveJugadorId != null
            ? 'Mi historial de fatiga'
            : 'Historial de fatiga');

    return Scaffold(
      appBar: FmsAppBar(title: title),
      body: body,
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const FmsLoadingView(message: 'Cargando historial de fatiga...');
    }
    if (_isPlayerRoleWithoutProfile) {
      return const FmsEmptyView(
        icon: Icons.person_off_outlined,
        title: 'Perfil de jugador no vinculado',
        description:
            'Tu cuenta aún no tiene un jugador asociado para consultar tu historial personal.',
      );
    }
    if (_error != null) {
      return FmsErrorView(message: _error!, onRetry: _cargarHistorial);
    }
    if (_registros.isEmpty) {
      return FmsEmptyView(
        icon: Icons.history_toggle_off_rounded,
        title: 'No hay predicciones registradas',
        description: _effectiveJugadorId != null
            ? 'Aún no existen evaluaciones asociadas a este jugador.'
            : 'Envía una evaluación asociando un jugador para consultar el historial.',
        action: OutlinedButton.icon(
          onPressed: _cargarHistorial,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Actualizar'),
        ),
      );
    }

    final items = _filtrados;
    final bajoCount = _registros
        .where((p) => FatigueLevel.fromRaw(p['nivel_fatiga']) == FatigueLevel.low)
        .length;
    final moderadoCount = _registros
        .where(
          (p) =>
              FatigueLevel.fromRaw(p['nivel_fatiga']) == FatigueLevel.moderate,
        )
        .length;
    final altoCount = _registros
        .where(
          (p) => FatigueLevel.fromRaw(p['nivel_fatiga']) == FatigueLevel.high,
        )
        .length;

    final chartPoints = _buildChartPoints(items);
    final maxDsl = chartPoints.isEmpty
        ? null
        : chartPoints
            .map((p) => p.dsl)
            .reduce((a, b) => a > b ? a : b);

    return RefreshIndicator(
      onRefresh: _cargarHistorial,
      color: AppColors.primaryLime,
      child: ResponsiveContentContainer(
        maxWidth: 860,
        padding: EdgeInsets.zero,
        child: ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: items.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return _buildSummaryAndChart(
                context,
                bajoCount: bajoCount,
                moderadoCount: moderadoCount,
                altoCount: altoCount,
                chartPoints: chartPoints,
                maxDsl: maxDsl,
              );
            }
            if (index == 1) {
              if (items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.md),
                  child: FmsEmptyView(
                    icon: Icons.filter_list_off_rounded,
                    title: 'Sin registros para este filtro',
                    description:
                        'Cambia el filtro de nivel para ver otras evaluaciones.',
                  ),
                );
              }
              return const SizedBox(height: AppSpacing.xs);
            }
            final p = items[index - 2];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _buildHistoryCard(context, p),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummaryAndChart(
    BuildContext context, {
    required int bajoCount,
    required int moderadoCount,
    required int altoCount,
    required List<DslChartPoint> chartPoints,
    required double? maxDsl,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.spaceBetween,
              children: [
                _CountChip(
                  label: 'Total',
                  count: _registros.length,
                  color: AppColors.primaryLime,
                ),
                _CountChip(
                  label: 'Bajo',
                  count: bajoCount,
                  color: AppColors.fatigueLow,
                ),
                _CountChip(
                  label: 'Moderado',
                  count: moderadoCount,
                  color: AppColors.fatigueModerate,
                ),
                _CountChip(
                  label: 'Alto',
                  count: altoCount,
                  color: AppColors.fatigueHigh,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filtro in const ['todos', 'bajo', 'moderado', 'alto'])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(
                      filtro == 'todos'
                          ? 'Todos'
                          : '${filtro[0].toUpperCase()}${filtro.substring(1)}',
                    ),
                    selected: _filtroNivel == filtro,
                    onSelected: (_) => setState(() => _filtroNivel = filtro),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Evolución de DSL estimado',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      maxDsl != null
                          ? 'Máx: ${maxDsl.toStringAsFixed(0)}'
                          : 'Máx: —',
                      style: const TextStyle(
                        color: AppColors.primaryLime,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                DslTrendLineChart(points: chartPoints),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryCard(BuildContext context, Map<String, dynamic> p) {
    final level = FatigueLevel.fromRaw(p['nivel_fatiga']);
    final dslRaw = p['dsl_estimado'];
    final dslText = dslRaw is num
        ? dslRaw.toStringAsFixed(1)
        : (dslRaw?.toString() ?? 'Sin datos');
    final isTeamView = _effectiveJugadorId == null;
    final playerLabel =
        p['jugador_nombre']?.toString() ?? 'Jugador ID ${p['jugador_id'] ?? '—'}';

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(
          color: level == FatigueLevel.high
              ? AppColors.fatigueHigh.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FatigaResultadoScreen(
                resultado: p,
                jugadorNombre: widget.jugadorNombre ??
                    p['jugador_nombre']?.toString(),
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isTeamView)
                          Text(
                            playerLabel,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        Text(
                          _formatoFecha(p['fecha']),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  FatigueIndicator(level: level, compact: true),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Text(
                    '$dslText DSL',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: level.color,
                        ),
                  ),
                  const Spacer(),
                  Text(
                    'Modelo ${p['modelo_version'] ?? '—'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
              if ((p['recomendacion']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  p['recomendacion'].toString(),
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          '$count',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color),
        ),
      ],
    );
  }
}
