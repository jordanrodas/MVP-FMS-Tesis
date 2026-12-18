import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/dsl_charts.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/player_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'fatiga_historial_screen.dart';
import 'fatiga_input_screen.dart';
import 'jugador_detalle_screen.dart';
import 'jugadores_screen.dart';
import 'supervivencia_screen.dart';

/// Pantallas 02 (Inicio Entrenador móvil) y 13 (Vista Tablet en Campo)
/// alineadas con Stitch, compartiendo estado, datos y permisos del rol profesor.
class ProfesorDashboardScreen extends StatefulWidget {
  const ProfesorDashboardScreen({super.key});

  @override
  State<ProfesorDashboardScreen> createState() =>
      _ProfesorDashboardScreenState();
}

class _ProfesorDashboardScreenState extends State<ProfesorDashboardScreen> {
  int _tabIndex = 0; // 0: Inicio, 1: Jugadores, 2: Evaluar, 3: Historial, 4: Supervivencia
  FatigueLevel? _playersFatigueFilter;
  bool _showAllSquadInTablet = false;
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

  Map<String, dynamic>? _latestEvalForPlayer(int? jugadorId) {
    if (jugadorId == null) return null;
    for (final item in _historial) {
      if (item['jugador_id'] == jugadorId) return item;
    }
    return null;
  }

  FatigueLevel _latestLevelForPlayer(int? jugadorId) {
    final latest = _latestEvalForPlayer(jugadorId);
    if (latest == null) return FatigueLevel.unknown;
    return FatigueLevel.fromRaw(latest['nivel_fatiga']);
  }

  ({int low, int moderate, int high}) _squadCounts() {
    int low = 0;
    int moderate = 0;
    int high = 0;
    for (final j in _jugadores) {
      final activo = j['activo'] == 1 || j['activo'] == true;
      if (!activo) continue;
      final level = _latestLevelForPlayer(j['id'] as int?);
      if (level == FatigueLevel.low) low++;
      if (level == FatigueLevel.moderate) moderate++;
      if (level == FatigueLevel.high) high++;
    }
    return (low: low, moderate: moderate, high: high);
  }

  List<Map<String, dynamic>> _priorityPlayers() {
    final list = _jugadores.where((j) {
      final activo = j['activo'] == 1 || j['activo'] == true;
      if (!activo) return false;
      final lvl = _latestLevelForPlayer(j['id'] as int?);
      return lvl == FatigueLevel.high || lvl == FatigueLevel.moderate;
    }).toList();

    list.sort((a, b) {
      final dslA =
          (_latestEvalForPlayer(a['id'] as int?)?['dsl_estimado'] as num?) ?? 0;
      final dslB =
          (_latestEvalForPlayer(b['id'] as int?)?['dsl_estimado'] as num?) ?? 0;
      return dslB.compareTo(dslA);
    });
    return list;
  }

  List<DslChartPoint> _recentBarPoints() {
    final points = <DslChartPoint>[];
    for (final item in _historial.take(6).toList().reversed) {
      final dsl = item['dsl_estimado'];
      if (dsl is num) {
        final rawDate = item['fecha']?.toString() ?? '';
        final label =
            rawDate.length >= 10 ? rawDate.substring(5, 10) : 'Ses.';
        points.add(
          DslChartPoint(
            label: label,
            dsl: dsl.toDouble(),
            level: FatigueLevel.fromRaw(item['nivel_fatiga']),
          ),
        );
      }
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      mobile: (ctx) => _buildMobileScaffold(ctx),
      tablet: (ctx) => _buildTabletScaffold(ctx),
    );
  }

