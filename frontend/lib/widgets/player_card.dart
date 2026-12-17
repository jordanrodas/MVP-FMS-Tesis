import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'fatigue_indicator.dart';

/// Tarjeta reutilizable de jugador para listas y vistas maestro-detalle.
/// Usa iniciales cuando no existe fotografía y omite campos no registrados.
class PlayerCard extends StatelessWidget {
  const PlayerCard({
    super.key,
    required this.jugador,
    this.latestFatigueLevel,
    this.onTap,
    this.onEdit,
    this.onToggleActive,
    this.selected = false,
  });

  final Map<String, dynamic> jugador;
  final FatigueLevel? latestFatigueLevel;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleActive;
  final bool selected;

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
    final id = jugador['id'];
    final nombre = (jugador['nombre'] as String? ?? '').trim();
    final edad = jugador['edad'];
    final posicion = (jugador['posicion'] as String? ?? '').trim();
    final peso = jugador['peso'];
    final talla = jugador['talla'];
    final activo = jugador['activo'] == 1 || jugador['activo'] == true;

    final meta = <String>[
      if (id != null) 'ID $id',
      if (edad != null) '$edad años',
      if (peso != null) '$peso kg',
      if (talla != null) '$talla m',
    ];

    return Card(
      color: selected ? AppColors.surfaceElevated : AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(
          color: selected ? AppColors.primaryLime : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: activo
                        ? AppColors.primaryLime.withValues(alpha: 0.16)
                        : AppColors.inputFill,
                    child: Text(
                      _initials(nombre),
                      style: TextStyle(
                        color: activo
                            ? AppColors.primaryLime
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nombre.isEmpty ? 'Jugador sin nombre' : nombre,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          posicion.isNotEmpty ? posicion : 'Posición sin registrar',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  _StatusBadge(active: activo),
                ],
              ),
              if (meta.isNotEmpty || latestFatigueLevel != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final item in meta)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.inputFill,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          item,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    if (latestFatigueLevel != null)
                      FatigueIndicator(
                        level: latestFatigueLevel!,
                        compact: true,
                      ),
                  ],
                ),
              ],
              if (onEdit != null || onToggleActive != null) ...[
                const SizedBox(height: AppSpacing.sm),
                const Divider(),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (onEdit != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Editar'),
                        onPressed: onEdit,
                      ),
                    if (onToggleActive != null)
                      OutlinedButton.icon(
                        icon: Icon(
                          activo
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          size: 18,
                          color: activo
                              ? AppColors.fatigueHigh
                              : AppColors.fatigueLow,
                        ),
                        label: Text(activo ? 'Desactivar' : 'Activar'),
                        onPressed: onToggleActive,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.fatigueLow : AppColors.fatigueHigh;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.check_circle : Icons.cancel,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            active ? 'Activo' : 'Inactivo',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
