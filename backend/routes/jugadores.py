from flask import Blueprint, jsonify, request

from security.auth_guard import auth_required, obtener_usuario_actual, roles_required
from services.jugador_service import (
    activar_jugador,
    actualizar_jugador,
    crear_jugador,
    desactivar_jugador,
    eliminar_jugador,
    obtener_jugador_por_id,
    obtener_jugadores,
)

jugadores_bp = Blueprint("jugadores", __name__)


def _obtener_json():
    data = request.get_json(silent=True)
    return data if data is not None else None


@jugadores_bp.route("/jugadores", methods=["GET"])
@auth_required
def listar_jugadores(usuario):
    if usuario["rol"] not in ("admin", "profesor"):
        return jsonify({"error": "No tienes permiso para listar jugadores"}), 403
    activo = request.args.get("activo")
    if activo is not None:
        jugadores = obtener_jugadores(activo=activo.lower() == "true")
    else:
        jugadores = obtener_jugadores()
    return jsonify(jugadores)


@jugadores_bp.route("/jugadores/<int:jugador_id>", methods=["GET"])
@auth_required
def mostrar_jugador(usuario, jugador_id):
    if usuario["rol"] == "jugador":
        if usuario.get("jugador_id") != jugador_id:
            return jsonify({"error": "No tienes permiso para ver este jugador"}), 403
    jugador = obtener_jugador_por_id(jugador_id)
    if not jugador:
        return jsonify({"error": "Jugador no encontrado"}), 404
    return jsonify(jugador)


@jugadores_bp.route("/jugadores", methods=["POST"])
@roles_required("admin", "profesor")
def nuevo_jugador(usuario):
    data = _obtener_json()
    if not data:
        return jsonify({"error": "No se recibio JSON valido"}), 400
    try:
        jugador = crear_jugador(data)
        return jsonify(jugador), 201
    except ValueError as e:
        return jsonify({"error": str(e)}), 400


@jugadores_bp.route("/jugadores/<int:jugador_id>", methods=["PUT"])
@roles_required("admin", "profesor")
def editar_jugador(usuario, jugador_id):
    jugador = obtener_jugador_por_id(jugador_id)
    if not jugador:
        return jsonify({"error": "Jugador no encontrado"}), 404
    data = _obtener_json()
    if not data:
        return jsonify({"error": "No se recibio JSON valido"}), 400
    try:
        actualizado = actualizar_jugador(jugador_id, data)
        return jsonify(actualizado)
    except ValueError as e:
        return jsonify({"error": str(e)}), 400


@jugadores_bp.route("/jugadores/<int:jugador_id>/estado", methods=["PATCH"])
@roles_required("admin", "profesor")
def cambiar_estado_jugador(usuario, jugador_id):
    jugador = obtener_jugador_por_id(jugador_id)
    if not jugador:
        return jsonify({"error": "Jugador no encontrado"}), 404
    data = _obtener_json()
    if not data or "activo" not in data:
        return jsonify({"error": "activo (true/false) es requerido"}), 400
    if data["activo"]:
        return jsonify(activar_jugador(jugador_id))
    return jsonify(desactivar_jugador(jugador_id))


@jugadores_bp.route("/jugadores/<int:jugador_id>", methods=["DELETE"])
@roles_required("admin")
def borrar_jugador(usuario, jugador_id):
    jugador = obtener_jugador_por_id(jugador_id)
    if not jugador:
        return jsonify({"error": "Jugador no encontrado"}), 404
    eliminar_jugador(jugador_id)
    return jsonify({"mensaje": "Jugador eliminado"})
