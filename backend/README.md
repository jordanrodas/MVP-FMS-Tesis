# MVP Tesis — Backend

Backend Flask para el monitoreo de futbolistas con Machine Learning.

**Modulo principal — Fatiga (Fase 4):** Predice DSL (Dynamic Stress Load) como
score de fatiga por sesion usando RandomForestRegressor sobre el dataset
`football_fatigue_dsl.csv`. **Regresion**, metricas MAE/RMSE/R².

**Modulo legacy — Lesion (Fase 3):** Clasificacion binaria de riesgo de lesion
con `Injury_Next_Season` sobre el dataset universitario. Mantenido por
compatibilidad, no usar para nuevos desarrollos.

**Fase 5 — Supervivencia (experimental):** Funcional con `KaplanMeierFitter` y
`CoxPHFitter` (lifelines) sobre la tabla ``supervivencia``. No esta validada
con ``football_fatigue_dsl.csv`` porque el dataset carece de una variable
temporal util para supervivencia. Requiere datos en la tabla o seed sintetico.

## Requisitos

- Python 3.10+
- pip
- Entorno virtual (recomendado)

## Instalacion

```bash
cd backend
python -m venv venv
venv\Scripts\activate      # Windows
pip install -r requirements.txt
```

## Datasets

Colocar los archivos CSV en:

- `ml/datasets/football_fatigue_dsl.csv` — 174 registros, target `DSL` (principal)
- `ml/datasets/university_football_injury_prediction_data.csv` — 800 registros, target `Injury_Next_Season` (legacy)

## Base de datos

```bash
venv\Scripts\python -c "from database.init_db import crear_tablas; crear_tablas()"
```

## Ejecutar servidor

```bash
cd backend
venv\Scripts\python app.py
```

Servidor en `http://localhost:5000`

## Endpoints

### Jugadores
| Metodo | Ruta | Descripcion |
|---|---|---|
| GET | /jugadores | Lista todos los jugadores |
| GET | /jugadores/<id> | Obtiene un jugador por ID |
| POST | /jugadores | Crea un jugador |
| PUT | /jugadores/<id> | Actualiza un jugador |
| DELETE | /jugadores/<id> | Elimina un jugador |

### Sesiones
| Metodo | Ruta | Descripcion |
|---|---|---|
| GET | /sesiones | Lista todas las sesiones |
| POST | /sesiones | Crea una sesion de entrenamiento |
| GET | /sesiones/<jugador_id> | Sesiones de un jugador |

### Predicciones historicas
| Metodo | Ruta | Descripcion |
|---|---|---|
| GET | /predicciones | Lista predicciones guardadas |
| POST | /predicciones | Almacena una prediccion manual |

### Machine Learning — Fatiga (Fase 4, principal)
| Metodo | Ruta | Descripcion |
|---|---|---|
| POST | /entrenar-modelo | Entrena RandomForestRegressor con DSL |
| POST | /prediccion | Predice DSL / nivel de fatiga de un jugador |
| GET | /modelo-info | Metricas y umbrales del modelo de fatiga |

### Machine Learning — Lesion (Fase 3, legacy)
| Metodo | Ruta | Descripcion |
|---|---|---|
| POST | /entrenar-modelo-legacy | Entrena RandomForestClassifier con Injury_Next_Season |
| POST | /prediccion-legacy | Predice riesgo de lesion de un jugador |
| GET | /modelo-legacy-info | Metricas del modelo de lesion |

### Analisis de Supervivencia (Fase 5 — experimental)
Funcional con datos en la tabla `supervivencia` (seed disponible via
`_seed_supervivencia.py`). No validado con `football_fatigue_dsl.csv` porque
el dataset no incluye una variable temporal util.

| Metodo | Ruta | Descripcion |
|---|---|---|
| GET | /supervivencia | Lista registros de supervivencia |
| GET | /supervivencia/<id> | Detalle de un registro |
| POST | /supervivencia/registrar | Crea un registro de supervivencia |
| GET | /supervivencia/kaplan-meier | Curva Kaplan-Meier + grafico base64 |
| GET | /supervivencia/cox | Resumen del modelo Cox PH |
| GET | /supervivencia/jugador/<id> | Predice supervivencia para un jugador |

## Ejemplos de llamadas

### POST /entrenar-modelo (Fatiga — principal)
```bash
curl -X POST http://localhost:5000/entrenar-modelo
```

Respuesta:
```json
{
    "mensaje": "Modelo de fatiga entrenado correctamente",
    "modelo_version": "fatigue_rf_v1",
    "mae": 25.13,
    "rmse": 40.30,
    "r2": 0.9204,
    "umbral_bajo": 184.0,
    "umbral_alto": 258.0,
    "total_registros": 174
}
```

