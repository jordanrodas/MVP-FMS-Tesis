import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';
import 'package:frontend/screens/admin_dashboard_screen.dart';
import 'package:frontend/screens/admin_usuarios_screen.dart';
import 'package:frontend/screens/fatiga_input_screen.dart';
import 'package:frontend/screens/fatiga_resultado_screen.dart';
import 'package:frontend/screens/jugador_dashboard_screen.dart';
import 'package:frontend/screens/jugadores_screen.dart';
import 'package:frontend/screens/profesor_dashboard_screen.dart';
import 'package:frontend/screens/supervivencia_screen.dart';
import 'package:frontend/services/auth_session.dart';
import 'package:frontend/services/fatigue_calculations.dart';
import 'package:frontend/theme/app_theme.dart';
import 'package:frontend/widgets/fatigue_indicator.dart';
import 'package:frontend/widgets/metric_help_button.dart';

class _FakeHttpClient implements HttpClient {
  _FakeApiHttpOverridesHandler get _handler => handler;
  final _FakeApiHttpOverridesHandler handler;

  _FakeHttpClient(this.handler);

  @override
  bool autoUncompress = true;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _FakeHttpClientRequest(method, url, _handler);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);

  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);

  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

typedef _FakeApiHttpOverridesHandler = FutureOr<({int statusCode, Object body})>
    Function(String method, Uri uri, String requestBody);

class _FakeHttpClientRequest implements HttpClientRequest {
  _FakeHttpClientRequest(this.method, this.uri, this._handler);

  @override
  final String method;
  @override
  final Uri uri;
  final _FakeApiHttpOverridesHandler _handler;
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();
  final List<int> _buffer = [];

  @override
  HttpHeaders get headers => _headers;

  @override
  Encoding encoding = utf8;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  bool bufferOutput = true;

  @override
  void add(List<int> data) => _buffer.addAll(data);

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      _buffer.addAll(chunk);
    }
  }

  @override
  Future<HttpClientResponse> close() async {
    final reqBody = utf8.decode(_buffer);
    final res = await _handler(method, uri, reqBody);
    final encoded = utf8.encode(jsonEncode(res.body));
    return _FakeHttpClientResponse(res.statusCode, encoded);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _FakeHttpClientResponse(this.statusCode, this._bytes) {
    _headers.set('content-type', 'application/json; charset=utf-8');
  }

  @override
  final int statusCode;
  final List<int> _bytes;
  final _FakeHttpHeaders _headers = _FakeHttpHeaders();

  @override
  int get contentLength => _bytes.length;

  @override
  HttpHeaders get headers => _headers;

  @override
  bool get isRedirect => false;

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => 'OK';

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map = {};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _map[name.toLowerCase()] = [value.toString()];
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _map.putIfAbsent(name.toLowerCase(), () => []).add(value.toString());
  }

  @override
  String? value(String name) => _map[name.toLowerCase()]?.firstOrNull;

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _map.forEach(action);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.darkTheme,
    home: child,
  );
}

