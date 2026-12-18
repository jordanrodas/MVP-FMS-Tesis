"""
preprocesar_fatiga.py
=====================
Limpieza, normalizacion de columnas y EDA basico del dataset
football_fatigue_dsl.csv antes del entrenamiento.

Pasos:
  1. Carga con encoding latino para preservar caracteres espanoles
  2. Normaliza nombres de columna: reemplaza espacios, acentos y caracteres especiales
  3. Elimina columnas no predictoras (ID)
  4. Imprime estadisticas descriptivas, correlacion con DSL, deteccion de outliers
  5. Retorna un DataFrame limpio y diccionario de metadatos
"""

import io
import json
import os
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.path.join(BASE, "datasets", "football_fatigue_dsl.csv")
REPORTS_DIR = os.path.join(BASE, "datasets", "reports")

TARGET = "DSL"

COLUMNAS_NO_PREDICTORAS = ["id"]

# Mapa de nombres normalizados a nombres legibles para API
NOMBRES_LEGIBLES = {
    "parte": "parte",
    "tipo_f11": "tipo_f11",
    "tipo_fsala": "tipo_fsala",
    "tipo_entreno": "tipo_entreno",
    "distanciatotal1": "dist_total_1",
    "correraltavelocidad1": "correr_alta_vel_1",
    "distanciaaltaintensidad1": "dist_alta_int_1",
    "distanciaporminuto1": "dist_por_min_1",
    "segmento1": "segmento_1",
    "distanciatotal2": "dist_total_2",
    "correraltavelocidad2": "correr_alta_vel_2",
    "distanciaaltaintensidad2": "dist_alta_int_2",
    "distanciaporminuto2": "dist_por_min_2",
    "segmento2": "segmento_2",
    "distanciatotal3": "dist_total_3",
    "correraltavelocidad3": "correr_alta_vel_3",
    "distanciaaltaintensidad3": "dist_alta_int_3",
    "distanciaporminuto3": "dist_por_min_3",
    "segmento3": "segmento_3",
    "subsegmento": "subsegmento",
    "tiemporestante": "tiempo_restante",
    "impactos": "impactos",
    "maxima_velocidad": "velocidad_max",
    "no_de_sprints": "num_sprints",
    "distancia_de_sprint": "dist_sprint",
    "aceleraciones": "aceleraciones",
    "desaceleraciones": "desaceleraciones",
    "calorias": "calorias",
    "hsr_por_minuto": "hsr_por_min",
    "hid_por_minuto": "hid_por_min",
    "distancia_de_sprint_por_minuto": "dist_sprint_por_min",
    "step_balance_l": "step_balance_l",
    "step_balance_r": "step_balance_r",
    "dsl": "dsl",
}


def _nombre_limpo(col):
    n = col.strip()
    for a, s in [("á", "a"), ("é", "e"), ("í", "i"), ("ó", "o"), ("ú", "u"),
                 ("ñ", "n"), ("(", ""), (")", ""), (" ", "_"), (".", "_"),
                 ("-", "_"), ("/", "_")]:
        n = n.replace(a, s)
    n = n.lower()
    n = n.encode("ascii", errors="replace").decode("ascii")
    while "__" in n:
        n = n.replace("__", "_")
    return n.strip("_")


def _normalizar_columnas(df_orig):
    mapeo_base = {col: _nombre_limpo(col) for col in df_orig.columns}
    mapeo_final = {}
    for orig, nombre_normalizado in mapeo_base.items():
        nombre_legible = NOMBRES_LEGIBLES.get(nombre_normalizado, nombre_normalizado)
        mapeo_final[orig] = nombre_legible
    print(f"[PREPROC] Columnas normalizadas:")
    for orig, nuevo in mapeo_final.items():
        if orig != nuevo:
            print(f"  '{orig}' -> '{nuevo}'")
    return df_orig.rename(columns=mapeo_final)


