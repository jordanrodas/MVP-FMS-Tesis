import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'auth_session.dart';

class ApiService {
  ApiService._();

  static final String _base = ApiConfig.baseUrl;

  static Map<String, String> _headers() {
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = AuthSession.obtenerToken();
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final uri = Uri.parse('$_base/auth/login');
    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final body = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(body);
  }

  static Future<Map<String, dynamic>> obtenerUsuarioActual() async {
    final uri = Uri.parse('$_base/auth/me');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(
      'Error al obtener usuario: ${response.statusCode} ${response.body}',
    );
  }

  static Future<Map<String, dynamic>> entrenarModelo() async {
    final uri = Uri.parse('$_base/entrenar-modelo');
    final response =
        await http.post(uri, headers: _headers()).timeout(const Duration(seconds: 120));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(
      'Error al entrenar modelo: ${response.statusCode} ${response.body}',
    );
  }

  static Future<Map<String, dynamic>> obtenerModeloInfo() async {
    final uri = Uri.parse('$_base/modelo-info');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception(
      'Error al obtener info del modelo: ${response.statusCode} ${response.body}',
    );
  }

  static Future<Map<String, dynamic>> predecirFatiga(
    Map<String, dynamic> datos,
  ) async {
    final uri = Uri.parse('$_base/prediccion');
    final response = await http.post(
      uri,
      headers: _headers(),
      body: jsonEncode(datos),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
      throw Exception(
      'Error en predicción: ${response.statusCode} ${response.body}',
    );
  }

  static Future<List<Map<String, dynamic>>> obtenerHistorialFatiga() async {
    final uri = Uri.parse('$_base/fatiga-predicciones');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      final List<dynamic> lista = jsonDecode(response.body);
      return lista.cast<Map<String, dynamic>>();
    }
    throw Exception(
      'Error al obtener historial: ${response.statusCode} ${response.body}',
    );
  }

  static Future<List<dynamic>> listarUsuarios({String? rol}) async {
    final uri = rol != null
        ? Uri.parse('$_base/auth/users?rol=$rol')
        : Uri.parse('$_base/auth/users');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }
    final body = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(body);
  }

  static Future<Map<String, dynamic>> obtenerUsuarioPorId(int id) async {
    final uri = Uri.parse('$_base/auth/users/$id');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final body = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(body);
  }

  static Future<Map<String, dynamic>> registrarUsuario({
    required String username,
    required String password,
    required String rol,
    int? jugadorId,
  }) async {
    final uri = Uri.parse('$_base/auth/register');
    final body = <String, dynamic>{
      'username': username,
      'password': password,
      'rol': rol,
    };
    if (jugadorId != null) body['jugador_id'] = jugadorId;
    final response = await http.post(
      uri,
      headers: _headers(),
      body: jsonEncode(body),
    );
    if (response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final err = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(err);
  }

  static Future<Map<String, dynamic>> actualizarUsuario({
    required int id,
    String? username,
    String? rol,
    bool? activo,
    int? jugadorId,
  }) async {
    final uri = Uri.parse('$_base/auth/users/$id');
    final body = <String, dynamic>{};
    if (username != null) body['username'] = username;
    if (rol != null) body['rol'] = rol;
    if (activo != null) body['activo'] = activo;
    if (jugadorId != null) body['jugador_id'] = jugadorId;
    final response = await http.put(
      uri,
      headers: _headers(),
      body: jsonEncode(body),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final err = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(err);
  }

  static Future<Map<String, dynamic>> cambiarPasswordUsuario({
    required int id,
    required String nuevaPassword,
  }) async {
    final uri = Uri.parse('$_base/auth/users/$id/password');
    final response = await http.patch(
      uri,
      headers: _headers(),
      body: jsonEncode({'nueva_password': nuevaPassword}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final err = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(err);
  }

  static Future<Map<String, dynamic>> cambiarEstadoUsuario({
    required int id,
    required bool activo,
  }) async {
    final uri = Uri.parse('$_base/auth/users/$id/estado');
    final response = await http.patch(
      uri,
      headers: _headers(),
      body: jsonEncode({'activo': activo}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final err = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(err);
  }

  static Future<List<Map<String, dynamic>>> obtenerHistorialFatigaPorJugador(
    int jugadorId,
  ) async {
    final uri = Uri.parse('$_base/fatiga-predicciones/$jugadorId');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      final List<dynamic> lista = jsonDecode(response.body);
      return lista.cast<Map<String, dynamic>>();
    }
    throw Exception(
      'Error al obtener historial del jugador: ${response.statusCode} ${response.body}',
    );
  }

  static Future<List<dynamic>> listarJugadores({bool? activo}) async {
    final uri = activo != null
        ? Uri.parse('$_base/jugadores?activo=${activo.toString()}')
        : Uri.parse('$_base/jugadores');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }
    final body = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(body);
  }

  static Future<Map<String, dynamic>> obtenerJugadorPorId(int id) async {
    final uri = Uri.parse('$_base/jugadores/$id');
    final response = await http.get(uri, headers: _headers());
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final body = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(body);
  }

  static Future<Map<String, dynamic>> crearJugador({
    required String nombre,
    int? edad,
    String? posicion,
    double? peso,
    double? talla,
  }) async {
    final uri = Uri.parse('$_base/jugadores');
    final body = <String, dynamic>{'nombre': nombre};
    if (edad != null) body['edad'] = edad;
    if (posicion != null) body['posicion'] = posicion;
    if (peso != null) body['peso'] = peso;
    if (talla != null) body['talla'] = talla;
    final response = await http.post(
      uri,
      headers: _headers(),
      body: jsonEncode(body),
    );
    if (response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final err = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(err);
  }

  static Future<Map<String, dynamic>> actualizarJugador({
    required int id,
    required String nombre,
    int? edad,
    String? posicion,
    double? peso,
    double? talla,
  }) async {
    final uri = Uri.parse('$_base/jugadores/$id');
    final body = <String, dynamic>{'nombre': nombre};
    if (edad != null) body['edad'] = edad;
    if (posicion != null) body['posicion'] = posicion;
    if (peso != null) body['peso'] = peso;
    if (talla != null) body['talla'] = talla;
    final response = await http.put(
      uri,
      headers: _headers(),
      body: jsonEncode(body),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final err = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(err);
  }

  static Future<Map<String, dynamic>> cambiarEstadoJugador({
    required int id,
    required bool activo,
  }) async {
    final uri = Uri.parse('$_base/jugadores/$id/estado');
    final response = await http.patch(
      uri,
      headers: _headers(),
      body: jsonEncode({'activo': activo}),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    final err = response.body.isNotEmpty
        ? jsonDecode(response.body)['error'] ?? response.body
        : 'Error $response.statusCode';
    throw Exception(err);
  }
}
