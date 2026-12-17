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
import 'package:frontend/theme/app_theme.dart';
import 'package:frontend/widgets/fatigue_indicator.dart';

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
        expect(find.text('33 variables agrupadas por dimensión'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, createHttpClient: (_) => _FakeHttpClient(_defaultApiHandler));
    });
  });
}
