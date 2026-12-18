import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/dsl_charts.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'fatiga_historial_screen.dart';
import 'fatiga_resultado_screen.dart';

/// Pantalla 12: Panel personal del Jugador alineado con Stitch.
/// Estrictamente acotado al jugador vinculado en AuthSession; nunca consulta ni
/// expone listas o predicciones de otros futbolistas.
class JugadorDashboardScreen extends StatefulWidget {
  const JugadorDashboardScreen({super.key});

  @override
  State<JugadorDashboardScreen> createState() => _JugadorDashboardScreenState();
}

class _JugadorDashboardScreenState extends State<JugadorDashboardScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _jugador;
  List<Map<String, dynamic>> _historial = [];

  int? get _jugadorId => AuthSession.obtenerJugadorId();

  @override
  void initState() {
    super.initState();
    _cargarMisDatos();
  }

  Future<void> _cargarMisDatos() async {
    final jid = _jugadorId;
    if (jid == null) {
      setState(() {
        _loading = false;
        _error = null;
        _jugador = null;
        _historial = [];
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.obtenerJugadorPorId(jid),
        ApiService.obtenerHistorialFatigaPorJugador(jid),
      ]);
      if (!mounted) return;
      setState(() {
        _jugador = results[0] as Map<String, dynamic>;
        _historial = results[1] as List<Map<String, dynamic>>;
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

  void _cerrarSesion() {
    AuthSession.cerrarSesion();
    Navigator.pushReplacementNamed(context, '/login');
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'J';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatoFecha(dynamic fecha) {
    if (fecha == null) return 'Sin fecha';
    final s = fecha.toString();
    return s.length >= 16 ? s.substring(0, 16).replaceAll('T', ' ') : s;
  }

  String _shortFecha(dynamic fecha) {
    if (fecha == null) return '—';
    final s = fecha.toString();
    return s.length >= 10 ? s.substring(5, 10) : s;
  }

  List<DslChartPoint> _buildChartPoints() {
    final pts = <DslChartPoint>[];
    for (final item in _historial.take(10).toList().reversed) {
      final dsl = item['dsl_estimado'];
      if (dsl is num) {
        pts.add(
          DslChartPoint(
            label: _shortFecha(item['fecha']),
            dsl: dsl.toDouble(),
            level: FatigueLevel.fromRaw(item['nivel_fatiga']),
          ),
        );
      }
    }
    return pts;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: FmsAppBar(
        title: 'FatigueMetricSoccer',
        roleLabel: 'Jugador',
        showSessionActions: true,
        onLogout: _cerrarSesion,
      ),
      body: SafeArea(
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final jid = _jugadorId;
    if (jid == null) {
      return const FmsEmptyView(
        icon: Icons.person_off_outlined,
        title: 'Perfil de jugador no vinculado',
        description:
            'Tu cuenta aún no tiene un futbolista asociado. Solicita al administrador vincular tu jugador_id para ver tu perfil, resultados e historial personal.',
      );
    }

    if (_loading) {
      return const FmsLoadingView(message: 'Cargando tu información...');
    }
    if (_error != null) {
      return FmsErrorView(message: _error!, onRetry: _cargarMisDatos);
    }

    final j = _jugador;
    final nombre =
        (j?['nombre']?.toString() ?? AuthSession.obtenerUsername() ?? 'Jugador')
            .trim();
    final posicion = (j?['posicion']?.toString() ?? '').trim();
    final edad = j?['edad'];
    final peso = j?['peso'];
    final talla = j?['talla'];

    final latest = _historial.isNotEmpty ? _historial.first : null;
    final latestLevel = latest != null
        ? FatigueLevel.fromRaw(latest['nivel_fatiga'])
        : FatigueLevel.unknown;
    final latestDsl = latest?['dsl_estimado'];
    final latestDslText = latestDsl is num
        ? latestDsl.toStringAsFixed(1)
        : (latestDsl?.toString() ?? 'Sin datos');
    final chartPoints = _buildChartPoints();

    return RefreshIndicator(
      onRefresh: _cargarMisDatos,
      color: AppColors.primaryLime,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveContentContainer(
          maxWidth: 920,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primaryContainer,
                        child: Text(
                          _initials(nombre),
                          style: const TextStyle(
                            color: AppColors.primaryLime,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'VISTA PERSONAL',
                              style: TextStyle(
                                color: AppColors.primaryLime,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                            Text(
                              nombre,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(
                              posicion.isNotEmpty
                                  ? '$posicion · ID $jid'
                                  : 'ID $jid',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (edad != null || peso != null || talla != null) ...[
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (edad != null)
                      _PersonalStatPill(label: 'Edad', value: '$edad años'),
                    if (peso != null)
                      _PersonalStatPill(label: 'Peso', value: '$peso kg'),
                    if (talla != null)
                      _PersonalStatPill(label: 'Talla', value: '$talla m'),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              MetricCard(
                title: 'Mi último estado de fatiga',
                value: latest != null ? '$latestDslText DSL' : 'Sin datos',
                subtitle: latest != null
                    ? '${_formatoFecha(latest['fecha'])} · ${latest['recomendacion'] ?? ''}'
                    : 'Aún no tienes evaluaciones de fatiga registradas.',
                icon: Icons.monitor_heart_outlined,
                accentColor: latestLevel.color,
                trailing: FatigueIndicator(level: latestLevel),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Tu evolución de carga física',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DslTrendLineChart(points: chartPoints, height: 110),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mi historial (${_historial.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (_historial.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FatigaHistorialScreen(
                              jugadorId: jid,
                              jugadorNombre: nombre,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Ver todo'),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (_historial.isEmpty)
                const FmsEmptyView(
                  icon: Icons.history_toggle_off_rounded,
                  title: 'Sin resultados registrados',
                  description:
                      'Cuando el cuerpo técnico registre tu evaluación física, aparecerá aquí tu evolución personal.',
                )
              else
                for (final item in _historial.take(10)) ...[
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      title: Text(
                        '${item['dsl_estimado'] is num ? (item['dsl_estimado'] as num).toStringAsFixed(1) : (item['dsl_estimado'] ?? '—')} DSL',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        '${_formatoFecha(item['fecha'])} · ${item['recomendacion'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: FatigueIndicator(
                        level: FatigueLevel.fromRaw(item['nivel_fatiga']),
                        compact: true,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FatigaResultadoScreen(
                              resultado: item,
                              jugadorNombre: nombre,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonalStatPill extends StatelessWidget {
  const _PersonalStatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
