"""
supervivencia.py
================
Blueprint de analisis de supervivencia (Fase 5 — experimental).

Este modulo trabaja con su propia tabla ``supervivencia`` en SQLite, que
contiene ``tiempo_hasta_disminucion`` y ``evento_ocurrido`` por jugador.
No esta validado con el dataset ``football_fatigue_dsl.csv`` porque ese
dataset carece de una variable temporal util para supervivencia.

Los metodos Kaplan-Meier y Cox PH (lifelines) son funcionales y se pueden
probar con datos de prueba (ver _seed_supervivencia.py). Los endpoints
retornan 404 si la tabla esta vacia.
"""

from flask import Blueprint, jsonify, request
from services.supervivencia_service import (
    obtener_curva_km,
    generar_grafico_km,
    obtener_resumen_cox,
    predecir_supervivencia_jugador,
    registrar_supervivencia,
    obtener_todos_supervivencia,
    obtener_supervivencia_por_id
)

supervivencia_bp = Blueprint("supervivencia", __name__)


@supervivencia_bp.route("/supervivencia", methods=["GET"])
def listar_supervivencia():
    """
    GET /supervivencia
    ------------------
    [Fase 5 / experimental] Lista todos los registros de supervivencia.
    Requiere datos longitudinales en la tabla ``supervivencia``.
    """
    return jsonify(obtener_todos_supervivencia())


@supervivencia_bp.route("/supervivencia/<int:supervivencia_id>", methods=["GET"])
def detalle_supervivencia(supervivencia_id):
    """
    GET /supervivencia/<id>
    -----------------------
    [Fase 5 / experimental] Detalle de un registro de supervivencia.
    """
    registro = obtener_supervivencia_por_id(supervivencia_id)
    if not registro:
        return jsonify({"error": "Registro no encontrado"}), 404
    return jsonify(registro)


@supervivencia_bp.route("/supervivencia/registrar", methods=["POST"])
def registrar():
    """
    POST /supervivencia/registrar
    -----------------------------
    [Fase 5 / experimental] Registra un nuevo evento de supervivencia.
    """
    data = request.get_json()
    if not data:
        return jsonify({"error": "No se recibio JSON"}), 400
    if "jugador_id" not in data:
        return jsonify({"error": "jugador_id es requerido"}), 400
    if "tiempo_hasta_disminucion" not in data:
        return jsonify({"error": "tiempo_hasta_disminucion es requerido"}), 400
    if "evento_ocurrido" not in data:
        return jsonify({"error": "evento_ocurrido es requerido"}), 400
    registrar_supervivencia(data)
    return jsonify({"mensaje": "Registro de supervivencia creado"}), 201


@supervivencia_bp.route("/supervivencia/kaplan-meier", methods=["GET"])
def kaplan_meier():
    """
    GET /supervivencia/kaplan-meier
    -------------------------------
    [Fase 5 / experimental] Curva KM como datos + grafico.
    """
    data, ok = obtener_curva_km()
    if not ok:
        return jsonify(data), 404
    grafico = generar_grafico_km()
    return jsonify({**data, "grafico_base64": grafico})


@supervivencia_bp.route("/supervivencia/cox", methods=["GET"])
def cox():
    """
    GET /supervivencia/cox
    ----------------------
    [Fase 5 / experimental] Resumen del modelo Cox PH.
    """
    resumen, ok = obtener_resumen_cox()
    if not ok:
        return jsonify(resumen), 404
    return jsonify(resumen)


@supervivencia_bp.route("/supervivencia/jugador/<int:jugador_id>", methods=["GET"])
def predecir_jugador(jugador_id):
    """
    GET /supervivencia/jugador/<id>
    -------------------------------
    [Fase 5 / experimental] Predice supervivencia para un jugador.
    """
    resultado, ok = predecir_supervivencia_jugador(jugador_id)
    if not ok:
        return jsonify(resultado), 404
    return jsonify(resultado)
