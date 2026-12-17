import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/fatigue_indicator.dart';
import '../widgets/fms_app_bar.dart';
import '../widgets/player_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/state_views.dart';
import 'jugador_detalle_screen.dart';
import 'jugador_form_screen.dart';

class JugadoresScreen extends StatefulWidget {
  const JugadoresScreen({
    super.key,
    this.embedded = false,
    this.onSelectJugador,
    this.selectedJugadorId,
  });

  final bool embedded;
  final ValueChanged<Map<String, dynamic>>? onSelectJugador;
  final int? selectedJugadorId;

  @override
  State<JugadoresScreen> createState() => _JugadoresScreenState();
}

class _JugadoresScreenState extends State<JugadoresScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _jugadores = [];
  Map<int, FatigueLevel> _ultimosNiveles = {};
  bool _loading = true;
  String? _error;
  String _filtroEstado = 'todos';

  @override
  void initState() {
    super.initState();
    _cargarJugadores();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarJugadores() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await ApiService.listarJugadores();
      final jugadores = raw.cast<Map<String, dynamic>>();

      // Intenta enriquecer la tarjeta con el último nivel conocido sin bloquear
      // la vista si el historial no estuviera disponible.
      final niveles = <int, FatigueLevel>{};
      try {
        final historial = await ApiService.obtenerHistorialFatiga();
        for (final item in historial) {
          final jid = item['jugador_id'];
          if (jid is int && !niveles.containsKey(jid)) {
            niveles[jid] = FatigueLevel.fromRaw(item['nivel_fatiga']);
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _jugadores = jugadores;
        _ultimosNiveles = niveles;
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

  Future<void> _toggleEstado(Map<String, dynamic> jugador) async {
    final id = jugador['id'] as int;
    final activo = jugador['activo'] == 1 || jugador['activo'] == true;
    try {
      await ApiService.cambiarEstadoJugador(id: id, activo: !activo);
      _cargarJugadores();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _navegarACrear() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const JugadorFormScreen(),
      ),
    );
    if (result == true) _cargarJugadores();
  }

  Future<void> _navegarAEditar(Map<String, dynamic> jugador) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => JugadorFormScreen(jugador: jugador),
      ),
    );
    if (result == true) _cargarJugadores();
  }

  Future<void> _abrirDetalle(Map<String, dynamic> jugador) async {
    if (widget.onSelectJugador != null) {
      widget.onSelectJugador!(jugador);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JugadorDetalleScreen(
          jugadorId: jugador['id'] as int,
          initialJugador: jugador,
          onJugadorChanged: _cargarJugadores,
        ),
      ),
    );
    _cargarJugadores();
  }

  List<Map<String, dynamic>> get _filtrados {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _jugadores.where((j) {
      final activo = j['activo'] == 1 || j['activo'] == true;
      if (_filtroEstado == 'activos' && !activo) return false;
      if (_filtroEstado == 'inactivos' && activo) return false;
      if (q.isEmpty) return true;
      final nombre = (j['nombre']?.toString() ?? '').toLowerCase();
      final pos = (j['posicion']?.toString() ?? '').toLowerCase();
      return nombre.contains(q) || pos.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (widget.embedded) return body;

    return Scaffold(
      appBar: const FmsAppBar(title: 'Mis jugadores'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navegarACrear,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Nuevo jugador'),
      ),
      body: body,
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const FmsLoadingView(message: 'Cargando plantilla...');
    }
    if (_error != null) {
      return FmsErrorView(message: _error!, onRetry: _cargarJugadores);
    }

    final filtrados = _filtrados;

    return RefreshIndicator(
      onRefresh: _cargarJugadores,
      color: AppColors.primaryLime,
      child: ResponsiveContentContainer(
        maxWidth: 900,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Buscar por nombre o posición...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    tooltip: 'Limpiar búsqueda',
                                    icon: const Icon(Icons.close_rounded),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() {});
                                    },
                                  )
                                : null,
                          ),
                        ),
                      ),
                      if (widget.embedded) ...[
                        const SizedBox(width: AppSpacing.xs),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _navegarACrear,
                            icon: const Icon(Icons.person_add_alt_1_rounded),
                            label: const Text('Nuevo'),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final entry in const {
                          'todos': 'Todos',
                          'activos': 'Activos',
                          'inactivos': 'Inactivos',
                        }.entries)
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.xs),
                            child: ChoiceChip(
                              label: Text(entry.value),
                              selected: _filtroEstado == entry.key,
                              onSelected: (_) {
                                setState(() => _filtroEstado = entry.key);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _jugadores.isEmpty
                  ? FmsEmptyView(
                      icon: Icons.groups_outlined,
                      title: 'No hay jugadores registrados',
                      description:
                          'Registra el primer futbolista para comenzar el seguimiento de fatiga.',
                      action: ElevatedButton.icon(
                        onPressed: _navegarACrear,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Registrar jugador'),
                      ),
                    )
                  : filtrados.isEmpty
                      ? const FmsEmptyView(
                          icon: Icons.search_off_rounded,
                          title: 'Sin coincidencias',
                          description:
                              'Prueba con otro nombre o cambia el filtro de estado.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            96,
                          ),
                          itemCount: filtrados.length,
                          itemBuilder: (context, index) {
                            final j = filtrados[index];
                            final id = j['id'] as int?;
                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: PlayerCard(
                                jugador: j,
                                latestFatigueLevel:
                                    id != null ? _ultimosNiveles[id] : null,
                                selected: id != null &&
                                    id == widget.selectedJugadorId,
                                onTap: () => _abrirDetalle(j),
                                onEdit: () => _navegarAEditar(j),
                                onToggleActive: () => _toggleEstado(j),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
