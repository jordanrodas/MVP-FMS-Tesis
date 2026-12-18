"""
modelos.py
==========
Blueprint con los endpoints de Machine Learning:

Fase 4 (principal):
- POST /entrenar-modelo  -> compara y entrena los regresores de DSL
- POST /prediccion       -> estima DSL / nivel de fatiga
- GET  /modelo-info      -> metricas y umbrales del modelo de fatiga

Legacy (lesion, no usar para nuevos desarrollos):
- POST /entrenar-modelo-legacy -> entrena RandomForestClassifier con Injury_Next_Season
- POST /prediccion-legacy      -> predice riesgo de lesion
- GET  /modelo-legacy-info     -> metricas del modelo de lesion
"""

import os
from threading import Lock
from flask import Blueprint, current_app, jsonify, request

from ml.fatiga import PREDETERMINADO
from security.auth_guard import roles_required
from services.modelo_service import (
    predecir_riesgo, obtener_info_modelo, recargar_modelo,
    predecir_fatiga, recargar_modelo_fatiga, obtener_info_modelo_fatiga, listar_modelos
)
from services.prediccion_service import crear_prediccion, crear_prediccion_fatiga

modelos_bp = Blueprint("modelos", __name__)
entrenamiento = Lock()


# ── ENDPOINTS LEGACY — LESION (mantenidos por compatibilidad) ──

@modelos_bp.route("/entrenar-modelo-legacy", methods=["POST"])
@roles_required("admin")
def entrenar_modelo_legacy(usuario):
    """
    POST /entrenar-modelo-legacy
    ----------------------------
    [LEGACY] Entrena RandomForestClassifier con Injury_Next_Season.
    Usar /entrenar-modelo en su lugar para el modelo de fatiga.
    """
    if os.getenv("FMS_ALLOW_TRAINING") != "1":
        return jsonify(error="Entrenamiento web desactivado"), 403
    try:
        from ml.training.entrenar_modelo import entrenar as entrenar_legacy
        resultado = entrenar_legacy()
        recargar_modelo()
        return jsonify({
            "mensaje": "Modelo legacy entrenado correctamente",
            "dataset": "University Football Injury Prediction Dataset",
            **resultado
        })
    except Exception:
        current_app.logger.exception("Fallo en entrenamiento legacy")
        return jsonify(error="No se pudo entrenar el modelo legacy"), 500


@modelos_bp.route("/prediccion-legacy", methods=["POST"])
@roles_required("admin", "profesor")
def prediccion_legacy(usuario):
    """
    POST /prediccion-legacy
    -----------------------
    [LEGACY] Predice riesgo de lesion con el modelo legacy.
    Usar /prediccion en su lugar para estimacion de fatiga.
    """
    data = request.get_json()
    if not data:
        return jsonify({"error": "No se recibio JSON"}), 400
    try:
        resultado = predecir_riesgo(data)
        if "jugador_id" in data:
            crear_prediccion({
                "jugador_id": data["jugador_id"],
                "riesgo": resultado["riesgo"],
                "probabilidad": resultado["probabilidad"],
                "tiempo_estimado": None
            })
        return jsonify(resultado)
    except FileNotFoundError as e:
        return jsonify({"error": str(e)}), 404
    except ValueError as e:
        return jsonify({"error": str(e)}), 400
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@modelos_bp.route("/modelo-legacy-info", methods=["GET"])
@roles_required("admin", "profesor")
def info_modelo_legacy(usuario):
    """
    GET /modelo-legacy-info
    -----------------------
    [LEGACY] Metricas del modelo de lesion.
    Usar /modelo-info en su lugar para el modelo de fatiga.
    """
    try:
        info = obtener_info_modelo()
        return jsonify(info)
    except FileNotFoundError as e:
        return jsonify({"error": str(e)}), 404


# ── ENDPOINTS PRINCIPALES — FATIGA (Fase 4) ─────────────

@modelos_bp.post("/entrenar-modelo")
@roles_required("admin")
def entrenar_modelo(usuario):
    if os.getenv("FMS_ALLOW_TRAINING") != "1":
        return jsonify(error="El entrenamiento web esta desactivado. Usa la consola del servidor."), 403
    if not entrenamiento.acquire(blocking=False):
        return jsonify(error="Ya hay un entrenamiento en curso."), 409
    try:
        from ml.training.entrenar_modelo_fatiga import entrenar_fatiga
        entrenar_fatiga()
        recargar_modelo_fatiga()
        info = obtener_info_modelo_fatiga()
        return jsonify({
            "mensaje": "Modelos de carga entrenados correctamente",
            "modelo_version": info["modelo_version"],
            "total_registros": info["total_registros"],
            "columnas_requeridas": info["columnas_features"],
            "umbral_bajo": info["umbrales_fatiga"]["bajo_max"],
            "umbral_alto": info["umbrales_fatiga"]["moderado_max"],
            **info["metricas"], **listar_modelos(),
        })
    except FileNotFoundError:
        return jsonify(error="Falta el CSV o el directorio de modelos."), 404
    except ValueError as exc:
        return jsonify(error=str(exc)), 400
    except Exception:
        current_app.logger.exception("Error de entrenamiento")
        return jsonify(error="No se pudieron entrenar los modelos."), 500
    finally:
        entrenamiento.release()


@modelos_bp.get("/modelos")
@roles_required("admin", "profesor")
def catalogo(usuario):
    return jsonify(listar_modelos())


@modelos_bp.get("/modelo-info")
@roles_required("admin", "profesor")
def info_modelo(usuario):
    try:
        return jsonify(obtener_info_modelo_fatiga(request.args.get("modelo", PREDETERMINADO)))
    except ValueError as exc:
        return jsonify(error=str(exc)), 400
    except FileNotFoundError as exc:
        return jsonify(error=str(exc)), 503


@modelos_bp.post("/prediccion")
@roles_required("admin", "profesor")
def prediccion(usuario):
    data = request.get_json(silent=True)
    if not isinstance(data, dict) or not data:
        return jsonify(error="Se requiere un objeto JSON."), 400
    nombre = data.get("modelo", PREDETERMINADO)
    try:
        columnas = obtener_info_modelo_fatiga(nombre)["columnas_features"]
        def normalizar(clave):
            return clave.strip().lower().replace(" ", "").replace("-", "").replace("_", "")

        aliases = {normalizar(col): col for col in columnas}
        variables = {aliases[normalizar(k)]: v for k, v in data.items() if normalizar(k) in aliases}
        faltantes = [col for col in columnas if col not in variables]
        if faltantes:
            return jsonify(error=f"Faltan columnas requeridas: {faltantes}",
                           columnas_esperadas=columnas, columnas_recibidas=list(data)), 400
        resultado = predecir_fatiga(variables, nombre)
        if "jugador_id" in data:
            crear_prediccion_fatiga({"jugador_id": data["jugador_id"], **resultado})
        return jsonify(resultado)
    except FileNotFoundError as exc:
        return jsonify(error=str(exc)), 503
    except ValueError as exc:
        return jsonify(error=str(exc)), 400
