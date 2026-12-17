import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/responsive_layout.dart';

/// Pantalla unificada para los tres niveles devueltos por el servidor
/// (07A Bajo, 07B Moderado, 07C Alto) más el estado "Sin datos".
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final level = FatigueLevel.fromRaw(resultado['nivel_fatiga']);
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
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            side: BorderSide(
              color: level.color.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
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
                          Text(
                            'Puntuación DSL estimada',
                            style: textTheme.labelMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            dslText,
                            style: textTheme.displaySmall?.copyWith(
                              color: level == FatigueLevel.unknown
                                  ? AppColors.textSecondary
                                  : level.color,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Puntuación de carga dinámica de sesión (DSL, no es porcentaje)',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FatigueIndicator(level: level),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Icon(level.icon, color: level.color, size: 20),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        _statusHeadline(level),
                        style: textTheme.titleMedium?.copyWith(
                          color: level.color,
                        ),
                      ),
                    ),
                  ],
                ),
                if (effectiveJugador != null &&
                    effectiveJugador.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Jugador: $effectiveJugador',
                    style: textTheme.bodyMedium,
                  ),
                ],
                if (fecha != null && fecha.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Fecha de registro: ${fecha.length >= 16 ? fecha.substring(0, 16).replaceAll('T', ' ') : fecha}',
                    style: textTheme.bodySmall,
                  ),
                ],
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
      ],
    );
  }
}
