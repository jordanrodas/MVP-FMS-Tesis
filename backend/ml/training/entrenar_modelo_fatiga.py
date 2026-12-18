"""Comparacion reproducible de regresores DSL. Ejecutar desde backend/."""
import argparse
import hashlib
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
import pandas as pd
import sklearn
from sklearn.dummy import DummyRegressor
from sklearn.ensemble import ExtraTreesRegressor, GradientBoostingRegressor, RandomForestRegressor
from sklearn.linear_model import Ridge
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
from sklearn.model_selection import GroupKFold, cross_val_predict
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from ml.fatiga import PAQUETE, guardar_paquete
from ml.preprocessing.preprocesar_fatiga import DATASET_PATH, NOMBRES_LEGIBLES, cargar_datos

SEED = 42
COLUMNAS = [nombre for nombre in NOMBRES_LEGIBLES.values() if nombre != "dsl"]


def candidatos():
    arboles = dict(n_estimators=100, max_depth=12, random_state=SEED, n_jobs=1)
    return {
        "rf": RandomForestRegressor(**arboles),
        "ridge": Ridge(alpha=1.0),
        "extra_trees": ExtraTreesRegressor(**arboles),
        "gradient_boosting": GradientBoostingRegressor(
            n_estimators=100, learning_rate=0.1, max_depth=3, random_state=SEED
        ),
    }


def preparar_datos(df):
    esperadas = ["id", *COLUMNAS, "dsl"]
    if df.columns.has_duplicates or set(df.columns) != set(esperadas):
        raise ValueError("Se requiere ID, las 33 columnas del cuestionario y DSL sin duplicados.")
    grupos = df["id"]
    if grupos.isna().any() or grupos.nunique() < 5:
        raise ValueError("Se requieren al menos cinco ID distintos y sin valores nulos.")
    datos = df[COLUMNAS + ["dsl"]].apply(pd.to_numeric, errors="coerce")
    if not np.isfinite(datos.to_numpy()).all() or datos["dsl"].nunique() < 2:
        raise ValueError("Se requieren valores finitos y mas de un valor de DSL.")
    return datos[COLUMNAS].to_numpy(), datos["dsl"].to_numpy(), grupos.to_numpy()


def particiones(x, y, grupos):
    return list(GroupKFold(n_splits=5, shuffle=True, random_state=SEED).split(x, y, grupos))


def evaluar(modelo, x, y, pliegues):
    # Cada fila se predice sin haber utilizado ninguna fila de su ID al ajustar.
    pred = cross_val_predict(modelo, x, y, cv=pliegues)
    mse = mean_squared_error(y, pred)
    return {
        "mae": round(float(mean_absolute_error(y, pred)), 4),
        "mse": round(float(mse), 4),
        "rmse": round(float(np.sqrt(mse)), 4),
        "r2": round(float(r2_score(y, pred)), 4),
    }


def entrenar_fatiga(ruta=None, destino=PAQUETE):
    ruta = Path(ruta or os.getenv("FMS_DATASET_PATH", DATASET_PATH))
    x, y, grupos = preparar_datos(cargar_datos(ruta))
    pliegues = particiones(x, y, grupos)
    huella = hashlib.sha256(ruta.read_bytes()).hexdigest()
    fecha = datetime.now(timezone.utc)
    version = fecha.strftime("%Y%m%dT%H%M%S%fZ")
    bajo, alto = np.quantile(y, [0.33, 0.66]).tolist()
    if bajo >= alto:
        raise ValueError("El conjunto no permite distinguir tres niveles de DSL.")
    comunes = {
        "fecha_entrenamiento": fecha.isoformat(),
        "dataset_sha256": huella,
        "sklearn": sklearn.__version__,
        "total_registros": len(y),
        "semilla": SEED,
        "target": "dsl",
        "columnas_features": COLUMNAS,
        "columnas_requeridas_api": COLUMNAS,
        "columnas_modelo": COLUMNAS,
        "validacion": {
            "metodo": "GroupKFold por ID, predicciones fuera de muestra",
            "grupos": int(len(np.unique(grupos))),
            "filas_por_pliegue": [len(test) for _, test in pliegues],
        },
        "referencia_media": evaluar(DummyRegressor(strategy="mean"), x, y, pliegues),
        "umbrales_fatiga": {
            "bajo_max": round(bajo, 1), "moderado_max": round(alto, 1),
            "metodo": "percentiles_33_66_dataset",
        },
    }
    modelos, resultados = {}, {}
    for nombre, estimador in candidatos().items():
        pipeline = make_pipeline(StandardScaler(), estimador)
        metricas = evaluar(pipeline, x, y, pliegues)
        # Se conserva el ajuste final con todas las filas, no el de un pliegue.
        modelos[nombre] = pipeline.fit(x, y)
        info = {
            "modelo": type(estimador).__name__,
            "modelo_version": f"fatigue_{nombre}_{version}",
            "metricas": metricas,
            "hiperparametros": estimador.get_params(),
        }
        if hasattr(estimador, "feature_importances_"):
            info["importancia_features"] = dict(zip(COLUMNAS, estimador.feature_importances_.tolist()))
        resultados[nombre] = info

    guardar_paquete({"comunes": comunes, "resultados": resultados, "modelos": modelos}, destino)
    return {**comunes, "resultados": resultados}


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--csv", type=Path)
    cli.add_argument("--salida", type=Path, default=PAQUETE)
    cli.add_argument("--informe", type=Path, help="JSON de resultados sin registros individuales")
    args = cli.parse_args()
    informe = entrenar_fatiga(args.csv, args.salida)
    if args.informe:
        args.informe.write_text(json.dumps(informe, indent=2, ensure_ascii=False, allow_nan=False) + "\n", encoding="utf-8")
    print("Referencia (media)", informe["referencia_media"])
    for clave, info in informe["resultados"].items():
        print(clave, info["metricas"])