  Widget _buildMobileScaffold(BuildContext context) {
    final pages = [
      _buildOverviewMobile(context),
      JugadoresScreen(
        embedded: true,
        initialFatigueFilter: _playersFatigueFilter,
      ),
      const FatigaInputScreen(embedded: true),
      const FatigaHistorialScreen(embedded: true),
      const SupervivenciaScreen(embedded: true),
    ];

    return Scaffold(
      appBar: FmsAppBar(
        title: 'FatigueMetricSoccer',
        roleLabel: 'Entrenador',
        showSessionActions: true,
        onLogout: _cerrarSesion,
      ),
      body: SafeArea(child: pages[_tabIndex]),
      bottomNavigationBar: _CoachBottomBar(
        currentIndex: _tabIndex,
        onSelect: (idx) => setState(() {
          if (idx != 1) _playersFatigueFilter = null;
          _tabIndex = idx;
        }),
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
    final counts = _squadCounts();
    final totalEvaluated = counts.low + counts.moderate + counts.high;
    final priority = _priorityPlayers();
    final bars = _recentBarPoints();
    final avgDsl = bars.isEmpty
        ? null
        : bars.map((b) => b.dsl).reduce((a, b) => a + b) / bars.length;

    return RefreshIndicator(
      onRefresh: _cargarResumen,
      color: AppColors.primaryLime,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildWelcomeHeader(context),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () => setState(() => _tabIndex = 2),
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: const Text('Nueva evaluación'),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    _playersFatigueFilter = null;
                    _tabIndex = 1;
                  }),
                  icon: const Icon(Icons.groups_rounded),
                  label: const Text('Mis jugadores'),
                ),
              ),
            ],
          ),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Resumen del plantel',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        '$totalEvaluated evaluados',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _SquadLevelTile(
                          level: FatigueLevel.low,
                          count: counts.low,
                          onTap: () => setState(() {
                            _playersFatigueFilter = FatigueLevel.low;
                            _tabIndex = 1;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _SquadLevelTile(
                          level: FatigueLevel.moderate,
                          count: counts.moderate,
                          onTap: () => setState(() {
                            _playersFatigueFilter = FatigueLevel.moderate;
                            _tabIndex = 1;
                          }),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _SquadLevelTile(
                          level: FatigueLevel.high,
                          count: counts.high,
                          onTap: () => setState(() {
                            _playersFatigueFilter = FatigueLevel.high;
                            _tabIndex = 1;
                          }),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Carga física del equipo',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'Últimas ${bars.length} evaluaciones registradas',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        avgDsl != null
                            ? '${avgDsl.toStringAsFixed(0)} DSL prom.'
                            : 'Sin datos',
                        style: const TextStyle(
                          color: AppColors.primaryLime,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DslBarChart(points: bars),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                width: 10,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.fatigueHigh,
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Requieren atención',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                'Prioridad alta',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (priority.isEmpty)
            const FmsEmptyView(
              icon: Icons.check_circle_outline_rounded,
              title: 'Sin alertas prioritarias',
              description:
                  'No hay jugadores activos con fatiga moderada o alta en sus últimas evaluaciones.',
            )
          else
            for (final j in priority.take(4)) ...[
              PlayerCard(
                jugador: j,
                latestFatigueLevel: _latestLevelForPlayer(j['id'] as int?),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => JugadorDetalleScreen(
                      jugadorId: j['id'] as int,
                      initialJugador: j,
                      onJugadorChanged: _cargarResumen,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          const SizedBox(height: AppSpacing.sm),
          _ActionCard(
            icon: Icons.science_outlined,
            title: 'Análisis de supervivencia',
            subtitle: 'Módulo experimental (requiere endpoint de supervivencia)',
            accentColor: AppColors.experimentalPurple,
            badge: 'Experimental',
            onTap: () => setState(() => _tabIndex = 4),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletFieldOverview(BuildContext context) {
    final counts = _squadCounts();
    final priority = _priorityPlayers();
    final activeList = _jugadores
        .where((j) => j['activo'] == 1 || j['activo'] == true)
        .toList();
    final displayedList = _showAllSquadInTablet ? activeList : priority;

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
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SquadLevelTile(
                            level: FatigueLevel.low,
                            count: counts.low,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: _SquadLevelTile(
                            level: FatigueLevel.moderate,
                            count: counts.moderate,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: _SquadLevelTile(
                            level: FatigueLevel.high,
                            count: counts.high,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ),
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
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _showAllSquadInTablet
                            ? 'Plantel activo (${activeList.length})'
                            : 'Requieren atención (${priority.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(
                        () => _showAllSquadInTablet = !_showAllSquadInTablet,
                      ),
                      child: Text(
                        _showAllSquadInTablet ? 'Solo prioridad' : 'Ver todos',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_loading)
                  const FmsLoadingView(message: 'Cargando plantilla...')
                else if (_summaryError != null)
                  FmsErrorView(message: _summaryError!, onRetry: _cargarResumen)
                else if (displayedList.isEmpty)
                  FmsEmptyView(
                    icon: Icons.groups_outlined,
                    title: _showAllSquadInTablet
                        ? 'Sin jugadores activos'
                        : 'Sin alertas prioritarias',
                    description: _showAllSquadInTablet
                        ? 'Ve a Jugadores para registrar futbolistas.'
                        : 'Pulsa "Ver todos" para inspeccionar el plantel completo.',
                  )
                else
                  for (final j in displayedList) ...[
                    PlayerCard(
                      jugador: j,
                      latestFatigueLevel:
                          _latestLevelForPlayer(j['id'] as int?),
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
                color: AppColors.primaryContainer,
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
                  const Text(
                    'CONTROL DE CARGA · PANEL TÉCNICO',
                    style: TextStyle(
                      color: AppColors.primaryLime,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Buenos días, $username',
                    style: Theme.of(context).textTheme.titleMedium,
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

class _SquadLevelTile extends StatelessWidget {
  const _SquadLevelTile({
    required this.level,
    required this.count,
    this.onTap,
    this.compact = false,
  });

  final FatigueLevel level;
  final int count;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Container(
        padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
        decoration: BoxDecoration(
          color: level.containerColor,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: level.color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 14,
                  decoration: BoxDecoration(
                    color: level.color,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(level.icon, size: 14, color: level.onContainerColor),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: level.onContainerColor,
                  ),
            ),
            Text(
              level.label,
              style: TextStyle(
                color: level.onContainerColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachBottomBar extends StatelessWidget {
  const _CoachBottomBar({
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.backgroundSecondary,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: 'Inicio',
                selected: currentIndex == 0,
                onTap: () => onSelect(0),
              ),
              _NavItem(
                icon: Icons.groups_outlined,
                selectedIcon: Icons.groups_rounded,
                label: 'Jugadores',
                selected: currentIndex == 1,
                onTap: () => onSelect(1),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => onSelect(2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLime,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.backgroundPrimary,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.add_chart_rounded,
                          color: AppColors.onPrimaryDark,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Evaluar',
                        style: TextStyle(
                          color: AppColors.primaryLime,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.history_rounded,
                selectedIcon: Icons.history_rounded,
                label: 'Historial',
                selected: currentIndex == 3,
                onTap: () => onSelect(3),
              ),
              _NavItem(
                icon: Icons.science_outlined,
                selectedIcon: Icons.science_rounded,
                label: 'Superviv.',
                selected: currentIndex == 4,
                onTap: () => onSelect(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryLime : AppColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? selectedIcon : icon, color: color, size: 22),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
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
