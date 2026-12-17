"""
entrenar_modelo_fatiga.py
=========================
Pipeline de regresion para estimar el score DSL (Dynamic Stress Load)
como medida de fatiga/carga de sesion.

Dataset: football_fatigue_dsl.csv
Target:  DSL
Modelo:  RandomForestRegressor (scikit-learn)
Metricas: MAE, RMSE, R2
Umbrales de fatiga: percentiles 33 y 66 del DSL del dataset
"""

import json
import os
import sys
import warnings
from datetime import datetime

import joblib
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
from preprocessing.preprocesar_fatiga import preprocesar, NOMBRES_LEGIBLES

warnings.filterwarnings("ignore")

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL_PATH = os.path.join(BASE, "models", "modelo_fatiga_rf.pkl")
METRICS_PATH = os.path.join(BASE, "models", "metricas_fatiga.json")
SEED = 42
TARGET = "dsl"
MODEL_VERSION = "fatigue_rf_v1"


def _clasificar_fatiga(dsl, umbral_bajo, umbral_alto):
    if dsl < umbral_bajo:
        return "bajo"
    elif dsl < umbral_alto:
        return "moderado"
    else:
        return "alto"


def _generar_recomendacion(nivel):
    if nivel == "alto":
        return ("Monitorear al jugador y considerar sustitucion "
                "si la carga continua aumentando.")
    elif nivel == "moderado":
        return ("Mantener observacion. Revisar acumulacion de carga "
                "en sesiones recientes.")
    else:
        return ("Carga dentro de parametros esperados. "
                "Continuar con el plan de entrenamiento.")


def entrenar_fatiga():
    os.makedirs(os.path.join(BASE, "models"), exist_ok=True)
    df, resumen = preprocesar()
    target_col = TARGET
    if target_col not in df.columns:
        print(f"[FATIGA] ERROR: No se encontro columna '{target_col}'")
        print(f"  Columnas: {list(df.columns)}")
        sys.exit(1)
    feature_cols = [c for c in df.columns if c != target_col]
    print(f"\n[FATIGA] Features ({len(feature_cols)}): {feature_cols}")
    print(f"[FATIGA] Target: {target_col}")
    print(f"[FATIGA] Shape: {df.shape}")
    X = df[feature_cols].values
    y = df[target_col].values
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=SEED
    )
    print(f"[FATIGA] Train: {len(X_train)} | Test: {len(X_test)}")
    pipeline = Pipeline([
        ("scaler", StandardScaler()),
        ("regressor", RandomForestRegressor(
            n_estimators=100, max_depth=12, random_state=SEED, n_jobs=-1
        ))
    ])
    print("[FATIGA] Entrenando RandomForestRegressor...")
    pipeline.fit(X_train, y_train)
    y_pred = pipeline.predict(X_test)
    y_pred_train = pipeline.predict(X_train)
    mae = mean_absolute_error(y_test, y_pred)
    mse = mean_squared_error(y_test, y_pred)
    rmse = np.sqrt(mse)
    r2 = r2_score(y_test, y_pred)
    r2_train = r2_score(y_train, y_pred_train)
    print(f"\n[FATIGA] Metricas:")
    print(f"  MAE (test):  {mae:.2f}")
    print(f"  RMSE (test): {rmse:.2f}")
    print(f"  R2  (test):  {r2:.4f}")
    print(f"  R2  (train): {r2_train:.4f}")
    umbral_bajo = float(df[target_col].quantile(0.33))
    umbral_alto = float(df[target_col].quantile(0.66))
    print(f"\n[FATIGA] Umbrales de fatiga (percentiles del dataset):")
    print(f"  Bajo    < {umbral_bajo:.1f}")
    print(f"  Moderado < {umbral_alto:.1f}")
    print(f"  Alto    >= {umbral_alto:.1f}")
    rf_modelo = pipeline.named_steps["regressor"]
    importancia = dict(zip(feature_cols, rf_modelo.feature_importances_.tolist()))
    top_features = sorted(importancia.items(), key=lambda x: -x[1])[:10]
    print(f"\n[FATIGA] Top 10 features por importancia:")
    for feat, imp in top_features:
        print(f"  {feat}: {imp:.4f}")
    metricas = {
        "modelo": "RandomForestRegressor",
        "modelo_version": MODEL_VERSION,
        "fecha_entrenamiento": datetime.now().isoformat(),
        "dataset": "football_fatigue_dsl.csv",
        "target": target_col,
        "columnas_features": feature_cols,
        "total_registros": len(df),
        "train_size": len(X_train),
        "test_size": len(X_test),
        "semilla": SEED,
        "hiperparametros": {
            "n_estimators": 100,
            "max_depth": 12,
            "n_jobs": -1,
        },
        "metricas": {
            "mae": round(mae, 4),
            "mse": round(mse, 4),
            "rmse": round(rmse, 4),
            "r2": round(r2, 4),
            "r2_train": round(r2_train, 4),
        },
        "umbrales_fatiga": {
            "bajo_max": round(umbral_bajo, 1),
            "moderado_max": round(umbral_alto, 1),
            "metodo": "percentiles_33_66_dataset",
        },
        "importancia_features": {str(k): round(float(v), 4) for k, v in
                                 sorted(importancia.items(), key=lambda x: -x[1])},
        "estadisticas_target": resumen.get("target_stats", {}),
        "mapeo_columnas": NOMBRES_LEGIBLES,
        "columnas_modelo": feature_cols,
        "columnas_requeridas_api": [NOMBRES_LEGIBLES.get(c, c) for c in feature_cols],
    }
    joblib.dump(pipeline, MODEL_PATH)
    print(f"\n[FATIGA] Modelo guardado: {MODEL_PATH}")
    with open(METRICS_PATH, "w", encoding="utf-8") as f:
        json.dump(metricas, f, indent=2, ensure_ascii=False)
    print(f"[FATIGA] Metricas guardadas: {METRICS_PATH}")
    return {
        "modelo_version": MODEL_VERSION,
        "mae": round(float(mae), 4),
        "rmse": round(float(rmse), 4),
        "r2": round(float(r2), 4),
        "umbral_bajo": round(umbral_bajo, 1),
        "umbral_alto": round(umbral_alto, 1),
        "total_registros": len(df),
        "columnas_requeridas": [NOMBRES_LEGIBLES.get(c, c) for c in feature_cols],
    }


if __name__ == "__main__":
    resultado = entrenar_fatiga()
    print(f"\nResultado final:")
    print(json.dumps(resultado, indent=2))
