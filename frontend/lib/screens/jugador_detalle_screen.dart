import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'fatiga_input_screen.dart';
import 'fatiga_resultado_screen.dart';
import 'jugador_form_screen.dart';

/// Pantalla 04: Perfil del jugador consultado por profesor o administrador.
class JugadorDetalleScreen extends StatefulWidget {
  const JugadorDetalleScreen({
    super.key,
    required this.jugadorId,
    this.initialJugador,
    this.embedded = false,
    this.onJugadorChanged,
  });

  final int jugadorId;
  final Map<String, dynamic>? initialJugador;
  final bool embedded;
  final VoidCallback? onJugadorChanged;

  @override
  State<JugadorDetalleScreen> createState() => _JugadorDetalleScreenState();
}

class _JugadorDetalleScreenState extends State<JugadorDetalleScreen> {
  Map<String, dynamic>? _jugador;
  List<Map<String, dynamic>> _historial = [];
  bool _loading = true;
  String? _error;
  int _selectedSection = 0; // 0: Resumen, 1: Historial

  @override
  void initState() {
    super.initState();
    _jugador = widget.initialJugador;
    _cargarDetalle();
  }

  @override
  void didUpdateWidget(covariant JugadorDetalleScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jugadorId != widget.jugadorId) {
      _jugador = widget.initialJugador;
      _cargarDetalle();
    }
  }

  Future<void> _cargarDetalle() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.obtenerJugadorPorId(widget.jugadorId),
        ApiService.obtenerHistorialFatigaPorJugador(widget.jugadorId),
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

  Future<void> _editarJugador() async {
    if (_jugador == null) return;
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JugadorFormScreen(jugador: _jugador),
      ),
    );
    if (updated == true) {
      await _cargarDetalle();
      widget.onJugadorChanged?.call();
    }
  }

  Future<void> _toggleEstado() async {
    if (_jugador == null) return;
    final activo = _jugador!['activo'] == 1 || _jugador!['activo'] == true;
    try {
      await ApiService.cambiarEstadoJugador(
        id: widget.jugadorId,
        activo: !activo,
      );
      await _cargarDetalle();
      widget.onJugadorChanged?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _evaluarFatiga() async {
    final nombre = _jugador?['nombre']?.toString();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FatigaInputScreen(
          initialJugadorId: widget.jugadorId,
          initialJugadorNombre: nombre,
        ),
      ),
    );
    _cargarDetalle();
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _formatoFecha(dynamic fecha) {
    if (fecha == null) return 'Sin fecha';
    final s = fecha.toString();
    return s.length >= 16 ? s.substring(0, 16).replaceAll('T', ' ') : s;
  }

  @override
  Widget build(BuildContext context) {
    final content = _buildContent(context);
    if (widget.embedded) return content;

    return Scaffold(
      appBar: FmsAppBar(
        title: _jugador?['nombre']?.toString() ?? 'Perfil del jugador',
      ),
      body: content,
    );
  }

  Widget _buildContent(BuildContext context) {
    if (_loading && _jugador == null) {
      return const FmsLoadingView(message: 'Cargando perfil del jugador...');
    }
    if (_error != null && _jugador == null) {
      return FmsErrorView(message: _error!, onRetry: _cargarDetalle);
    }
    final j = _jugador;
    if (j == null) {
      return const FmsEmptyView(
        icon: Icons.person_off_outlined,
        title: 'Jugador no disponible',
        description: 'No se encontró la información del jugador solicitado.',
      );
    }

    final nombre = (j['nombre']?.toString() ?? 'Jugador').trim();
    final posicion = (j['posicion']?.toString() ?? '').trim();
    final edad = j['edad'];
    final peso = j['peso'];
    final talla = j['talla'];
    final activo = j['activo'] == 1 || j['activo'] == true;

    final latest = _historial.isNotEmpty ? _historial.first : null;
    final latestLevel = latest != null
        ? FatigueLevel.fromRaw(latest['nivel_fatiga'])
        : FatigueLevel.unknown;
    final latestDsl = latest?['dsl_estimado'];
    final latestDslText = latestDsl is num
        ? latestDsl.toStringAsFixed(1)
        : (latestDsl?.toString() ?? 'Sin datos');
    final latestDateShort = latest != null && latest['fecha'] != null
        ? _formatoFecha(latest['fecha']).split(' ').first
        : 'Pend.';

    return RefreshIndicator(
      onRefresh: _cargarDetalle,
      color: AppColors.primaryLime,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ResponsiveContentContainer(
          maxWidth: 820,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: 140,
                      child: IgnorePointer(
                        child: CustomPaint(painter: _PitchMarkingsPainter()),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: AppColors.primaryContainer,
                                child: Text(
                                  _initials(nombre),
                                  style: const TextStyle(
                                    color: AppColors.primaryLime,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            nombre,
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineSmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${posicion.isNotEmpty ? posicion : 'Posición sin registrar'} · ID ${widget.jugadorId} · ${activo ? 'Activo' : 'Inactivo'}',
                                      style:
                                          Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              FatigueIndicator(
                                level: latestLevel,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const Divider(),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.lg,
                            runSpacing: AppSpacing.sm,
                            children: [
                              _MiniMeta(
                                label: 'Edad',
                                value: edad != null ? '$edad años' : 'Sin dato',
                              ),
                              _MiniMeta(
                                label: 'Peso',
                                value: peso != null ? '$peso kg' : 'Sin dato',
                              ),
                              _MiniMeta(
                                label: 'Talla',
                                value: talla != null ? '$talla m' : 'Sin dato',
                              ),
                              _MiniMeta(
                                label: 'Última eval.',
                                value: latestDateShort,
                                accent: AppColors.primaryLime,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _evaluarFatiga,
                                icon: const Icon(Icons.monitor_heart_outlined),
                                label: const Text('Evaluar fatiga'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _editarJugador,
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Editar'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _toggleEstado,
                                icon: Icon(
                                  activo
                                      ? Icons.pause_circle_outline
                                      : Icons.play_circle_outline,
                                ),
                                label: Text(activo ? 'Desactivar' : 'Activar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.backgroundSecondary,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _TabPill(
                        label: 'Resumen',
                        selected: _selectedSection == 0,
                        onTap: () => setState(() => _selectedSection = 0),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _TabPill(
                        label: 'Historial (${_historial.length})',
                        selected: _selectedSection == 1,
                        onTap: () => setState(() => _selectedSection = 1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    'No se pudo actualizar completamente: $_error',
                    style: const TextStyle(color: AppColors.fatigueHigh),
                  ),
                ),
              if (_selectedSection == 0) ...[
                MetricCard(
                  title: 'Última evaluación de fatiga',
                  value: latest != null ? '$latestDslText DSL' : 'Sin datos',
                  subtitle: latest != null
                      ? '${_formatoFecha(latest['fecha'])} · ${latest['recomendacion'] ?? ''}'
                      : 'Este jugador aún no tiene predicciones registradas.',
                  icon: Icons.speed_rounded,
                  accentColor: latestLevel.color,
                  trailing: FatigueIndicator(level: latestLevel, compact: true),
                ),
                if (latest != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  MetricCard(
                    title: 'Modelo utilizado',
                    value: latest['modelo_version']?.toString() ?? 'Sin datos',
                    icon: Icons.memory_rounded,
                    accentColor: AppColors.infoBlue,
                  ),
                ],
              ] else ...[
                if (_historial.isEmpty)
                  const FmsEmptyView(
                    icon: Icons.history_rounded,
                    title: 'Sin evaluaciones previas',
                    description:
                        'Usa "Evaluar fatiga" para registrar la primera estimación de este futbolista.',
                  )
                else
                  for (final item in _historial) ...[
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
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniMeta extends StatelessWidget {
  const _MiniMeta({
    required this.label,
    required this.value,
    this.accent,
  });

  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: accent ?? AppColors.textPrimary,
              ),
        ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLime : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? AppColors.onPrimaryDark
                : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _PitchMarkingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawRect(
      Rect.fromLTWH(32, 10, size.width - 40, size.height - 20),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - 60, size.height * 0.25, 52, size.height * 0.5),
      paint,
    );
    canvas.drawCircle(Offset(32, size.height / 2), 28, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
