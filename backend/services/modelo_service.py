"""
modelo_service.py
=================
Servicio para cargar el modelo entrenado (Pipeline con preprocesador),
realizar predicciones con el dataset real y obtener info de MLflow.
"""

import json
import os
import joblib
import numpy as np
import pandas as pd

from ml.training.entrenar_modelo import ALL_FEATURES

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL_PATH = os.path.join(BASE, "ml", "models", "modelo_rf.pkl")
METRICS_PATH = os.path.join(BASE, "ml", "models", "metricas.json")

_modelo = None


def _cargar_modelo():
    """Carga el pipeline completo desde disco con cache en memoria."""
    global _modelo
    if _modelo is None:
        if not os.path.exists(MODEL_PATH):
            raise FileNotFoundError(
                "No se encontro el modelo legacy entrenado. "
                "Ejecuta primero POST /entrenar-modelo-legacy"
            )
        _modelo = joblib.load(MODEL_PATH)
    return _modelo


def _clasificar_riesgo(probabilidad):
    """
    Clasifica el riesgo segun la probabilidad de lesion.
      - < 0.40  -> bajo
      - 0.40 a < 0.70 -> medio
      - >= 0.70 -> alto
    """
    if probabilidad < 0.40:
        return "bajo"
    elif probabilidad < 0.70:
        return "medio"
    else:
        return "alto"


def predecir_riesgo(features: dict):
    """
    Realiza una prediccion de riesgo usando el pipeline
    (preprocesador + RandomForest).

    Parametros
    ----------
    features : dict
        Debe contener TODAS las 18 features del dataset real.

    Retorna
    -------
    dict con riesgo (str), probabilidad (float) y clase_predicha (int)
    """
    modelo = _cargar_modelo()

    # Convertir dict a DataFrame (el Pipeline espera nombres de columnas)
    X = pd.DataFrame([features])

    # Verificar que tenga todas las columnas necesarias
    faltantes = [c for c in ALL_FEATURES if c not in X.columns]
    if faltantes:
        raise ValueError(f"Faltan columnas requeridas: {faltantes}")

    # Reordenar al orden exacto del entrenamiento
    X = X[ALL_FEATURES]

    # Prediccion
    clase = modelo.predict(X)[0]
    proba = modelo.predict_proba(X)[0]
    probabilidad = round(float(proba[1]), 4)

    return {
        "riesgo": _clasificar_riesgo(probabilidad),
        "probabilidad": probabilidad,
        "clase_predicha": int(clase)
    }


def recargar_modelo():
    """Fuerza la recarga del modelo en disco en la proxima prediccion."""
    global _modelo
    _modelo = None
    print("[ML] Cache de modelo invalidada")


def obtener_info_modelo():
    """Retorna las metricas del modelo + run_id."""
    if not os.path.exists(METRICS_PATH):
        raise FileNotFoundError(
            "No se encontraron metricas legacy. Ejecuta primero POST /entrenar-modelo-legacy"
        )
    with open(METRICS_PATH, "r", encoding="utf-8") as f:
        return json.load(f)


# ── MODELO DE FATIGA (Fase 4) ─────────────────────────

FATIGA_MODEL_PATH = os.path.join(BASE, "ml", "models", "modelo_fatiga_rf.pkl")
FATIGA_METRICS_PATH = os.path.join(BASE, "ml", "models", "metricas_fatiga.json")

_modelo_fatiga = None
_metricas_fatiga_cache = None


def _cargar_modelo_fatiga():
    global _modelo_fatiga
    if _modelo_fatiga is None:
        if not os.path.exists(FATIGA_MODEL_PATH):
            raise FileNotFoundError(
                "No se encontro el modelo de fatiga. "
                "Ejecuta primero POST /entrenar-modelo"
            )
        _modelo_fatiga = joblib.load(FATIGA_MODEL_PATH)
    return _modelo_fatiga


def _clasificar_fatiga(dsl, umbral_bajo, umbral_alto):
    if dsl < umbral_bajo:
        return "bajo"
    elif dsl < umbral_alto:
        return "moderado"
    return "alto"


def _generar_recomendacion(nivel):
    if nivel == "alto":
        return ("Monitorear al jugador y considerar sustitucion "
                "si la carga continua aumentando.")
    elif nivel == "moderado":
        return ("Mantener observacion. Revisar acumulacion de carga "
                "en sesiones recientes.")
    return ("Carga dentro de parametros esperados. "
            "Continuar con el plan de entrenamiento.")


def predecir_fatiga(features):
    modelo = _cargar_modelo_fatiga()
    metricas = obtener_info_modelo_fatiga()
    feature_cols = metricas["columnas_features"]
    X = pd.DataFrame([features])
    faltantes = [c for c in feature_cols if c not in X.columns]
    if faltantes:
        raise ValueError(f"Faltan columnas requeridas: {faltantes}")
    X = X[feature_cols]
    dsl_estimado = float(modelo.predict(X)[0])
    dsl_estimado = round(dsl_estimado, 1)
    umbral_bajo = metricas["umbrales_fatiga"]["bajo_max"]
    umbral_alto = metricas["umbrales_fatiga"]["moderado_max"]
    nivel = _clasificar_fatiga(dsl_estimado, umbral_bajo, umbral_alto)
    return {
        "dsl_estimado": dsl_estimado,
        "nivel_fatiga": nivel,
        "recomendacion": _generar_recomendacion(nivel),
        "modelo_version": metricas.get("modelo_version", "fatigue_rf_v1"),
    }


def recargar_modelo_fatiga():
    global _modelo_fatiga
    _modelo_fatiga = None
    print("[FATIGA] Cache de modelo invalidada")


def obtener_info_modelo_fatiga():
    global _metricas_fatiga_cache
    if _metricas_fatiga_cache is not None:
        return _metricas_fatiga_cache
    if not os.path.exists(FATIGA_METRICS_PATH):
        raise FileNotFoundError(
            "No se encontraron metricas de fatiga. "
            "Ejecuta primero POST /entrenar-modelo"
        )
    with open(FATIGA_METRICS_PATH, "r", encoding="utf-8") as f:
        _metricas_fatiga_cache = json.load(f)
    return _metricas_fatiga_cache
