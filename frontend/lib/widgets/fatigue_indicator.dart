import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Niveles de fatiga devueltos por el servidor, más estado sin datos.
enum FatigueLevel {
  low,
  moderate,
  high,
  unknown;

  static FatigueLevel fromRaw(dynamic raw) {
    final normalized = raw?.toString().trim().toLowerCase() ?? '';
    switch (normalized) {
      case 'bajo':
        return FatigueLevel.low;
      case 'moderado':
        return FatigueLevel.moderate;
      case 'alto':
        return FatigueLevel.high;
      default:
        return FatigueLevel.unknown;
    }
  }

  String get label {
    switch (this) {
      case FatigueLevel.low:
        return 'Bajo';
      case FatigueLevel.moderate:
        return 'Moderado';
      case FatigueLevel.high:
        return 'Alto';
      case FatigueLevel.unknown:
        return 'Sin datos';
    }
  }

  Color get color {
    switch (this) {
      case FatigueLevel.low:
        return AppColors.fatigueLow;
      case FatigueLevel.moderate:
        return AppColors.fatigueModerate;
      case FatigueLevel.high:
        return AppColors.fatigueHigh;
      case FatigueLevel.unknown:
        return AppColors.fatigueUnknown;
    }
  }

  Color get containerColor {
    switch (this) {
      case FatigueLevel.low:
        return AppColors.fatigueLowContainer;
      case FatigueLevel.moderate:
        return AppColors.fatigueModerateContainer;
      case FatigueLevel.high:
        return AppColors.fatigueHighContainer;
      case FatigueLevel.unknown:
        return AppColors.fatigueUnknownContainer;
    }
  }

  Color get onContainerColor {
    switch (this) {
      case FatigueLevel.low:
        return AppColors.fatigueLow;
      case FatigueLevel.moderate:
        return AppColors.fatigueModerate;
      case FatigueLevel.high:
        return AppColors.fatigueHighOnContainer;
      case FatigueLevel.unknown:
        return AppColors.textSecondary;
    }
  }

  IconData get icon {
    switch (this) {
      case FatigueLevel.low:
        return Icons.check_circle_outline;
      case FatigueLevel.moderate:
        return Icons.warning_amber_rounded;
      case FatigueLevel.high:
        return Icons.error_outline;
      case FatigueLevel.unknown:
        return Icons.help_outline;
    }
  }

  /// Número de tarjetas arbitrales verticales activas para distinguir el nivel
  /// sin depender exclusivamente del color.
  int get activeCards {
    switch (this) {
      case FatigueLevel.low:
        return 1;
      case FatigueLevel.moderate:
        return 2;
      case FatigueLevel.high:
        return 3;
      case FatigueLevel.unknown:
        return 0;
    }
  }
}

/// Indicador visual inspirado en las tarjetas arbitrales de fútbol (Stitch):
/// rectángulos verticales + icono + etiqueta legible sobre contenedor semántico.
class FatigueIndicator extends StatelessWidget {
  const FatigueIndicator({
    super.key,
    required this.level,
    this.compact = false,
  });

  final FatigueLevel level;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = level.color;
    final onContainer = level.onContainerColor;
    final cardWidth = compact ? 7.0 : 9.0;
    final cardHeight = compact ? 14.0 : 18.0;

    return Semantics(
      label: 'Nivel de fatiga: ${level.label}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
          vertical: compact ? AppSpacing.xxs + 1 : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: level.containerColor,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                final isActive = index < level.activeCards;
                return Padding(
                  padding: EdgeInsets.only(right: index < 2 ? 2.5 : 0),
                  child: Container(
                    width: cardWidth,
                    height: cardHeight,
                    decoration: BoxDecoration(
                      color: isActive ? color : AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(2.5),
                      border: Border.all(
                        color: isActive ? color : AppColors.border,
                        width: 1,
                      ),
                    ),
                  ),
                );
              }),
            ),
            SizedBox(width: compact ? 6 : 8),
            Icon(
              level.icon,
              size: compact ? 14 : 17,
              color: onContainer,
            ),
            const SizedBox(width: 4),
            Text(
              level.label,
              style: TextStyle(
                color: onContainer,
                fontSize: compact ? 12 : 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
