"""
predicciones.py
===============
Blueprint con los endpoints para consultar y almacenar predicciones.
"""

from flask import Blueprint, jsonify, request

from services.prediccion_service import (
    obtener_predicciones,
    crear_prediccion,
    crear_prediccion_fatiga,
    obtener_predicciones_fatiga,
    obtener_predicciones_fatiga_por_jugador,
)

predicciones_bp = Blueprint("predicciones", __name__)


@predicciones_bp.route("/predicciones", methods=["GET"])
def listar_predicciones():
    """GET /predicciones — Devuelve todas las predicciones almacenadas."""
    predicciones = obtener_predicciones()
    return jsonify(predicciones)


@predicciones_bp.route("/predicciones", methods=["POST"])
def nueva_prediccion():
    """
    POST /predicciones — Almacena una prediccion en la base de datos.

    (Internamente, el modelo de ML se ejecuta via POST /prediccion en la Fase 4;
    este endpoint solo persiste el resultado.)
    """
    data = request.get_json()
    if not data:
        return jsonify({"error": "No se recibio JSON"}), 400
    if "jugador_id" not in data:
        return jsonify({"error": "jugador_id es requerido"}), 400
    crear_prediccion(data)
    return jsonify({"mensaje": "Prediccion almacenada"}), 201


@predicciones_bp.route("/fatiga-predicciones", methods=["GET"])
def listar_predicciones_fatiga():
    """GET /fatiga-predicciones — Todas las predicciones de fatiga."""
    return jsonify(obtener_predicciones_fatiga())


@predicciones_bp.route("/fatiga-predicciones/<int:jugador_id>", methods=["GET"])
def listar_predicciones_fatiga_por_jugador(jugador_id):
    """GET /fatiga-predicciones/<id> — Predicciones de fatiga por jugador."""
    return jsonify(obtener_predicciones_fatiga_por_jugador(jugador_id))
