"""
registrar_modelo.py
===================
Script standalone para registrar un modelo previamente entrenado
en MLflow Model Registry con alias y tags.

Uso:
    python registrar_modelo.py

Requiere que exista ml/models/modelo_rf.pkl
(es decir, haber ejecutado entrenar_modelo.py al menos una vez)
"""

import json
import os
import sys
from pathlib import Path

import joblib
import mlflow
import pandas as pd
from mlflow.models import infer_signature
from sklearn.model_selection import train_test_split

# Rutas (misma base que entrenar_modelo.py)
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.path.join(BASE, "datasets", "university_football_injury_prediction_data.csv")
MODEL_PATH = os.path.join(BASE, "models", "modelo_rf.pkl")
METRICS_PATH = os.path.join(BASE, "models", "metricas.json")
MLFLOW_ROOT = Path(os.getenv("FMS_MLFLOW_DIR", Path(BASE) / "mlruns")).resolve()
MLFLOW_DB = MLFLOW_ROOT / "mlflow.db"

MLFLOW_TRACKING_URI = f"sqlite:///{MLFLOW_DB.as_posix()}"
EXPERIMENT_NAME = "rendimiento-futbolistas"
MODEL_REGISTRY_NAME = "modelo_riesgo_rendimiento"
ALIAS = "candidato"
# Mismas features que entrenar_modelo.py
TARGET = "Injury_Next_Season"
CATEGORICAL_FEATURES = ["Position"]
NUMERICAL_FEATURES = [
    "Age", "Height_cm", "Weight_kg", "Training_Hours_Per_Week",
    "Matches_Played_Past_Season", "Previous_Injury_Count",
    "Knee_Strength_Score", "Hamstring_Flexibility", "Reaction_Time_ms",
    "Balance_Test_Score", "Sprint_Speed_10m_s", "Agility_Score",
    "Sleep_Hours_Per_Night", "Stress_Level_Score", "Nutrition_Quality_Score",
    "Warmup_Routine_Adherence", "BMI"
]
FEATURES = NUMERICAL_FEATURES + CATEGORICAL_FEATURES


def registrar():
    """Carga el modelo desde Joblib y lo registra en MLflow."""

    if not os.path.exists(MODEL_PATH):
        print("[ERROR] No existe modelo entrenado en", MODEL_PATH)
        sys.exit(1)

    print("[MLflow] Cargando modelo desde Joblib...")
    modelo = joblib.load(MODEL_PATH)

    # Cargar dataset para signature
    print("[MLflow] Cargando dataset para inferir firma...")
    df = pd.read_csv(DATASET_PATH)
    X = df[FEATURES]
    y = df[TARGET]
    _, X_test, _, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )
    y_pred = modelo.predict(X_test)
    signature = infer_signature(X_test, y_pred)

    # Configurar MLflow
    mlflow.set_tracking_uri(MLFLOW_TRACKING_URI)
    experimento = mlflow.set_experiment(EXPERIMENT_NAME)

    with mlflow.start_run(experiment_id=experimento.experiment_id) as run:
        run_id = run.info.run_id
        print(f"[MLflow] Run ID: {run_id}")

        # Cargar metricas previas
        if os.path.exists(METRICS_PATH):
            with open(METRICS_PATH, "r", encoding="utf-8") as f:
                metricas = json.load(f)
            for k in ("accuracy_train", "accuracy_test", "precision",
                      "recall", "f1_score", "auc_roc"):
                if k in metricas:
                    mlflow.log_metric(k, metricas[k])

        mlflow.log_param("modo", "registro_manual")
        mlflow.log_param("modelo_origen", MODEL_PATH)

        # Loguear modelo en MLflow
        mlflow.sklearn.log_model(
            sk_model=modelo,
            artifact_path="model",
            signature=signature,
            registered_model_name=MODEL_REGISTRY_NAME
        )

        # Registrar con alias
        client = mlflow.MlflowClient()
        try:
            version = client.get_latest_versions(MODEL_REGISTRY_NAME, stages=["None"])
            if version:
                ultima_version = version[0].version
                client.set_registered_model_alias(
                    MODEL_REGISTRY_NAME, ALIAS, ultima_version
                )
                client.set_model_version_tag(
                    MODEL_REGISTRY_NAME, ultima_version,
                    "tipo_modelo", "RandomForest"
                )
                client.set_model_version_tag(
                    MODEL_REGISTRY_NAME, ultima_version,
                    "proyecto", "MVP tesis rendimiento futbolistas"
                )
                print(f"[MLflow] Registrado: {MODEL_REGISTRY_NAME} v{ultima_version} (alias: {ALIAS})")
        except Exception as e:
            print(f"[MLflow] Advertencia: {e}")

    print("[MLflow] Registro completado.")


if __name__ == "__main__":
    registrar()
