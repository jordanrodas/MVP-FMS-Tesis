"""
entrenar_modelo.py
==================
Pipeline completo de entrenamiento con MLflow.
Dataset real: University Football Injury Prediction Dataset.

1. Carga el CSV real, calcula hash SHA-256
2. Separa features numericas y categoricas
3. Aplica StandardScaler + OneHotEncoder via ColumnTransformer
4. Entrena RandomForestClassifier con train/test split
5. Calcula accuracy, precision, recall, f1, auc-roc
6. Genera matriz de confusion PNG
7. Guarda modelo con Joblib + preprocesador
8. Registra experimento en MLflow (params, metrics, artifacts)
9. Registra modelo en MLflow Model Registry (alias: candidato)
"""

import hashlib
import json
import os
import warnings
from pathlib import Path

import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import mlflow
import mlflow.sklearn
import numpy as np
import pandas as pd
from mlflow.models import infer_signature
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import (
    accuracy_score, classification_report, confusion_matrix,
    precision_score, recall_score, f1_score, roc_auc_score
)
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

warnings.filterwarnings("ignore")

# ── Rutas ────────────────────────────────────────────
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.path.join(BASE, "datasets", "university_football_injury_prediction_data.csv")
MODEL_PATH = os.path.join(BASE, "models", "modelo_rf.pkl")
PREPROC_PATH = os.path.join(BASE, "models", "preprocessor.pkl")
METRICS_PATH = os.path.join(BASE, "models", "metricas.json")
CONFUSION_PATH = os.path.join(BASE, "models", "confusion_matrix.png")
MLFLOW_ROOT = Path(os.getenv("FMS_MLFLOW_DIR", Path(BASE) / "mlruns")).resolve()
MLFLOW_ROOT.mkdir(parents=True, exist_ok=True)

MLFLOW_DB = MLFLOW_ROOT / "mlflow.db"
MLFLOW_ARTIFACTS = MLFLOW_ROOT / "artifacts"
MLFLOW_ARTIFACTS.mkdir(parents=True, exist_ok=True)

# ── MLflow config ────────────────────────────────────
MLFLOW_TRACKING_URI = f"sqlite:///{MLFLOW_DB.as_posix()}"
MLFLOW_ARTIFACTS_URI = MLFLOW_ARTIFACTS.as_uri()
EXPERIMENT_NAME = "rendimiento-futbolistas"
MODEL_REGISTRY_NAME = "modelo_riesgo_rendimiento"
ALIAS = "candidato"
SEED = 42

# ── Columnas ─────────────────────────────────────────
TARGET = "Injury_Next_Season"
CATEGORICAL_FEATURES = ["Position"]
NUMERICAL_FEATURES = [
    "Age",
    "Height_cm",
    "Weight_kg",
    "Training_Hours_Per_Week",
    "Matches_Played_Past_Season",
    "Previous_Injury_Count",
    "Knee_Strength_Score",
    "Hamstring_Flexibility",
    "Reaction_Time_ms",
    "Balance_Test_Score",
    "Sprint_Speed_10m_s",
    "Agility_Score",
    "Sleep_Hours_Per_Night",
    "Stress_Level_Score",
    "Nutrition_Quality_Score",
    "Warmup_Routine_Adherence",
    "BMI"
]
ALL_FEATURES = NUMERICAL_FEATURES + CATEGORICAL_FEATURES  # 18 features


# ── Funciones auxiliares ─────────────────────────────

def _calcular_hash(ruta):
    sha = hashlib.sha256()
    with open(ruta, "rb") as f:
        for bloque in iter(lambda: f.read(65536), b""):
            sha.update(bloque)
    return sha.hexdigest()


def _generar_matriz_confusion(y_test, y_pred, ruta):
    cm = confusion_matrix(y_test, y_pred)
    fig, ax = plt.subplots(figsize=(5, 4))
    im = ax.imshow(cm, interpolation="nearest", cmap=plt.cm.Blues)
    ax.figure.colorbar(im, ax=ax)
    ax.set(
        xticks=[0, 1], yticks=[0, 1],
        xticklabels=["No lesion", "Lesion"],
        yticklabels=["No lesion", "Lesion"],
        xlabel="Prediccion", ylabel="Real"
    )
    for i in range(2):
        for j in range(2):
            ax.text(j, i, str(cm[i, j]), ha="center", va="center")
    plt.tight_layout()
    fig.savefig(ruta)
    plt.close(fig)


# ── Pipeline principal ───────────────────────────────

