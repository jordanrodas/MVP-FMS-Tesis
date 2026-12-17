import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/metric_card.dart';
import '../widgets/player_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'fatiga_historial_screen.dart';
import 'fatiga_input_screen.dart';
import 'jugador_detalle_screen.dart';
import 'jugadores_screen.dart';
import 'supervivencia_screen.dart';

/// Pantallas 02 (Inicio Entrenador móvil) y 13 (Vista Tablet en Campo)
/// compartiendo estado, datos y permisos del rol profesor.
class ProfesorDashboardScreen extends StatefulWidget {
  const ProfesorDashboardScreen({super.key});

  @override
  State<ProfesorDashboardScreen> createState() =>
      _ProfesorDashboardScreenState();
}

class _ProfesorDashboardScreenState extends State<ProfesorDashboardScreen> {
  int _tabIndex = 0;
  bool _loading = true;
  String? _summaryError;

  List<Map<String, dynamic>> _jugadores = [];
  List<Map<String, dynamic>> _historial = [];
  Map<String, dynamic>? _selectedJugador;

  @override
  void initState() {
    super.initState();
    _cargarResumen();
  }

  Future<void> _cargarResumen() async {
    setState(() {
      _loading = true;
      _summaryError = null;
    });
    try {
      final results = await Future.wait([
        ApiService.listarJugadores(),
        ApiService.obtenerHistorialFatiga(),
      ]);
      if (!mounted) return;
      final jugadores = results[0].cast<Map<String, dynamic>>();
      final historial = results[1] as List<Map<String, dynamic>>;
      setState(() {
        _jugadores = jugadores;
        _historial = historial;
        if (_selectedJugador == null && jugadores.isNotEmpty) {
          _selectedJugador = jugadores.first;
        } else if (_selectedJugador != null) {
          final currentId = _selectedJugador!['id'];
          final match = jugadores.where((j) => j['id'] == currentId).toList();
          _selectedJugador = match.isNotEmpty
              ? match.first
              : (jugadores.isNotEmpty ? jugadores.first : null);
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _summaryError = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _cerrarSesion() {
    AuthSession.cerrarSesion();
    Navigator.pushReplacementNamed(context, '/login');
  }

  FatigueLevel? _latestForPlayer(int? jugadorId) {
    if (jugadorId == null) return null;
    for (final item in _historial) {
      if (item['jugador_id'] == jugadorId) {
        return FatigueLevel.fromRaw(item['nivel_fatiga']);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobile: (ctx) => _buildMobileScaffold(ctx),
      tablet: (ctx) => _buildTabletScaffold(ctx),
    );
  }

  Widget _buildMobileScaffold(BuildContext context) {
    final mobileIndex = _tabIndex > 3 ? 0 : _tabIndex;
    final pages = [
      _buildOverviewMobile(context),
      const JugadoresScreen(embedded: true),
      const FatigaInputScreen(embedded: true),
      const FatigaHistorialScreen(embedded: true),
    ];

    return Scaffold(
      appBar: FmsAppBar(
        title: 'FatigueMetricSoccer',
        roleLabel: 'Entrenador',
        showSessionActions: true,
        onLogout: _cerrarSesion,
      ),
      body: SafeArea(child: pages[mobileIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: mobileIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Jugadores',
          ),
          NavigationDestination(
            icon: Icon(Icons.monitor_heart_outlined),
            selectedIcon: Icon(Icons.monitor_heart_rounded),
            label: 'Evaluar',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Historial',
          ),
        ],
      ),
    );
  }

  Widget _buildTabletScaffold(BuildContext context) {
    final pages = [
      _buildTabletFieldOverview(context),
      _buildTabletPlayersSplit(context),
      const FatigaInputScreen(embedded: true),
      const FatigaHistorialScreen(embedded: true),
      const SupervivenciaScreen(embedded: true),
    ];

    return Scaffold(
      appBar: FmsAppBar(
        title: 'FMS · Vista en Campo',
        roleLabel: 'Entrenador',
        showSessionActions: true,
        onLogout: _cerrarSesion,
        extraActions: [
          IconButton(
            tooltip: 'Actualizar datos',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _cargarResumen,
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: _tabIndex,
              labelType: NavigationRailLabelType.all,
              onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: Text('Campo'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.groups_outlined),
                  selectedIcon: Icon(Icons.groups_rounded),
                  label: Text('Jugadores'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.monitor_heart_outlined),
                  selectedIcon: Icon(Icons.monitor_heart_rounded),
                  label: Text('Evaluar'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.history_rounded),
                  selectedIcon: Icon(Icons.history_rounded),
                  label: Text('Historial'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.science_outlined),
                  selectedIcon: Icon(Icons.science_rounded),
                  label: Text('Superviv.'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: pages[_tabIndex]),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewMobile(BuildContext context) {
    final activePlayers = _jugadores
        .where((j) => j['activo'] == 1 || j['activo'] == true)
        .length;
    final highAlerts = _historial
        .where((h) => FatigueLevel.fromRaw(h['nivel_fatiga']) == FatigueLevel.high)
        .length;

    return RefreshIndicator(
      onRefresh: _cargarResumen,
      color: AppColors.primaryLime,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildWelcomeHeader(context),
          const SizedBox(height: AppSpacing.md),
          if (_loading)
            const LinearProgressIndicator(color: AppColors.primaryLime)
          else if (_summaryError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: FmsNoticeBanner(
                badge: 'Conexión',
                title: 'Resumen no disponible',
                message: _summaryError!,
                accentColor: AppColors.fatigueModerate,
                icon: Icons.cloud_off_rounded,
              ),
            ),
          if (!_loading && _summaryError == null) ...[
            MetricCard(
              title: 'Plantilla activa',
              value: '$activePlayers / ${_jugadores.length} jugadores',
              icon: Icons.groups_rounded,
              accentColor: AppColors.primaryLime,
              subtitle: 'Jugadores habilitados para seguimiento',
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: MetricCard(
                    title: 'Evaluaciones',
                    value: '${_historial.length}',
                    icon: Icons.analytics_outlined,
                    accentColor: AppColors.infoBlue,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: MetricCard(
                    title: 'Nivel alto',
                    value: '$highAlerts',
                    icon: Icons.warning_amber_rounded,
                    accentColor: AppColors.fatigueHigh,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Text(
            'Acciones principales',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ActionCard(
            icon: Icons.groups_rounded,
            title: 'Mis jugadores',
            subtitle: 'Consultar plantilla, perfiles y registro de futbolistas',
            accentColor: AppColors.primaryLime,
            onTap: () => setState(() => _tabIndex = 1),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ActionCard(
            icon: Icons.monitor_heart_outlined,
            title: 'Evaluación física y predicción',
            subtitle: 'Capturar 33 variables o ejecutar prueba de estimación DSL',
            accentColor: AppColors.fatigueModerate,
            onTap: () => setState(() => _tabIndex = 2),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ActionCard(
            icon: Icons.history_rounded,
            title: 'Historial de fatiga',
            subtitle: 'Revisar estimaciones anteriores del equipo',
            accentColor: AppColors.infoBlue,
            onTap: () => setState(() => _tabIndex = 3),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ActionCard(
            icon: Icons.science_outlined,
            title: 'Análisis de supervivencia',
            subtitle: 'Sección experimental (requiere endpoint de supervivencia)',
            accentColor: AppColors.experimentalPurple,
            badge: 'Experimental',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupervivenciaScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletFieldOverview(BuildContext context) {
    final activePlayers = _jugadores
        .where((j) => j['activo'] == 1 || j['activo'] == true)
        .length;
    final highAlerts = _historial
        .where((h) => FatigueLevel.fromRaw(h['nivel_fatiga']) == FatigueLevel.high)
        .length;

    return Row(
      children: [
        Expanded(
          flex: 5,
          child: RefreshIndicator(
            onRefresh: _cargarResumen,
            color: AppColors.primaryLime,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _buildWelcomeHeader(context),
                const SizedBox(height: AppSpacing.md),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final kpis = [
                      MetricCard(
                        title: 'Jugadores activos',
                        value: '$activePlayers/${_jugadores.length}',
                        icon: Icons.groups_rounded,
                        accentColor: AppColors.primaryLime,
                      ),
                      MetricCard(
                        title: 'Evaluaciones',
                        value: '${_historial.length}',
                        icon: Icons.analytics_outlined,
                        accentColor: AppColors.infoBlue,
                      ),
                      MetricCard(
                        title: 'Alertas altas',
                        value: '$highAlerts',
                        icon: Icons.warning_amber_rounded,
                        accentColor: AppColors.fatigueHigh,
                      ),
                    ];
                    final cols = constraints.maxWidth >= 560
                        ? 3
                        : (constraints.maxWidth >= 340 ? 2 : 1);
                    if (cols == 1) {
                      return Column(
                        children: [
                          for (final k in kpis) ...[
                            k,
                            const SizedBox(height: AppSpacing.xs),
                          ],
                        ],
                      );
                    }
                    final itemWidth = (constraints.maxWidth -
                            AppSpacing.sm * (cols - 1)) /
                        cols;
                    return Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: kpis
                          .map((k) => SizedBox(width: itemWidth, child: k))
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => setState(() => _tabIndex = 2),
                      icon: const Icon(Icons.monitor_heart_outlined),
                      label: const Text('Nueva evaluación (33 vars)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _tabIndex = 3),
                      icon: const Icon(Icons.history_rounded),
                      label: const Text('Ver historial'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _tabIndex = 4),
                      icon: const Icon(Icons.science_outlined),
                      label: const Text('Supervivencia (Exp.)'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Plantilla en campo',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_loading)
                  const FmsLoadingView(message: 'Cargando plantilla...')
                else if (_summaryError != null)
                  FmsErrorView(message: _summaryError!, onRetry: _cargarResumen)
                else if (_jugadores.isEmpty)
                  const FmsEmptyView(
                    icon: Icons.groups_outlined,
                    title: 'Sin jugadores registrados',
                    description:
                        'Ve a la pestaña Jugadores para registrar el primer futbolista.',
                  )
                else
                  for (final j in _jugadores) ...[
                    PlayerCard(
                      jugador: j,
                      latestFatigueLevel: _latestForPlayer(j['id'] as int?),
                      selected: _selectedJugador?['id'] == j['id'],
                      onTap: () => setState(() => _selectedJugador = j),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 6,
          child: _selectedJugador == null
              ? const FmsEmptyView(
                  icon: Icons.touch_app_outlined,
                  title: 'Selecciona un jugador',
                  description:
                      'Elige un futbolista de la lista izquierda para revisar su perfil y última fatiga en campo.',
                )
              : JugadorDetalleScreen(
                  jugadorId: _selectedJugador!['id'] as int,
                  initialJugador: _selectedJugador,
                  embedded: true,
                  onJugadorChanged: _cargarResumen,
                ),
        ),
      ],
    );
  }

  Widget _buildTabletPlayersSplit(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: JugadoresScreen(
            embedded: true,
            selectedJugadorId: _selectedJugador?['id'] as int?,
            onSelectJugador: (j) => setState(() => _selectedJugador = j),
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 6,
          child: _selectedJugador == null
              ? const FmsEmptyView(
                  icon: Icons.person_search_outlined,
                  title: 'Detalle del jugador',
                  description:
                      'Selecciona un jugador para inspeccionar su perfil y sus evaluaciones.',
                )
              : JugadorDetalleScreen(
                  jugadorId: _selectedJugador!['id'] as int,
                  initialJugador: _selectedJugador,
                  embedded: true,
                  onJugadorChanged: _cargarResumen,
                ),
        ),
      ],
    );
  }

  Widget _buildWelcomeHeader(BuildContext context) {
    final username = AuthSession.obtenerUsername() ?? 'Entrenador';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primaryLime.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(
                  color: AppColors.primaryLime.withValues(alpha: 0.5),
                ),
              ),
              child: const Icon(
                Icons.sports_rounded,
                color: AppColors.primaryLime,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Panel de control · $username',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Seguimiento de carga física y estimación DSL',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final VoidCallback onTap;
  final String? badge;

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
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(icon, color: accentColor),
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
                            title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.16),
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusPill),
                            ),
                            child: Text(
                              badge!,
                              style: TextStyle(
                                color: accentColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