Future<({int statusCode, Object body})> _defaultApiHandler(
  String method,
  Uri uri,
  String requestBody,
) async {
  final path = uri.path;
  if (path == '/auth/login') {
    final decoded = jsonDecode(requestBody) as Map<String, dynamic>;
    final user = decoded['username'] as String? ?? '';
    if (user == 'admin') {
      return (
        statusCode: 200,
        body: {
          'token': 'tok-admin',
          'id': 1,
          'username': 'admin',
          'rol': 'admin',
          'jugador_id': null,
        }
      );
    }
    if (user == 'profe') {
      return (
        statusCode: 200,
        body: {
          'token': 'tok-profe',
          'id': 2,
          'username': 'profe',
          'rol': 'profesor',
          'jugador_id': null,
        }
      );
    }
    return (
      statusCode: 200,
      body: {
        'token': 'tok-jug',
        'id': 3,
        'username': 'jugador1',
        'rol': 'jugador',
        'jugador_id': 10,
      }
    );
  }
  if (path == '/jugadores/10') {
    return (
      statusCode: 200,
      body: {
        'id': 10,
        'nombre': 'Carlos Méndez',
        'edad': 22,
        'posicion': 'Mediocampista',
        'peso': 73.5,
        'talla': 1.78,
        'activo': 1,
      }
    );
  }
  if (path == '/jugadores') {
    return (
      statusCode: 200,
      body: [
        {
          'id': 10,
          'nombre': 'Carlos Méndez',
          'edad': 22,
          'posicion': 'Mediocampista',
          'peso': 73.5,
          'talla': 1.78,
          'activo': 1,
        },
        {
          'id': 11,
          'nombre': 'Luis Torres',
          'edad': 24,
          'posicion': 'Defensa',
          'peso': 78.0,
          'talla': 1.82,
          'activo': 1,
        },
      ]
    );
  }
  if (path == '/auth/users') {
    return (
      statusCode: 200,
      body: [
        {'id': 1, 'username': 'admin', 'rol': 'admin', 'activo': 1},
        {'id': 2, 'username': 'profe', 'rol': 'profesor', 'activo': 1},
        {
          'id': 3,
          'username': 'jugador1',
          'rol': 'jugador',
          'activo': 1,
          'jugador_id': 10,
        },
      ]
    );
  }
  if (path == '/modelo-info') {
    return (
      statusCode: 200,
      body: {'modelo_version': 'rf-v1.0', 'estado': 'activo'}
    );
  }
  if (path == '/fatiga-predicciones/10' || path == '/fatiga-predicciones') {
    return (
      statusCode: 200,
      body: [
        {
          'id': 1,
          'jugador_id': 10,
          'jugador_nombre': 'Carlos Méndez',
          'fecha': '2026-12-16T10:30:00',
          'dsl_estimado': 221.0,
          'nivel_fatiga': 'moderado',
          'recomendacion': 'Reducir volumen de sprints en la siguiente sesión.',
          'modelo_version': 'rf-v1.0',
        },
      ]
    );
  }
  return (statusCode: 404, body: {'error': 'Not found'});
}

