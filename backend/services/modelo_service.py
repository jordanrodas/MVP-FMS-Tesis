"""
modelo_service.py
=================
Servicio para cargar el modelo entrenado (Pipeline con preprocesador),
realizar predicciones con el dataset real y obtener info de MLflow.
"""

import json
import os
from functools import lru_cache
import joblib
import numpy as np
import pandas as pd
import sklearn

from ml.fatiga import PAQUETE, PREDETERMINADO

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
    from ml.training.entrenar_modelo import ALL_FEATURES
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

@lru_cache(maxsize=1)
def paquete_fatiga():
    if PAQUETE.is_file():
        paquete = joblib.load(PAQUETE)
        if paquete["comunes"]["sklearn"] != sklearn.__version__:
            raise RuntimeError("La version de scikit-learn no coincide con el entrenamiento.")
        return paquete
    # Compatibilidad con el clon que solo contiene el bosque original.
    if not os.path.isfile(FATIGA_MODEL_PATH) or not os.path.isfile(FATIGA_METRICS_PATH):
        raise FileNotFoundError("No hay un modelo DSL disponible.")
    with open(FATIGA_METRICS_PATH, encoding="utf-8") as archivo:
        info = json.load(archivo)
    return {
        "comunes": {},
        "resultados": {"rf": info},
        "modelos": {"rf": joblib.load(FATIGA_MODEL_PATH)},
    }


def obtener_info_modelo_fatiga(nombre=PREDETERMINADO, paquete=None):
    paquete = paquete or paquete_fatiga()
    if not isinstance(nombre, str) or nombre not in paquete["modelos"]:
        raise ValueError("Modelo no disponible. Consulta GET /modelos.")
    return {**paquete["comunes"], **paquete["resultados"][nombre], "id_modelo": nombre}


def listar_modelos():
    paquete = paquete_fatiga()
    return {
        "predeterminado": PREDETERMINADO,
        "validacion": paquete["comunes"].get("validacion"),
        "referencia_media": paquete["comunes"].get("referencia_media"),
        "modelos": [
            {"id": clave, "nombre": info["modelo"], "version": info["modelo_version"],
             "metricas": info["metricas"]}
            for clave, info in paquete["resultados"].items()
        ],
    }


def recargar_modelo_fatiga():
    paquete_fatiga.cache_clear()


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


def predecir_fatiga(features, nombre=PREDETERMINADO):
    paquete = paquete_fatiga()
    info = obtener_info_modelo_fatiga(nombre, paquete)
    columnas = info["columnas_features"]
    faltantes = [col for col in columnas if col not in features]
    if faltantes:
        raise ValueError(f"Faltan columnas requeridas: {faltantes}")
    valores = [features[col] for col in columnas]
    try:
        if any(isinstance(v, bool) for v in valores):
            raise ValueError()
        x = np.asarray([valores], dtype=float)
        if x.shape != (1, len(columnas)) or not np.isfinite(x).all():
            raise ValueError()
    except (ValueError, TypeError, OverflowError):
        raise ValueError("Las 33 variables deben ser numeros finitos.") from None
    dsl = round(float(paquete["modelos"][nombre].predict(x)[0]), 1)
    umbrales = info["umbrales_fatiga"]
    nivel = _clasificar_fatiga(dsl, umbrales["bajo_max"], umbrales["moderado_max"])
    return {
        "dsl_estimado": dsl,
        "nivel_fatiga": nivel,
        "recomendacion": _generar_recomendacion(nivel),
        "modelo_version": info["modelo_version"],
        "id_modelo": nombre,
    }
