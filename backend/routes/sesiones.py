"""
sesiones.py
===========
Blueprint con los endpoints CRUD para sesiones de entrenamiento.
"""

from flask import Blueprint, jsonify, request

from services.sesion_service import (
    obtener_sesiones,
    obtener_sesiones_por_jugador,
    crear_sesion
)

sesiones_bp = Blueprint("sesiones", __name__)


@sesiones_bp.route("/sesiones", methods=["GET"])
def listar_sesiones():
    """GET /sesiones — Devuelve todas las sesiones."""
    sesiones = obtener_sesiones()
    return jsonify(sesiones)


@sesiones_bp.route("/sesiones", methods=["POST"])
def nueva_sesion():
    """POST /sesiones — Crea una nueva sesion de entrenamiento."""
    data = request.get_json()
    if not data:
        return jsonify({"error": "No se recibio JSON"}), 400
    if "jugador_id" not in data:
        return jsonify({"error": "jugador_id es requerido"}), 400
    crear_sesion(data)
    return jsonify({"mensaje": "Sesion creada"}), 201


@sesiones_bp.route("/sesiones/<int:jugador_id>", methods=["GET"])
def listar_sesiones_jugador(jugador_id):
    """GET /sesiones/<jugador_id> — Sesiones de un jugador especifico."""
    sesiones = obtener_sesiones_por_jugador(jugador_id)
    return jsonify(sesiones)
