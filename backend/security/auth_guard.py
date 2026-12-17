from functools import wraps

from flask import jsonify, request

from services.auth_service import obtener_usuario_por_id, verificar_token


def obtener_token_desde_header():
    auth = request.headers.get("Authorization", "")
    if not auth.startswith("Bearer "):
        return None
    return auth[7:]


def obtener_usuario_actual():
    token = obtener_token_desde_header()
    if not token:
        return None, "Token requerido"
    try:
        payload = verificar_token(token)
    except ValueError as e:
        return None, str(e)
    usuario = obtener_usuario_por_id(payload["user_id"])
    if not usuario:
        return None, "Usuario no encontrado"
    if not usuario["activo"]:
        return None, "Usuario inactivo"
    return usuario, None


def auth_required(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        usuario, error = obtener_usuario_actual()
        if error:
            return jsonify({"error": error}), 401
        return f(usuario=usuario, *args, **kwargs)
    return wrapper


def roles_required(*roles):
    def decorator(f):
        @wraps(f)
        def wrapper(*args, **kwargs):
            usuario, error = obtener_usuario_actual()
            if error:
                return jsonify({"error": error}), 401
            if usuario["rol"] not in roles:
                return jsonify({"error": f"Se requiere rol: {', '.join(roles)}"}), 403
            return f(usuario=usuario, *args, **kwargs)
        return wrapper
    return decorator
