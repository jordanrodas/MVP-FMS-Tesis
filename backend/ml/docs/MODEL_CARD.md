# Model Card: MVP Tesis

## Modelo principal — Fatiga (Fase 4)

### Descripcion
Modelo de regresion para estimar el **DSL (Dynamic Stress Load)** de un futbolista durante una sesion de entrenamiento, como score de fatiga/carga. Orientado a apoyar decisiones tecnicas sobre cambios, rotaciones y seguimiento historico.

### Dataset
- **Archivo:** `football_fatigue_dsl.csv`
- **Registros:** 174
- **Features:** 33 columnas numericas (metricas fisicas por segmento de sesion)
- **Target:** `DSL` (entero, rango 70–575)

### Algoritmo
`RandomForestRegressor` (`sklearn.ensemble.RandomForestRegressor`)

### Hiperparametros
| Parametro | Valor |
|---|---|
| n_estimators | 100 |
| max_depth | 12 |
| random_state | 42 |
| n_jobs | -1 |

### Preprocesamiento
- Normalizacion de nombres de columna (acentos, espacios, parentesis)
- Eliminacion de columna `ID` (no predictora)
- `StandardScaler` via Pipeline

### Metricas obtenidas
| Metrica | Valor |
|---|---|
| MAE (test) | 25.13 |
| RMSE (test) | 40.30 |
| R² (test) | 0.9204 |
| R² (train) | 0.9923 |

### Umbrales de fatiga (percentiles del dataset)
| Nivel | Rango DSL |
|---|---|
| Bajo | < 184.0 |
| Moderado | 184.0 – 258.0 |
| Alto | >= 258.0 |

### Salida del endpoint
```json
{
    "dsl_estimado": 377.8,
    "nivel_fatiga": "alto",
    "recomendacion": "Monitorear al jugador y considerar sustitucion...",
    "modelo_version": "fatigue_rf_v1"
}
```

### Uso previsto
- Apoyo al cuerpo tecnico para decisiones de sustitucion y rotacion
- Seguimiento historico de carga por jugador
- Validacion inicial del MVP de tesis

### Limitaciones
- Dataset pequeno (174 registros); se beneficiaria de mas datos
- La columna `tipo_f11` domina la importancia de features (~69%)
- Datos de una fuente unica; requiere validacion externa para otros contextos
- Sistema de apoyo, no reemplaza criterio medico ni del preparador fisico

---

## Modelo legacy — Lesion (Fase 3)

### Descripcion
Clasificacion binaria para predecir riesgo de lesion en la siguiente temporada. **Mantenido por compatibilidad; no usar para nuevos desarrollos.**

### Dataset
- **Archivo:** `university_football_injury_prediction_data.csv`
- **Registros:** 800
- **Features:** 18 (mixtas numericas + categoricas)
- **Target:** `Injury_Next_Season` (0/1)

### Algoritmo
`RandomForestClassifier` con `StandardScaler` + `OneHotEncoder` via `ColumnTransformer`

### Hiperparametros
| Parametro | Valor |
|---|---|
| n_estimators | 100 |
| max_depth | 10 |
| random_state | 42 |
| class_weight | balanced |

### Metricas obtenidas
| Metrica | Valor |
|---|---|
| Accuracy | 0.9625 |
| Precision | 1.0000 |
| Recall | 0.9250 |
| F1-score | 0.9610 |
| AUC-ROC | 0.9930 |

### Endpoints legacy
- `POST /entrenar-modelo-legacy`
- `POST /prediccion-legacy`
- `GET /modelo-legacy-info`

---

## Fuera de alcance (ambos modelos)
- Diagnostico medico
- Decisiones automaticas sin revision humana
- Prediccion directa del rendimiento tecnico exacto
