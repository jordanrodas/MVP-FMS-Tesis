import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'admin_usuarios_screen.dart';
import 'fatiga_historial_screen.dart';
import 'fatiga_input_screen.dart';
import 'jugadores_screen.dart';
import 'supervivencia_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _loadingSummary = true;
  String? _summaryError;
  int _usuariosCount = 0;
  int _jugadoresCount = 0;
  Map<String, dynamic>? _modeloInfo;
  bool _trainingModel = false;

  @override
  void initState() {
    super.initState();
    _cargarResumen();
  }

  Future<void> _cargarResumen() async {
    setState(() {
      _loadingSummary = true;
      _summaryError = null;
    });
    try {
      final results = await Future.wait([
        ApiService.listarUsuarios(),
        ApiService.listarJugadores(),
      ]);
      Map<String, dynamic>? modelo;
      try {
        modelo = await ApiService.obtenerModeloInfo();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _usuariosCount = results[0].length;
        _jugadoresCount = results[1].length;
        _modeloInfo = modelo;
        _loadingSummary = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _summaryError = e.toString().replaceFirst('Exception: ', '');
        _loadingSummary = false;
      });
    }
  }

  void _cerrarSesion() {
    AuthSession.cerrarSesion();
    Navigator.pushReplacementNamed(context, '/login');
  }

  Future<void> _abrirDetalleModelo() async {
    Map<String, dynamic>? info = _modeloInfo;
    String? err;
    if (info == null) {
      try {
        info = await ApiService.obtenerModeloInfo();
      } catch (e) {
        err = e.toString().replaceFirst('Exception: ', '');
      }
    }
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Estado del modelo predictivo',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (err != null)
                  Text(
                    'No se pudo obtener la información del modelo: $err',
                    style: const TextStyle(color: AppColors.fatigueHigh),
                  )
                else if (info == null || info.isEmpty)
                  Text(
                    'Sin información reportada por /modelo-info.',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  )
                else
                  for (final entry in info.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              entry.key,
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            flex: 3,
                            child: Text(
                              '${entry.value}',
                              style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                    ),
                const SizedBox(height: AppSpacing.md),
                ElevatedButton.icon(
                  onPressed: _trainingModel
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          _confirmarEntrenamiento();
                        },
                  icon: const Icon(Icons.model_training_rounded),
                  label: const Text('Reentrenar modelo'),
                ),
                const SizedBox(height: AppSpacing.xs),
                OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cerrar'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmarEntrenamiento() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reentrenar modelo de fatiga'),
        content: const Text(
          'Esta acción ejecutará POST /entrenar-modelo en el servidor y puede tardar hasta 2 minutos. ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Entrenar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _trainingModel = true);
    try {
      await ApiService.entrenarModelo();
      await _cargarResumen();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Modelo entrenado correctamente')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _trainingModel = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final username = AuthSession.obtenerUsername() ?? 'Administrador';
    final version = _modeloInfo?['modelo_version']?.toString() ??
        _modeloInfo?['version']?.toString() ??
        'Consultar';

    return Scaffold(
      appBar: FmsAppBar(
        title: 'FatigueMetricSoccer',
        roleLabel: 'Admin',
        showSessionActions: true,
        onLogout: _cerrarSesion,
        extraActions: [
          IconButton(
            tooltip: 'Actualizar resumen',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _cargarResumen,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _cargarResumen,
        color: AppColors.primaryLime,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ResponsiveContentContainer(
            maxWidth: 960,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLime.withValues(alpha: 0.16),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(
                              color:
                                  AppColors.primaryLime.withValues(alpha: 0.5),
                            ),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings_outlined,
                            color: AppColors.primaryLime,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Panel Administrador · $username',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Administración de cuentas, jugadores y modelo ML',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_loadingSummary)
                  const LinearProgressIndicator(color: AppColors.primaryLime)
                else if (_summaryError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: FmsNoticeBanner(
                      badge: 'Resumen',
                      title: 'Sin conexión al servidor',
                      message: _summaryError!,
                      accentColor: AppColors.fatigueModerate,
                      icon: Icons.cloud_off_rounded,
                    ),
                  )
                else ...[
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 600;
                      final kpis = [
                        MetricCard(
                          title: 'Usuarios del sistema',
                          value: '$_usuariosCount',
                          icon: Icons.manage_accounts_outlined,
                          accentColor: AppColors.primaryLime,
                        ),
                        MetricCard(
                          title: 'Jugadores registrados',
                          value: '$_jugadoresCount',
                          icon: Icons.groups_rounded,
                          accentColor: AppColors.infoBlue,
                        ),
                        MetricCard(
                          title: 'Modelo ML',
                          value: version,
                          icon: Icons.memory_rounded,
                          accentColor: AppColors.fatigueModerate,
                        ),
                      ];
                      if (wide) {
                        return Row(
                          children: [
                            for (int i = 0; i < kpis.length; i++) ...[
                              Expanded(child: kpis[i]),
                              if (i < kpis.length - 1)
                                const SizedBox(width: AppSpacing.sm),
                            ],
                          ],
                        );
                      }
                      return Column(
                        children: [
                          for (final k in kpis) ...[
                            k,
                            const SizedBox(height: AppSpacing.xs),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Text(
                  'Módulos de administración',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final twoCols = constraints.maxWidth >= 600;
                    final cards = [
                      _AdminNavCard(
                        icon: Icons.group_outlined,
                        title: 'Gestionar usuarios',
                        description:
                            'Crear, editar, filtrar roles y cambiar contraseñas',
                        color: AppColors.primaryLime,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminUsuariosScreen(),
                          ),
                        ),
                      ),
                      _AdminNavCard(
                        icon: Icons.people_outline_rounded,
                        title: 'Gestionar jugadores',
                        description:
                            'Administrar fichas deportivas y estado activo',
                        color: AppColors.infoBlue,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const JugadoresScreen(),
                          ),
                        ),
                      ),
                      _AdminNavCard(
                        icon: Icons.monitor_heart_outlined,
                        title: 'Predicción de fatiga',
                        description:
                            'Ejecutar estimación de carga con 33 variables',
                        color: AppColors.fatigueModerate,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FatigaInputScreen(),
                          ),
                        ),
                      ),
                      _AdminNavCard(
                        icon: Icons.history_rounded,
                        title: 'Historial de fatiga',
                        description:
                            'Consultar todas las predicciones registradas',
                        color: AppColors.infoBlue,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FatigaHistorialScreen(),
                          ),
                        ),
                      ),
                      _AdminNavCard(
                        icon: Icons.model_training_rounded,
                        title: 'Modelo',
                        description: _trainingModel
                            ? 'Entrenando modelo en el servidor...'
                            : 'Información y reentrenamiento del modelo de fatiga',
                        color: AppColors.primaryLime,
                        onTap: _abrirDetalleModelo,
                      ),
                      _AdminNavCard(
                        icon: Icons.science_outlined,
                        title: 'Análisis de supervivencia',
                        description:
                            'Módulo experimental (no disponible en API)',
                        color: AppColors.experimentalPurple,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SupervivenciaScreen(),
                          ),
                        ),
                      ),
                    ];
                    if (!twoCols) {
                      return Column(
                        children: [
                          for (final c in cards) ...[
                            c,
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      );
                    }
                    final itemWidth =
                        (constraints.maxWidth - AppSpacing.sm) / 2;
                    return Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: cards
                          .map((c) => SizedBox(width: itemWidth, child: c))
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminNavCard extends StatelessWidget {
  const _AdminNavCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
