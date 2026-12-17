"""
modelos.py
==========
Blueprint con los endpoints de Machine Learning:

Fase 4 (principal):
- POST /entrenar-modelo  -> entrena RandomForestRegressor con DSL
- POST /prediccion       -> estima DSL / nivel de fatiga
- GET  /modelo-info      -> metricas y umbrales del modelo de fatiga

Legacy (lesion, no usar para nuevos desarrollos):
- POST /entrenar-modelo-legacy -> entrena RandomForestClassifier con Injury_Next_Season
- POST /prediccion-legacy      -> predice riesgo de lesion
- GET  /modelo-legacy-info     -> metricas del modelo de lesion
"""

from flask import Blueprint, jsonify, request

from ml.training.entrenar_modelo import entrenar as entrenar_legacy
from services.modelo_service import (
    predecir_riesgo, obtener_info_modelo, recargar_modelo,
    predecir_fatiga, recargar_modelo_fatiga, obtener_info_modelo_fatiga
)
from services.prediccion_service import crear_prediccion, crear_prediccion_fatiga

modelos_bp = Blueprint("modelos", __name__)


# ── ENDPOINTS LEGACY — LESION (mantenidos por compatibilidad) ──

@modelos_bp.route("/entrenar-modelo-legacy", methods=["POST"])
def entrenar_modelo_legacy():
    """
    POST /entrenar-modelo-legacy
    ----------------------------
    [LEGACY] Entrena RandomForestClassifier con Injury_Next_Season.
    Usar /entrenar-modelo en su lugar para el modelo de fatiga.
    """
    try:
        resultado = entrenar_legacy()
        recargar_modelo()
        return jsonify({
            "mensaje": "Modelo legacy entrenado correctamente",
            "dataset": "University Football Injury Prediction Dataset",
            **resultado
        })
    except Exception as e:
        import traceback
        traceback.print_exc()
        return jsonify({"error": str(e), "traceback": traceback.format_exc()}), 500


@modelos_bp.route("/prediccion-legacy", methods=["POST"])
def prediccion_legacy():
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
def info_modelo_legacy():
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

@modelos_bp.route("/entrenar-modelo", methods=["POST"])
def entrenar_modelo():
    """
    POST /entrenar-modelo
    ---------------------
    Entrena RandomForestRegressor para estimar DSL (Dynamic Stress Load)
    como score de fatiga/carga de sesion.

    Dataset: football_fatigue_dsl.csv
    Target:  DSL

    Respuesta:
    {
        "modelo_version": "fatigue_rf_v1",
        "mae": 25.13,
        "rmse": 40.30,
        "r2": 0.9204,
        "umbral_bajo": 184.0,
        "umbral_alto": 258.0,
        "total_registros": 174
    }
    """
    try:
        from ml.training.entrenar_modelo_fatiga import entrenar_fatiga
        resultado = entrenar_fatiga()
        recargar_modelo_fatiga()
        return jsonify({
            "mensaje": "Modelo de fatiga entrenado correctamente",
            **resultado
        })
    except Exception as e:
        import traceback
        traceback.print_exc()
        return jsonify({"error": str(e)}), 500


@modelos_bp.route("/prediccion", methods=["POST"])
def prediccion():
    """
    POST /prediccion
    ----------------
    Predice el DSL (Dynamic Stress Load) de un jugador a partir de
    metricas fisicas de la sesion.

    Entrada: JSON con las mismas columnas del dataset (sin DSL ni ID).
    Las columnas se normalizan automaticamente.

    Salida:
    {
        "dsl_estimado": 72.5,
        "nivel_fatiga": "alto",
        "recomendacion": "...",
        "modelo_version": "fatigue_rf_v1"
    }
    """
    data = request.get_json()
    if not data:
        return jsonify({"error": "No se recibio JSON"}), 400
    try:
        metricas = obtener_info_modelo_fatiga()
        feature_cols = metricas["columnas_features"]
        features_filtradas = {}
        for key, val in data.items():
            key_norm = key.strip().lower().replace(" ", "_").replace("-", "_")
            if key_norm in feature_cols:
                features_filtradas[key_norm] = val
            elif key in feature_cols:
                features_filtradas[key] = val
            else:
                match = None
                for col in feature_cols:
                    if col.replace("_", "") == key_norm.replace("_", ""):
                        match = col
                        break
                if match:
                    features_filtradas[match] = val
        faltantes = [c for c in feature_cols if c not in features_filtradas]
        if faltantes:
            return jsonify({
                "error": f"Faltan columnas requeridas: {faltantes}",
                "columnas_esperadas": feature_cols,
                "columnas_recibidas": list(data.keys()),
            }), 400
        resultado = predecir_fatiga(features_filtradas)
        if "jugador_id" in data:
            crear_prediccion_fatiga({
                "jugador_id": data["jugador_id"],
                "dsl_estimado": resultado["dsl_estimado"],
                "nivel_fatiga": resultado["nivel_fatiga"],
                "recomendacion": resultado["recomendacion"],
                "modelo_version": resultado["modelo_version"],
            })
        return jsonify(resultado)
    except FileNotFoundError as e:
        return jsonify({"error": str(e)}), 404
    except ValueError as e:
        return jsonify({"error": str(e)}), 400
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@modelos_bp.route("/modelo-info", methods=["GET"])
def info_modelo():
    """
    GET /modelo-info
    ----------------
    Devuelve las metricas del modelo de fatiga entrenado.

    Respuesta:
    {
        "modelo": "RandomForestRegressor",
        "modelo_version": "fatigue_rf_v1",
        "metricas": { "mae": 25.13, "rmse": 40.30, "r2": 0.92 },
        "umbrales_fatiga": { "bajo_max": 184, "moderado_max": 258 },
        ...
    }
    """
    try:
        info = obtener_info_modelo_fatiga()
        return jsonify(info)
    except FileNotFoundError as e:
        return jsonify({"error": str(e)}), 404