### POST /prediccion (Fatiga — principal)
```json
{
    "heart_rate_avg": 142,
    "hrv": 38,
    "sleep_hours": 7.2,
    "rpe": 7,
    "distance_km": 8.5,
    "sprint_count": 15,
    "accelerations": 25,
    "decelerations": 18,
    "training_load": 650,
    "recovery_time_hours": 48,
    "muscle_soreness": 3,
    "stress_level": 4,
    "hydration_status": 1,
    "injury_history": 0,
    "session_duration_min": 90,
    "player_age": 22,
    "bmi": 23.5,
    "body_fat_percent": 12
}
```

Respuesta:
```json
{
    "dsl_estimado": 72.5,
    "nivel_fatiga": "alto",
    "recomendacion": "Reducir carga las proximas 24-48h",
    "modelo_version": "fatigue_rf_v1"
}
```

### GET /modelo-info (Fatiga — principal)
```bash
curl http://localhost:5000/modelo-info
```

### POST /entrenar-modelo-legacy (Lesion — legacy)
```bash
curl -X POST http://localhost:5000/entrenar-modelo-legacy
```

Respuesta:
```json
{
    "mensaje": "Modelo legacy entrenado correctamente",
    "dataset": "University Football Injury Prediction Dataset",
    "run_id": "38f953c3e99246c68c11e7dcb42bdcb6",
    "accuracy": 0.9625,
    "precision": 1.0,
    "recall": 0.925,
    "f1": 0.961,
    "auc_roc": 0.993,
    "modelo_guardado": "ml/models/modelo_rf.pkl"
}
```

### POST /prediccion-legacy (Lesion — legacy)
```json
{
    "Age": 21,
    "Height_cm": 175,
    "Weight_kg": 70,
    "Position": "Forward",
    "Training_Hours_Per_Week": 10,
    "Matches_Played_Past_Season": 18,
    "Previous_Injury_Count": 1,
    "Knee_Strength_Score": 75,
    "Hamstring_Flexibility": 30,
    "Reaction_Time_ms": 284,
    "Balance_Test_Score": 85,
    "Sprint_Speed_10m_s": 8.1,
    "Agility_Score": 78,
    "Sleep_Hours_Per_Night": 7,
    "Stress_Level_Score": 4,
    "Nutrition_Quality_Score": 80,
    "Warmup_Routine_Adherence": 1,
    "BMI": 22.9
}
```

Respuesta:
```json
{
    "riesgo": "alto",
    "probabilidad": 0.82,
    "clase_predicha": 1
}
```

### GET /modelo-legacy-info (Lesion — legacy)
```bash
curl http://localhost:5000/modelo-legacy-info
```

### POST /jugadores
```json
{
    "nombre": "Juan Perez",
    "edad": 22,
    "posicion": "Delantero",
    "peso": 72,
    "talla": 1.78
}
```

### POST /sesiones
```json
{
    "jugador_id": 1,
    "distancia": 8.5,
    "velocidad_max": 31,
    "aceleraciones": 25,
    "desaceleraciones": 18,
    "frecuencia_cardiaca": 168,
    "rpe": 8
}
```

## MLflow UI

Para visualizar experimentos y modelos registrados:

```bash
cd backend
venv\Scripts\mlflow ui --backend-store-uri sqlite:///mlflow.db --port 5001
```

Abrir `http://localhost:5001` en el navegador.

## Estructura del proyecto

```
backend/
├── app.py
├── database/
│   ├── connection.py
│   └── init_db.py
├── routes/
│   ├── jugadores.py
│   ├── sesiones.py
│   ├── predicciones.py
│   ├── modelos.py
│   └── supervivencia.py          # Fase 5 — experimental
├── services/
│   ├── jugador_service.py
│   ├── sesion_service.py
│   ├── prediccion_service.py
│   ├── modelo_service.py
│   └── supervivencia_service.py  # Fase 5 — experimental
├── ml/
│   ├── datasets/
│   │   ├── football_fatigue_dsl.csv
│   │   └── university_football_injury_prediction_data.csv
│   ├── training/
│   │   ├── entrenar_modelo_fatiga.py          # Fase 4 — principal
│   │   ├── entrenar_modelo.py                 # Fase 3 — legacy
│   │   └── registrar_modelo.py                # Fase 3 — legacy
│   ├── preprocessing/
│   ├── models/
│   │   ├── modelo_rf.pkl                      # Legacy
│   │   ├── modelo_fatiga_rf.pkl               # Fatiga
│   │   ├── preprocessor.pkl
│   │   ├── metricas.json
│   │   └── confusion_matrix.png
│   ├── survival/
│   ├── docs/
│   │   ├── MODEL_CARD.md
│   │   └── DATASHEET.md
│   └── __init__.py
├── requirements.txt
└── README.md
```
