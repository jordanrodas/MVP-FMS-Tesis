import json as json_module
import os

from flask import Blueprint, jsonify, request

from security.auth_guard import auth_required, obtener_usuario_actual, roles_required
from services.auth_service import (
    activar_usuario,
    actualizar_usuario,
    autenticar_usuario,
    cambiar_password_usuario,
    contar_usuarios,
    crear_usuario,
    desactivar_usuario,
    generar_token,
    listar_usuarios,
    listar_usuarios_por_rol,
    obtener_usuario_por_id,
    ROLES_PERMITIDOS,
)

auth_bp = Blueprint("auth", __name__)


def _obtener_json():
    data = request.get_json(force=True, silent=True)
    if data is not None:
        return data
    raw = request.get_data(as_text=True)
    if not raw:
        return None
    try:
        return json_module.loads(raw)
    except Exception:
        return None


@auth_bp.route("/auth/register", methods=["POST"])
def register():
    data = _obtener_json()
    if not data:
        raw = request.get_data(as_text=True)
        detalle = "cuerpo vacio" if not raw else f"formato invalido ({len(raw)} chars)"
        return jsonify({"error": f"No se recibio JSON valido: {detalle}"}), 400
    username = data.get("username")
    password = data.get("password")
    rol = data.get("rol")
    if not username or not password or not rol:
        return jsonify({"error": "username, password y rol son requeridos"}), 400

    total = contar_usuarios()
    if total == 0:
        if os.getenv("FMS_DISABLE_BOOTSTRAP") == "1":
            return jsonify(error="El primer administrador se crea desde la consola del servidor."), 403
        if rol != "admin":
            return jsonify({"error": "El primer usuario debe tener rol admin"}), 403
    else:
        usuario, error = obtener_usuario_actual()
        if error:
            return jsonify({"error": error}), 401
        if usuario["rol"] != "admin":
            return jsonify({"error": "Se requiere rol admin para registrar usuarios"}), 403

    try:
        usuario_creado = crear_usuario(
            username=username,
            password=password,
            rol=rol,
            jugador_id=data.get("jugador_id"),
        )
        return jsonify(usuario_creado), 201
    except ValueError as e:
        return jsonify({"error": str(e)}), 400


@auth_bp.route("/auth/login", methods=["POST"])
def login():
    data = _obtener_json()
    if not data:
        raw = request.get_data(as_text=True)
        detalle = "cuerpo vacio" if not raw else f"formato invalido ({len(raw)} chars)"
        return jsonify({"error": f"No se recibio JSON valido: {detalle}"}), 400
    username = data.get("username")
    password = data.get("password")
    if not username or not password:
        return jsonify({"error": "username y password son requeridos"}), 400
    usuario = autenticar_usuario(username, password)
    if not usuario:
        return jsonify({"error": "Credenciales incorrectas"}), 401
    token = generar_token(usuario)
    return jsonify({
        "token": token,
        "id": usuario["id"],
        "username": usuario["username"],
        "rol": usuario["rol"],
        "jugador_id": usuario.get("jugador_id"),
    })


@auth_bp.route("/auth/me", methods=["GET"])
@auth_required
def me(usuario):
    return jsonify(usuario)


@auth_bp.route("/auth/users", methods=["GET"])
@roles_required("admin")
def users_list(usuario):
    rol = request.args.get("rol")
    if rol:
        try:
            usuarios = listar_usuarios_por_rol(rol)
        except ValueError as e:
            return jsonify({"error": str(e)}), 400
    else:
        usuarios = listar_usuarios()
    return jsonify(usuarios)


@auth_bp.route("/auth/users/<int:user_id>", methods=["GET"])
@roles_required("admin")
def users_get(usuario, user_id):
    u = obtener_usuario_por_id(user_id)
    if not u:
        return jsonify({"error": "Usuario no encontrado"}), 404
    return jsonify(u)


@auth_bp.route("/auth/users/<int:user_id>", methods=["PUT"])
@roles_required("admin")
def users_update(usuario, user_id):
    data = _obtener_json()
    if not data:
        return jsonify({"error": "No se recibio JSON valido"}), 400
    username = data.get("username")
    rol = data.get("rol")
    activo = data.get("activo")
    jugador_id = data.get("jugador_id")
    try:
        u = actualizar_usuario(
            user_id,
            username=username,
            rol=rol,
            activo=activo,
            jugador_id=jugador_id,
        )
        if not u:
            return jsonify({"error": "Usuario no encontrado"}), 404
        return jsonify(u)
    except ValueError as e:
        return jsonify({"error": str(e)}), 400


@auth_bp.route("/auth/users/<int:user_id>/password", methods=["PATCH"])
@roles_required("admin")
def users_password(usuario, user_id):
    data = _obtener_json()
    if not data:
        return jsonify({"error": "No se recibio JSON valido"}), 400
    nueva = data.get("nueva_password")
    if not nueva:
        return jsonify({"error": "nueva_password es requerido"}), 400
    if len(nueva) < 4:
        return jsonify({"error": "La contrasena debe tener al menos 4 caracteres"}), 400
    u = obtener_usuario_por_id(user_id)
    if not u:
        return jsonify({"error": "Usuario no encontrado"}), 404
    cambiar_password_usuario(user_id, nueva)
    return jsonify({"mensaje": "Contrasena actualizada correctamente"})


@auth_bp.route("/auth/users/<int:user_id>/estado", methods=["PATCH"])
@roles_required("admin")
def users_estado(usuario, user_id):
    data = _obtener_json()
    if not data:
        return jsonify({"error": "No se recibio JSON valido"}), 400
    activo = data.get("activo")
    if activo is None:
        return jsonify({"error": "activo (true/false) es requerido"}), 400
    u = obtener_usuario_por_id(user_id)
    if not u:
        return jsonify({"error": "Usuario no encontrado"}), 404
    try:
        if activo:
            return jsonify(activar_usuario(user_id))
        return jsonify(desactivar_usuario(user_id))
    except ValueError as e:
        return jsonify({"error": str(e)}), 400