def _eda_basico(df, target_col, output_dir):
    print(f"\n{'='*60}")
    print(f"[EDA] Dataset: {DATASET_PATH}")
    print(f"[EDA] Shape: {df.shape}")
    print(f"[EDA] Columnas: {list(df.columns)}")
    print(f"\n[EDA] Tipos de datos:")
    print(df.dtypes.to_string())
    print(f"\n[EDA] Valores nulos por columna:")
    nulos = df.isnull().sum()
    print(nulos[nulos > 0].to_string() if nulos.any() else "  (ninguno)")
    print(f"\n[EDA] Estadisticas descriptivas (DSL - target):")
    print(df[target_col].describe().to_string())
    print(f"\n[EDA] Distribucion de DSL por percentiles:")
    for p in [10, 25, 33, 50, 66, 75, 90]:
        print(f"  Percentil {p:2d}: {df[target_col].quantile(p/100):.1f}")
    corr_target = df.select_dtypes(include=[np.number]).corr()[target_col].drop(target_col).sort_values(ascending=False)
    print(f"\n[EDA] Top 10 correlaciones con {target_col}:")
    print(corr_target.head(10).to_string())
    print(f"\n[EDA] Bottom 5 correlaciones con {target_col}:")
    print(corr_target.tail(5).to_string())
    fig, axes = plt.subplots(1, 2, figsize=(12, 4))
    axes[0].hist(df[target_col], bins=20, edgecolor="black", alpha=0.7, color="steelblue")
    axes[0].set_title(f"Histograma {target_col}")
    axes[0].set_xlabel(target_col)
    axes[0].set_ylabel("Frecuencia")
    axes[1].boxplot(df[target_col], patch_artist=True, boxprops=dict(facecolor="lightblue"))
    axes[1].set_title(f"Boxplot {target_col}")
    axes[1].set_ylabel(target_col)
    plt.tight_layout()
    fig_path = os.path.join(output_dir, "eda_fatiga.png")
    fig.savefig(fig_path, dpi=100, bbox_inches="tight")
    plt.close(fig)
    print(f"\n[EDA] Grafico guardado: {fig_path}")
    q1 = df[target_col].quantile(0.25)
    q3 = df[target_col].quantile(0.75)
    iqr = q3 - q1
    outliers = df[(df[target_col] < q1 - 1.5 * iqr) | (df[target_col] > q3 + 1.5 * iqr)]
    print(f"\n[EDA] Outliers en {target_col} (IQR): {len(outliers)} filas")
    if len(outliers) > 0:
        print(f"  Rango esperado: [{q1 - 1.5 * iqr:.1f}, {q3 + 1.5 * iqr:.1f}]")
        print(f"  Valores extremos: min={df[target_col].min()}, max={df[target_col].max()}")
    resumen = {
        "shape": list(df.shape),
        "columnas": list(df.columns),
        "nulos_totales": int(nulos.sum()),
        "target": target_col,
        "target_stats": {
            "min": float(df[target_col].min()),
            "max": float(df[target_col].max()),
            "mean": float(df[target_col].mean()),
            "std": float(df[target_col].std()),
            "p33": float(df[target_col].quantile(0.33)),
            "p66": float(df[target_col].quantile(0.66)),
        },
        "top_correlaciones": {str(k): float(v) for k, v in corr_target.head(5).items()},
        "outliers_iqr": int(len(outliers)),
    }
    return resumen


def _detectar_temporal(df):
    candidatos = [c for c in df.columns if any(k in c.lower() for k in
                  ("duration", "minuto", "minute", "tiempo", "time", "elapsed",
                   "session_time", "duracion", "duración"))]
    return candidatos


def cargar_datos(ruta):
    """Conservar el ID hasta preparar las particiones, nunca como predictor."""
    print(f"[PREPROC] Cargando dataset: {ruta}")
    try:
        df = pd.read_csv(ruta, encoding="utf-8")
    except UnicodeDecodeError:
        df = pd.read_csv(ruta, encoding="latin-1")
    print(f"[PREPROC] Shape original: {df.shape}")
    print(f"[PREPROC] Columnas originales: {list(df.columns)}")
    return _normalizar_columnas(df)


def preprocesar(ruta=None, output_dir=None):
    output_dir = output_dir or REPORTS_DIR
    os.makedirs(output_dir, exist_ok=True)
    df_clean = cargar_datos(ruta or DATASET_PATH)
    target_col = "dsl"
    if target_col not in df_clean.columns:
        print(f"[ERROR] No se encontro columna objetivo '{target_col}' en el dataset.")
        print(f"  Columnas disponibles: {list(df_clean.columns)}")
        sys.exit(1)
    for col in COLUMNAS_NO_PREDICTORAS:
        if col in df_clean.columns:
            print(f"[PREPROC] Eliminando columna no predictora: {col}")
            df_clean = df_clean.drop(columns=[col])
    resumen = _eda_basico(df_clean, target_col, output_dir)
    cols_temporales = _detectar_temporal(df_clean)
    resumen["columnas_temporales_encontradas"] = cols_temporales
    if cols_temporales:
        print(f"\n[PREPROC] Columnas con posible significado temporal: {cols_temporales}")
    else:
        print(f"\n[PREPROC] No se detectaron columnas temporales utiles.")
    resumen_path = os.path.join(output_dir, "resumen_preprocesamiento.json")
    with open(resumen_path, "w", encoding="utf-8") as f:
        json.dump(resumen, f, indent=2, ensure_ascii=False)
    print(f"[PREPROC] Resumen guardado: {resumen_path}")
    return df_clean, resumen


if __name__ == "__main__":
    df, resumen = preprocesar()
    print(f"\n[PREPROC] DataFrame listo: {df.shape}")