void main() {
  tearDown(() {
    AuthSession.cerrarSesion();
  });

  group('Cuestionario de fatiga', () {
    test('calcula los promedios con los minutos reales de cada tramo', () {
      final values = <String, num>{
        'segmento_1': 10, 'segmento_2': 15, 'segmento_3': 25,
        'dist_total_1': 0, 'dist_total_2': 1200, 'dist_total_3': 2250,
        'correr_alta_vel_1': 0, 'correr_alta_vel_2': 200, 'correr_alta_vel_3': 300,
        'dist_alta_int_1': 0, 'dist_alta_int_2': 350, 'dist_alta_int_3': 400,
        'dist_sprint': 120, 'step_balance_l': 53.5,
      };
      expect(calculateFatigueMetrics(values), {
        'dist_por_min_1': 0, 'dist_por_min_2': 80, 'dist_por_min_3': 90,
        'hsr_por_min': 10, 'hid_por_min': 15, 'dist_sprint_por_min': 2.4,
        'step_balance_r': 46.5,
      });
      values.remove('correr_alta_vel_1');
      expect(calculateFatigueMetrics(values), isNot(contains('hsr_por_min')));
      values['segmento_2'] = 0;
      values['step_balance_l'] = 101;
      expect(calculateFatigueMetrics(values), {
        'dist_por_min_1': 0, 'dist_por_min_3': 90,
      });
    });

    testWidgets('recalcula al editar, rechaza tiempos y porcentajes inválidos y restablece la demo',
        (tester) async {
      Map<String, dynamic>? sent;
      Future<void> tap(String text) async {
        final finder = find.text(text);
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> enter(String key, String text) async {
        final field = find.byKey(ValueKey(key));
        await tester.ensureVisible(field);
        await tester.enterText(field, text);
        await tester.pump();
      }

      await HttpOverrides.runZoned(() async {
        await tester.pumpWidget(_wrap(const FatigaInputScreen()));
        await tester.pumpAndSettle();
        await enter('segmento_1', '0');
        await tap('Siguiente');
        expect(find.text('La duración debe ser mayor que cero.'), findsOneWidget);
        await enter('segmento_1', '10');
        await tap('Siguiente');
        expect(find.text('Automático'), findsNWidgets(3));
        expect(find.text('250 m/min'), findsOneWidget);
        await enter('dist_total_1', '1200');
        expect(find.text('120 m/min'), findsOneWidget);
        await tap('Anterior');
        await enter('segmento_1', '15');
        await tap('Siguiente');
        expect(find.text('80 m/min'), findsOneWidget);
        await tap('Valores de prueba');
        expect(find.text('166,67 m/min'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tap('Siguiente');
        await tap('Siguiente');
        expect(find.text('Automático'), findsNWidgets(4));
        await enter('step_balance_l', '103');
        expect(find.text('Pendiente'), findsOneWidget);
        await tap('Siguiente');
        expect(find.text('Ingresa un porcentaje entre 0 y 100.'), findsOneWidget);
        await enter('step_balance_l', '48,9');
        expect(find.text('51,1 %'), findsOneWidget);
        await tap('Siguiente');
        expect(find.text('51,1 %'), findsOneWidget);
        await tap('Demostración');
        await tap('Estimar fatiga');
        expect(sent, hasLength(33));
        expect(sent!['dist_por_min_1'], 2500 / 15);
        expect(sent!['step_balance_r'], closeTo(49.8, 1e-9));
        expect(sent!['dist_sprint_por_min'], 4);
      }, createHttpClient: (_) => _FakeHttpClient((method, uri, body) {
        if (uri.path == '/prediccion') {
          sent = jsonDecode(body) as Map<String, dynamic>;
          return (statusCode: 200, body: {'dsl_estimado': 152, 'nivel_fatiga': 'Bajo'});
        }
        return _defaultApiHandler(method, uri, body);
      }));
    });

    testWidgets('las 33 ayudas se abren y se cierran sin cambiar los datos',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<void> openHelp(MetricHelpButton button) async {
        final finder = find.byTooltip('Información: ${button.label}');
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        final size = tester.getSize(finder);
        expect(size.shortestSide, greaterThanOrEqualTo(48));
        await tester.tap(finder);
        await tester.pumpAndSettle();
        final sheet = find.byType(BottomSheet);
        expect(find.descendant(of: sheet, matching: find.text(button.label)),
            findsOneWidget);
        for (final text in [
          '¿Qué significa?', button.help.meaning,
          '¿Cómo se obtiene?', button.help.source,
          'Ejemplo', button.help.example,
        ]) {
          expect(text.trim(), isNotEmpty);
          expect(find.descendant(of: sheet, matching: find.text(text)), findsOneWidget);
        }
        await tester.ensureVisible(find.text(button.help.example));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Cerrar información'));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(tester.takeException(), isNull);
      }

      await HttpOverrides.runZoned(() async {
        await tester.pumpWidget(_wrap(const FatigaInputScreen()));
        await tester.pumpAndSettle();
        final labels = <String>{};
        final icons = find.byType(MetricHelpButton);
        for (final count in [9, 14, 4, 6]) {
          expect(icons, findsNWidgets(count));
          final buttons = tester.widgetList<MetricHelpButton>(icons).toList();
          for (final button in buttons) {
            expect(labels.add(button.label), isTrue);
            await openHelp(button);
          }
          if (count == 9) {
            final values = tester.widgetList<SwitchListTile>(find.byType(SwitchListTile));
            expect(values.map((s) => s.value), [true, false, true]);
          }
          await tester.tap(find.text('Siguiente'));
          await tester.pumpAndSettle();
        }
        expect(labels, hasLength(33));
        expect(icons, findsNWidgets(33));
        final review = tester.widgetList<MetricHelpButton>(icons);
        expect(review.map((button) => button.label), unorderedEquals(labels));
        await openHelp(review.last);
      }, createHttpClient: (_) => _FakeHttpClient(_defaultApiHandler));
    });

    for (final size in [const Size(360, 800), const Size(1024, 768)]) {
      testWidgets('muestra nombres claros y conserva los 33 datos en $size',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Map<String, dynamic>? sent;

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        Future<void> next() => tap(find.text('Siguiente'));
        void checkLabels() {
          expect(find.textContaining(RegExp(r'\w+_\w+|HSR|HID|/prediccion')),
              findsNothing);
        }

        await HttpOverrides.runZoned(() async {
          await tester.pumpWidget(_wrap(const FatigaInputScreen()));
          await tester.pumpAndSettle();
          expect(find.byType(SwitchListTile), findsNWidgets(3));
          checkLabels();
          await tap(find.text('¿Fue un entrenamiento?'));
          await next();
          checkLabels();
          expect(find.text('Distancia Total Recorrida'), findsNWidgets(3));
          for (var n = 1; n <= 3; n++) {
            expect(find.text('Tramo $n'), findsOneWidget);
          }
          final distance = find.byKey(const ValueKey('dist_total_2'));
          await tester.ensureVisible(distance);
          await tester.enterText(distance, '');
          await next();
          expect(find.text('Falta completar este dato.'), findsOneWidget);
          expect(find.text('Pendiente'), findsOneWidget);
          await tester.enterText(distance, '1850,5');
          await tap(find.byTooltip('Información: Distancia Total Recorrida (tramo 2)'));
          expect(find.textContaining('1200 m'), findsOneWidget);
          await tap(find.byTooltip('Cerrar información'));
          expect(find.text('1850,5'), findsOneWidget);
          await next();
          expect(find.text('Número de aceleraciones'), findsOneWidget);
          checkLabels();
          await next();
          expect(find.text('Metros a alta velocidad por minuto'), findsOneWidget);
          expect(find.text('Metros a alta intensidad por minuto'), findsOneWidget);
          checkLabels();
          await next();
          expect(find.text('1850,5 m'), findsOneWidget);
          expect(find.text('123,37 m/min'), findsOneWidget);
          expect(find.text('Distancia Total Recorrida'), findsNWidgets(3));
          checkLabels();
          await tap(find.byTooltip('Editar: Distancias y velocidades'));
          expect(find.text('1850,5'), findsOneWidget);
          await next();
          await next();
          await next();
          await tap(find.text('Estimar fatiga'));
          expect(sent, hasLength(33));
          expect(sent!['tipo_f11'], 1);
          expect(sent!['tipo_fsala'], 0);
          expect(sent!['tipo_entreno'], 0);
          expect(sent!['dist_total_2'], 1850.5);
          expect(sent!['dist_por_min_1'], 2500 / 15);
          expect(sent!['dist_por_min_2'], 1850.5 / 15);
          expect(sent!['dist_por_min_3'], 2000 / 15);
          expect(sent!['hsr_por_min'], 1050 / 45);
          expect(sent!['hid_por_min'], 1650 / 45);
          expect(sent!['dist_sprint_por_min'], 180 / 45);
          expect(sent!['step_balance_r'], closeTo(49.8, 1e-9));
        }, createHttpClient: (_) => _FakeHttpClient((method, uri, body) {
          if (uri.path == '/prediccion' && method == 'POST') {
            sent = jsonDecode(body) as Map<String, dynamic>;
            return (statusCode: 200, body: {'dsl_estimado': 152, 'nivel_fatiga': 'Bajo'});
          }
          return _defaultApiHandler(method, uri, body);
        }));
      });
    }
  });

  group('FatigaResultadoScreen (07A/07B/07C + Sin datos)', () {
    testWidgets('muestra variante Bajo (ejemplo prueba 152)', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const FatigaResultadoScreen(
            resultado: {
              'dsl_estimado': 152,
              'nivel_fatiga': 'bajo',
              'recomendacion': 'Carga adecuada para entrenamiento normal.',
              'modelo_version': 'rf-demo',
            },
          ),
        ),
      );

      expect(find.text('152.00'), findsOneWidget);
      expect(find.text('Bajo'), findsOneWidget);
      expect(find.text('Carga física asimilada'), findsOneWidget);
      expect(find.text('Carga adecuada para entrenamiento normal.'), findsOneWidget);
    });

    testWidgets('muestra variante Moderado (ejemplo prueba 221)', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const FatigaResultadoScreen(
            resultado: {
              'dsl_estimado': 221,
              'nivel_fatiga': 'moderado',
              'recomendacion': 'Monitorear cargas de alta intensidad.',
              'modelo_version': 'rf-demo',
            },
          ),
        ),
      );

      expect(find.text('221.00'), findsOneWidget);
      expect(find.text('Moderado'), findsOneWidget);
      expect(find.text('Carga física intermedia'), findsOneWidget);
    });

    testWidgets('muestra variante Alto (ejemplo prueba 310)', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const FatigaResultadoScreen(
            resultado: {
              'dsl_estimado': 310,
              'nivel_fatiga': 'alto',
              'recomendacion': 'Priorizar recuperación activa.',
              'modelo_version': 'rf-demo',
            },
          ),
        ),
      );

      expect(find.text('310.00'), findsOneWidget);
      expect(find.text('Alto'), findsOneWidget);
      expect(find.text('Carga física elevada'), findsOneWidget);
    });

    testWidgets('muestra estado Sin datos cuando falta el resultado', (tester) async {
      await tester.pumpWidget(
        _wrap(const FatigaResultadoScreen(resultado: {})),
      );

      expect(find.text('Sin datos'), findsAtLeastNWidgets(2));
      expect(find.text('Sin datos de predicción'), findsOneWidget);
    });
  });

  group('FatigueIndicator accesibilidad', () {
    testWidgets('incluye etiqueta legible e icono en cada nivel', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Column(
            children: [
              FatigueIndicator(level: FatigueLevel.low),
              FatigueIndicator(level: FatigueLevel.moderate),
              FatigueIndicator(level: FatigueLevel.high),
              FatigueIndicator(level: FatigueLevel.unknown),
            ],
          ),
        ),
      );

      expect(find.text('Bajo'), findsOneWidget);
      expect(find.text('Moderado'), findsOneWidget);
      expect(find.text('Alto'), findsOneWidget);
      expect(find.text('Sin datos'), findsOneWidget);
    });
  });

  group('SupervivenciaScreen (09 Experimental)', () {
    testWidgets('muestra etiqueta Experimental y estado no disponible', (tester) async {
      await tester.pumpWidget(_wrap(const SupervivenciaScreen()));

      expect(find.text('EXPERIMENTAL'), findsOneWidget);
      expect(find.text('Módulo de supervivencia no disponible'), findsOneWidget);
      expect(find.text('Sin datos temporales validados para graficar'),
          findsOneWidget);
    });
  });

  group('Flujo de autenticación y navegación por rol', () {
    testWidgets('login como profesor navega a ProfesorDashboardScreen y cierra sesión',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await HttpOverrides.runZoned(() async {
        await tester.pumpWidget(const FatigueApp());

        await tester.enterText(find.byType(TextField).at(0), 'profe');
        await tester.enterText(find.byType(TextField).at(1), 'secret');
        await tester.tap(find.text('Iniciar sesión'));
        await tester.pumpAndSettle();

        expect(find.text('Entrenador'), findsOneWidget);
        expect(find.text('Mis jugadores'), findsOneWidget);

        await tester.tap(find.byTooltip('Cerrar sesión'));
        await tester.pumpAndSettle();

        expect(find.text('FatigueMetricSoccer (FMS)'), findsOneWidget);
        expect(AuthSession.estaAutenticado(), isFalse);
      }, createHttpClient: (_) => _FakeHttpClient(_defaultApiHandler));
    });

    testWidgets('login como admin navega a AdminDashboardScreen', (tester) async {
      await HttpOverrides.runZoned(() async {
        await tester.pumpWidget(const FatigueApp());

        await tester.enterText(find.byType(TextField).at(0), 'admin');
        await tester.enterText(find.byType(TextField).at(1), 'secret');
        await tester.tap(find.text('Iniciar sesión'));
        await tester.pumpAndSettle();

        expect(find.text('Admin'), findsOneWidget);
        expect(find.text('Gestionar usuarios'), findsOneWidget);
      }, createHttpClient: (_) => _FakeHttpClient(_defaultApiHandler));
    });

    testWidgets('login como jugador muestra datos propios y no opciones admin',
        (tester) async {
      await HttpOverrides.runZoned(() async {
        await tester.pumpWidget(const FatigueApp());

        await tester.enterText(find.byType(TextField).at(0), 'jugador1');
        await tester.enterText(find.byType(TextField).at(1), 'secret');
        await tester.tap(find.text('Iniciar sesión'));
        await tester.pumpAndSettle();

        expect(find.text('Jugador'), findsOneWidget);
        expect(find.text('Carlos Méndez'), findsOneWidget);
        expect(find.text('Mi último estado de fatiga'), findsOneWidget);
        expect(find.text('Gestionar usuarios'), findsNothing);
      }, createHttpClient: (_) => _FakeHttpClient(_defaultApiHandler));
    });

    testWidgets('jugador sin jugador_id muestra estado vacío seguro', (tester) async {
      AuthSession.guardarSesion(
        token: 'tok',
        userId: 99,
        username: 'jugador_sin_ficha',
        rol: 'jugador',
        jugadorId: null,
      );

      await tester.pumpWidget(_wrap(const JugadorDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Perfil de jugador no vinculado'), findsOneWidget);
    });
  });

  group('Responsividad móvil (390x844), tablet y zonas táctiles >= 48dp', () {
    testWidgets('Login y botón principal cumplen 48x48 dp en móvil 390x844',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const FatigueApp());
      await tester.pumpAndSettle();

      final buttonSize = tester.getSize(find.byType(ElevatedButton));
      expect(buttonSize.height, greaterThanOrEqualTo(48.0));
      expect(buttonSize.width, greaterThanOrEqualTo(48.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProfesorDashboardScreen adapta tablet vertical y horizontal sin desbordes',
        (tester) async {
      AuthSession.guardarSesion(
        token: 'tok-profe',
        userId: 2,
        username: 'profe',
        rol: 'profesor',
      );

      await HttpOverrides.runZoned(() async {
        // Tablet vertical (800x1280)
        tester.view.physicalSize = const Size(800, 1280);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(_wrap(const ProfesorDashboardScreen()));
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.text('FMS · Vista en Campo'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Tablet horizontal (1280x800)
        tester.view.physicalSize = const Size(1280, 800);
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, createHttpClient: (_) => _FakeHttpClient(_defaultApiHandler));
    });

    testWidgets('Admin, Usuarios, Jugadores y Evaluación 33 variables sin desbordes en 390x844',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      AuthSession.guardarSesion(
        token: 'tok-admin',
        userId: 1,
        username: 'admin',
        rol: 'admin',
      );

      await HttpOverrides.runZoned(() async {
        await tester.pumpWidget(_wrap(const AdminDashboardScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(_wrap(const AdminUsuariosScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(_wrap(const JugadoresScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(_wrap(const FatigaInputScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Datos de la sesión'), findsOneWidget);
        expect(find.text('Paso 1 de 5 · Sesión'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(find.text('Paso 2 de 5 · Distancias y velocidades'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, createHttpClient: (_) => _FakeHttpClient(_defaultApiHandler));
    });
  });
}
