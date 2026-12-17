class AuthSession {
  AuthSession._();

  static String? _token;
  static int? _userId;
  static String? _username;
  static String? _rol;
  static int? _jugadorId;

  static void guardarSesion({
    required String token,
    int? userId,
    String? username,
    String? rol,
    int? jugadorId,
  }) {
    _token = token;
    _userId = userId;
    _username = username;
    _rol = rol;
    _jugadorId = jugadorId;
  }

  static void cerrarSesion() {
    _token = null;
    _userId = null;
    _username = null;
    _rol = null;
    _jugadorId = null;
  }

  static bool estaAutenticado() => _token != null;
  static String? obtenerToken() => _token;
  static String? obtenerRol() => _rol;
  static String? obtenerUsername() => _username;
  static int? obtenerUserId() => _userId;
  static int? obtenerJugadorId() => _jugadorId;
}