def entrenar():
    """
    Ejecuta el pipeline completo de entrenamiento con MLflow.

    Retorna dict con: run_id, accuracy, precision, recall, f1, auc_roc
    """

    # 1. Carga del dataset
    print("[ML] Cargando dataset real...")
    df = pd.read_csv(DATASET_PATH)
    total_registros = len(df)
    print(f"[ML] Registros cargados: {total_registros}")

    # Verificar columnas esperadas
    columnas_reales = list(df.columns)
    print(f"[ML] Columnas detectadas: {columnas_reales}")

    # Validacion 1: columnas de features
    faltantes_features = [c for c in ALL_FEATURES if c not in columnas_reales]
    if faltantes_features:
        raise ValueError(
            f"Faltan columnas de features en el CSV: {faltantes_features}\n"
            f"Columnas esperadas: {ALL_FEATURES}\n"
            f"Columnas encontradas: {columnas_reales}"
        )

    # Validacion 2: columna target
    if TARGET not in columnas_reales:
        raise ValueError(
            f"Falta la columna objetivo '{TARGET}' en el CSV.\n"
            f"Columnas encontradas: {columnas_reales}"
        )

    dataset_hash = _calcular_hash(DATASET_PATH)
    print(f"[ML] SHA-256: {dataset_hash[:16]}...")

    # 2. Separar X / y
    X = df[ALL_FEATURES]
    y = df[TARGET]

    # 3. Auto-crear directorio models/
    os.makedirs(os.path.join(BASE, "models"), exist_ok=True)

    print(f"[ML] Distribucion target:\n{y.value_counts().to_dict()}")

    # 4. Train / Test split
    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=SEED, stratify=y
    )
    print(f"[ML] Train: {len(X_train)} | Test: {len(X_test)}")

    # 5. Preprocesamiento con ColumnTransformer
    print("[ML] Construyendo pipeline de preprocesamiento...")
    preprocessor = ColumnTransformer(
        transformers=[
            ("num", StandardScaler(), NUMERICAL_FEATURES),
            ("cat", OneHotEncoder(handle_unknown="ignore", sparse_output=False), CATEGORICAL_FEATURES)
        ]
    )

    # 5. Pipeline completo (preprocesamiento + clasificador)
    modelo = Pipeline(steps=[
        ("preprocessor", preprocessor),
        ("classifier", RandomForestClassifier(
            n_estimators=100,
            max_depth=10,
            random_state=SEED,
            class_weight="balanced"
        ))
    ])

    print("[ML] Entrenando Random Forest...")
    modelo.fit(X_train, y_train)

    # 6. Evaluacion
    y_train_pred = modelo.predict(X_train)
    y_test_pred = modelo.predict(X_test)
    y_test_proba = modelo.predict_proba(X_test)

    accuracy_train = accuracy_score(y_train, y_train_pred)
    accuracy_test = accuracy_score(y_test, y_test_pred)

    precision = precision_score(y_test, y_test_pred, pos_label=1, zero_division=0)
    recall = recall_score(y_test, y_test_pred, pos_label=1, zero_division=0)
    f1 = f1_score(y_test, y_test_pred, pos_label=1, zero_division=0)
    auc_roc = roc_auc_score(y_test, y_test_proba[:, 1])

    print(f"[ML] Accuracy test:  {accuracy_test:.4f}")
    print(f"[ML] Precision:      {precision:.4f}")
    print(f"[ML] Recall:         {recall:.4f}")
    print(f"[ML] F1-score:       {f1:.4f}")
    print(f"[ML] AUC-ROC:        {auc_roc:.4f}")

    # Reporte completo
    reporte = classification_report(
        y_test, y_test_pred, output_dict=True, target_names=["No lesion", "Lesion"]
    )

    # Importancia (solo del clasificador, no del pipeline completo)
    rf_modelo = modelo.named_steps["classifier"]
    importancia = dict(zip(
        modelo.named_steps["preprocessor"].get_feature_names_out(),
        rf_modelo.feature_importances_.tolist()
    ))

    # 7. Preparar metricas (run_id se asigna dentro del bloque MLflow)
    reporte_plano = {}
    for k, v in reporte.items():
        if isinstance(v, dict):
            reporte_plano[str(k)] = {
                str(ks): round(vs, 4) if isinstance(vs, float) else vs
                for ks, vs in v.items()
            }
        else:
            reporte_plano[str(k)] = round(v, 4) if isinstance(v, float) else v

    metricas = {
        "dataset": "University Football Injury Prediction Dataset",
        "target": TARGET,
        "run_id": None,
        "accuracy_train": round(accuracy_train, 4),
        "accuracy_test": round(accuracy_test, 4),
        "precision": round(precision, 4),
        "recall": round(recall, 4),
        "f1_score": round(f1, 4),
        "auc_roc": round(auc_roc, 4),
        "reporte_clasificacion": reporte_plano,
        "importancia_features": importancia,
        "total_registros": total_registros,
        "features_numericas": NUMERICAL_FEATURES,
        "features_categoricas": CATEGORICAL_FEATURES,
        "dataset_hash": dataset_hash,
        "dataset_path": DATASET_PATH,
        "algoritmo": "RandomForestClassifier",
        "semilla": SEED
    }

    # Matriz de confusion
    _generar_matriz_confusion(y_test, y_test_pred, CONFUSION_PATH)
    print(f"[ML] Matriz de confusion guardada en {CONFUSION_PATH}")

    # 8. Guardar modelos con Joblib
    joblib.dump(modelo, MODEL_PATH)
    joblib.dump(preprocessor, PREPROC_PATH)
    print(f"[ML] Modelo guardado en {MODEL_PATH}")
    print(f"[ML] Preprocesador guardado en {PREPROC_PATH}")

    # 9. Registro en MLflow
    print("[ML] Registrando experimento en MLflow...")
    mlflow.set_tracking_uri(MLFLOW_TRACKING_URI)

    client = mlflow.MlflowClient()
    experimento = client.get_experiment_by_name(EXPERIMENT_NAME)

    if experimento is None:
        experiment_id = client.create_experiment(
        EXPERIMENT_NAME,
        artifact_location=MLFLOW_ARTIFACTS_URI
    )
    else:
        experiment_id = experimento.experiment_id   
    

    with mlflow.start_run(experiment_id=experimento.experiment_id) as run:
        run_id = run.info.run_id
        metricas["run_id"] = run_id

        # Guardar metricas.json ahora que tenemos run_id
        with open(METRICS_PATH, "w", encoding="utf-8") as f:
            json.dump(metricas, f, indent=2, ensure_ascii=False)
        print(f"[ML] Metricas guardadas en {METRICS_PATH}")

        # Parametros
        mlflow.log_param("algoritmo", "RandomForestClassifier")
        mlflow.log_param("semilla", SEED)
        mlflow.log_param("dataset_path", DATASET_PATH)
        mlflow.log_param("dataset_hash", dataset_hash)
        mlflow.log_param("features", ",".join(ALL_FEATURES))
        mlflow.log_param("target", TARGET)
        mlflow.log_param("train_size", len(X_train))
        mlflow.log_param("test_size", len(X_test))
        mlflow.log_param("n_estimators", 100)
        mlflow.log_param("max_depth", 10)
        mlflow.log_param("random_state", SEED)

        # Metricas
        mlflow.log_metric("accuracy", accuracy_test)
        mlflow.log_metric("precision", precision)
        mlflow.log_metric("recall", recall)
        mlflow.log_metric("f1", f1)
        mlflow.log_metric("auc_roc", auc_roc)

        # Artefactos
        mlflow.log_artifact(METRICS_PATH, artifact_path="metrics")
        mlflow.log_artifact(CONFUSION_PATH, artifact_path="metrics")
        mlflow.log_artifact(MODEL_PATH, artifact_path="model")
        mlflow.log_artifact(PREPROC_PATH, artifact_path="model")

        # Firmar modelo y registrar en Model Registry
        signature = infer_signature(X_test, y_test_pred)
        model_info = mlflow.sklearn.log_model(
            sk_model=modelo,
            artifact_path="model_sklearn",
            signature=signature,
            registered_model_name=MODEL_REGISTRY_NAME
        )

        # Model Registry: alias + tags (usando el version de log_model)
        client = mlflow.MlflowClient()
        try:
            ultima_version = model_info.registered_model_version
            if ultima_version:
                client.set_registered_model_alias(MODEL_REGISTRY_NAME, ALIAS, ultima_version)
                client.set_model_version_tag(MODEL_REGISTRY_NAME, ultima_version, "tipo_modelo", "RandomForest")
                client.set_model_version_tag(MODEL_REGISTRY_NAME, ultima_version, "proyecto", "MVP tesis rendimiento futbolistas")
                client.set_model_version_tag(MODEL_REGISTRY_NAME, ultima_version, "dataset", "University Football Injury Prediction Dataset")
                print(f"[ML] Modelo registrado: {MODEL_REGISTRY_NAME} v{ultima_version} (alias: {ALIAS})")
        except Exception as e:
            print(f"[ML] Advertencia en registry: {e}")

    print(f"[ML] MLflow run_id: {run_id}")
    print("[ML] Entrenamiento completado.")

    return {
        "run_id": run_id,
        "accuracy": round(accuracy_test, 4),
        "precision": round(precision, 4),
        "recall": round(recall, 4),
        "f1": round(f1, 4),
        "auc_roc": round(auc_roc, 4),
        "modelo_guardado": "ml/models/modelo_rf.pkl"
    }


if __name__ == "__main__":
    resultado = entrenar()
    print("\nResultado:")
    print(json.dumps(resultado, indent=2))
