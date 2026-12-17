import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';

/// Pantalla 09: Análisis de supervivencia (Experimental / no disponible en API).
class SupervivenciaScreen extends StatelessWidget {
  const SupervivenciaScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      child: ResponsiveContentContainer(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const FmsNoticeBanner(
              badge: 'Experimental',
              title: 'Módulo de supervivencia no disponible',
              message:
                  'El cliente Flutter actual (ApiService) no cuenta con endpoints para recuperar curvas de supervivencia ni estimaciones temporales de riesgo. Esta vista permanece informativa y no simula curvas ni convierte la puntuación DSL en probabilidad de supervivencia.',
              accentColor: AppColors.experimentalPurple,
              icon: Icons.science_outlined,
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.experimentalPurple
                                .withValues(alpha: 0.14),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(
                              color: AppColors.experimentalPurple
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: const Icon(
                            Icons.timeline_rounded,
                            color: AppColors.experimentalPurple,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Curva de supervivencia (Kaplan-Meier / Cox)',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Estado actual: No disponible en producción',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      height: 170,
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundSecondary,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.show_chart_rounded,
                            size: 36,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Sin datos temporales validados para graficar',
                            style: Theme.of(context).textTheme.titleSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Dependencia documentada: endpoint de supervivencia en backend y método correspondiente en ApiService.',
                            style: Theme.of(context).textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (!embedded) ...[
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
          ],
        ),
      ),
    );

    if (embedded) return content;

    return Scaffold(
      appBar: const FmsAppBar(
        title: 'Análisis de supervivencia',
        roleLabel: 'Experimental',
      ),
      body: content,
    );
  }
}
