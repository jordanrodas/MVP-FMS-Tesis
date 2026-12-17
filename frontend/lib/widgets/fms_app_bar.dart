import 'package:flutter/material.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Barra superior uniforme para las pantallas de FMS con rol, usuario y cierre
/// de sesión opcional.
class FmsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FmsAppBar({
    super.key,
    required this.title,
    this.roleLabel,
    this.showSessionActions = false,
    this.onLogout,
    this.extraActions,
  });

  final String title;
  final String? roleLabel;
  final bool showSessionActions;
  final VoidCallback? onLogout;
  final List<Widget>? extraActions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 1);

  void _defaultLogout(BuildContext context) {
    AuthSession.cerrarSesion();
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final username = AuthSession.obtenerUsername() ?? '';

    return AppBar(
      title: Row(
        children: [
          Flexible(
            child: Text(
              title,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (roleLabel != null && roleLabel!.isNotEmpty) ...[
            const SizedBox(width: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryLime.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(
                  color: AppColors.primaryLime.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                roleLabel!,
                style: const TextStyle(
                  color: AppColors.primaryLime,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        ...?extraActions,
        if (showSessionActions) ...[
          if (username.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    username,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Cerrar sesión',
            onPressed: onLogout ?? () => _defaultLogout(context),
          ),
        ],
      ],
    );
  }
}
