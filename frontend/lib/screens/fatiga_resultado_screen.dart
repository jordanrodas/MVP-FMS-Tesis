import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/dsl_charts.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/responsive_layout.dart';

/// Pantalla unificada para los tres niveles devueltos por el servidor
/// (07A Bajo, 07B Moderado, 07C Alto) más el estado "Sin datos", con el medidor
/// semicircular de Stitch.
class FatigaResultadoScreen extends StatelessWidget {
  const FatigaResultadoScreen({
    super.key,
    required this.resultado,
    this.jugadorNombre,
  });

  final Map<String, dynamic> resultado;
  final String? jugadorNombre;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FmsAppBar(title: 'Resultado de fatiga'),
      body: SingleChildScrollView(
        child: ResponsiveContentContainer(
          maxWidth: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FatigaResultadoView(
                resultado: resultado,
                jugadorNombre: jugadorNombre,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('Volver'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Componente único que renderiza los estados Bajo, Moderado, Alto y Sin datos
/// a partir de la respuesta real del backend sin imponer umbrales en cliente.
class FatigaResultadoView extends StatelessWidget {
  const FatigaResultadoView({
    super.key,
    required this.resultado,
    this.jugadorNombre,
  });

  final Map<String, dynamic> resultado;
  final String? jugadorNombre;

  double? _parseDslNum(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  String _formatDsl(dynamic raw) {
    if (raw == null) return 'Sin datos';
    if (raw is num) return raw.toStringAsFixed(2);
    final parsed = num.tryParse(raw.toString());
    if (parsed != null) return parsed.toStringAsFixed(2);
    return raw.toString();
  }

  String _formatText(dynamic raw, {String fallback = 'Sin datos'}) {
    if (raw == null) return fallback;
    final text = raw.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _statusHeadline(FatigueLevel level) {
    switch (level) {
      case FatigueLevel.low:
        return 'Carga física asimilada';
      case FatigueLevel.moderate:
        return 'Carga física intermedia';
      case FatigueLevel.high:
        return 'Carga física elevada';
      case FatigueLevel.unknown:
        return 'Sin datos de predicción';
    }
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final level = FatigueLevel.fromRaw(resultado['nivel_fatiga']);
    final dslNum = _parseDslNum(resultado['dsl_estimado']);
    final dslText = _formatDsl(resultado['dsl_estimado']);
    final recomendacion = _formatText(
      resultado['recomendacion'],
      fallback: 'Sin datos: no se recibió recomendación técnica del servidor.',
    );
    final version = _formatText(resultado['modelo_version']);
    final fecha = resultado['fecha']?.toString();
    final effectiveJugador =
        jugadorNombre ?? resultado['jugador_nombre']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (effectiveJugador != null && effectiveJugador.trim().isNotEmpty) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: level.containerColor,
                    child: Text(
                      _initials(effectiveJugador),
                      style: TextStyle(
                        color: level.onContainerColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          effectiveJugador,
                          style: textTheme.titleMedium,
                        ),
                        if (fecha != null && fecha.trim().isNotEmpty)
                          Text(
                            'Sesión: ${fecha.length >= 16 ? fecha.substring(0, 16).replaceAll('T', ' ') : fecha}',
                            style: textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  FatigueIndicator(level: level, compact: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            side: BorderSide(
              color: level.color.withValues(alpha: 0.55),
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'DSL ESTIMADO (DYNAMIC STRESS LOAD)',
                  style: textTheme.labelMedium?.copyWith(letterSpacing: 0.8),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                DslSemiCircleGauge(
                  dslValue: dslNum,
                  level: level,
                  dslDisplay: dslText,
                ),
                const SizedBox(height: AppSpacing.sm),
                FatigueIndicator(level: level),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(level.icon, color: level.color, size: 18),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        _statusHeadline(level),
                        style: textTheme.titleMedium?.copyWith(
                          color: level.color,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Puntuación de carga dinámica de sesión (no representa porcentaje).',
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        MetricCard(
          title: 'Recomendación técnica',
          value: recomendacion,
          icon: Icons.lightbulb_outline_rounded,
          accentColor: level.color,
        ),
        const SizedBox(height: AppSpacing.sm),
        MetricCard(
          title: 'Versión del modelo',
          value: version,
          icon: Icons.memory_rounded,
          accentColor: AppColors.infoBlue,
          subtitle: 'Nivel asignado directamente por el modelo del servidor',
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Esta predicción es una herramienta de apoyo y no sustituye el criterio profesional del entrenador ni del cuerpo médico.',
          style: textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
