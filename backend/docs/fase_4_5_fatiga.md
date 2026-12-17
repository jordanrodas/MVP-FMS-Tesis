# Fase 4 y 5 — Estimacion de Fatiga Deportiva (MVP)

## Importante

**Este MVP NO predice lesiones.** El objetivo es estimar el nivel de fatiga
de un futbolista durante una sesion para apoyar decisiones tecnicas como
cambios, rotaciones y seguimiento historico.

El sistema **no reemplaza** el criterio del entrenador ni del cuerpo tecnico.

---

## Fase 4 — Estimacion del score DSL de fatiga

### Objetivo

Entrenar un modelo supervisado de **regresion** para estimar el valor
**DSL (Dynamic Stress Load)** de un jugador a partir de metricas fisicas
de la sesion (GPS/IMU).

### Dataset

- Archivo: `ml/datasets/football_fatigue_dsl.csv`
- 174 registros, 35 columnas
- Variable objetivo: `DSL` (entero, rango 70–575)
- Sin valores nulos
- Columnas en espanol con metricas fisicas por segmento de sesion

### Preprocesamiento

1. Carga con encoding UTF-8
2. Normalizacion de nombres de columna (acentos, espacios, parentesis)
3. Eliminacion de columna `ID` (no predictora)
4. EDA basico: histograma, boxplot, correlaciones, deteccion de outliers
5. Los resultados del EDA se guardan en `ml/datasets/reports/`

### Modelo

- Algoritmo: `RandomForestRegressor` (scikit-learn)
- Hyperparametros: n_estimators=100, max_depth=12, random_state=42
- Preprocesador: `StandardScaler` via Pipeline
- Train/test split: 80/20
- Guardado en: `ml/models/modelo_fatiga_rf.pkl`

### Metricas obtenidas

| Metrica | Valor |
|---------|-------|
| MAE (test) | ~25.1 |
| RMSE (test) | ~40.3 |
| R2 (test) | ~0.92 |
| R2 (train) | ~0.99 |

### Umbrales de fatiga

Calculados como percentiles del DSL del dataset:

| Nivel | Rango DSL |
|-------|-----------|
| Bajo | < 184.0 |
| Moderado | 184.0 – 258.0 |
| Alto | >= 258.0 |

### Columnas usadas por el modelo

33 features numericas:

parte, tipo_f11, tipo_fsala, tipo_entreno,
dist_total_1, correr_alta_vel_1, dist_alta_int_1, dist_por_min_1, segmento_1,
dist_total_2, correr_alta_vel_2, dist_alta_int_2, dist_por_min_2, segmento_2,
dist_total_3, correr_alta_vel_3, dist_alta_int_3, dist_por_min_3, segmento_3,
subsegmento, tiempo_restante, impactos, velocidad_max,
num_sprints, dist_sprint, aceleraciones, desaceleraciones, calorias,
hsr_por_min, hid_por_min, dist_sprint_por_min,
step_balance_l, step_balance_r

### Salida del endpoint

```json
{
    "dsl_estimado": 72.5,
    "nivel_fatiga": "alto",
    "recomendacion": "Monitorear al jugador y considerar sustitucion...",
    "modelo_version": "fatigue_rf_v1"
}
```

---

## Fase 5 — Tiempo hasta fatiga significativa

### Estado: No implementada (datos insuficientes)

El dataset `football_fatigue_dsl.csv` **no contiene una columna temporal**
util como `duracion`, `minutos_jugados`, `tiempo_sesion` o similar.
La unica columna con posible significado temporal es `tiempo_restante`,
que indica el tiempo restante de la sesion, no la duracion total o parcial.

Para implementar analisis de supervivencia de fatiga se necesitaria:

- Una columna de duracion o tiempo acumulado por sesion
- Datos longitudinales (minuto a minuto o por intervalos regulares)
- Definir `evento_fatiga = 1` cuando DSL supera el umbral alto

Mientras tanto, el modulo de supervivencia existente en
`routes/supervivencia.py` y `services/supervivencia_service.py` permanece
como **Fase 5 preparada**, listo para cuando se disponga de datos con
columna temporal.

---

## Endpoints disponibles

### Fase 4 — Fatiga (principal)

| Metodo | Ruta | Descripcion |
|--------|------|-------------|
| POST | `/entrenar-modelo` | Entrena RandomForestRegressor con football_fatigue_dsl.csv |
| POST | `/prediccion` | Predice DSL de un jugador a partir de metricas fisicas |
| GET | `/modelo-info` | Metricas, umbrales y configuracion del modelo de fatiga |

### Fase 4 — Lesion (legacy, no usar para nuevos desarrollos)

| Metodo | Ruta | Descripcion |
|--------|------|-------------|
| POST | `/entrenar-modelo-legacy` | Entrenamiento legacy con Injury_Next_Season |
| POST | `/prediccion-legacy` | Prediccion legacy de riesgo de lesion |
| GET | `/modelo-legacy-info` | Metricas legacy del modelo de lesion |

### Fase 5 — Supervivencia (experimental, requiere datos longitudinales)

| Metodo | Ruta | Descripcion |
|--------|------|-------------|
| GET | `/supervivencia` | Lista registros de supervivencia |
| GET | `/supervivencia/kaplan-meier` | Curva Kaplan-Meier |
| GET | `/supervivencia/cox` | Resumen Cox PH |
| GET | `/supervivencia/jugador/<id>` | Prediccion de supervivencia |
| POST | `/supervivencia/registrar` | Crear registro de supervivencia |

---

## Pruebas en Postman

### 1. Entrenar modelo de fatiga

```
POST http://localhost:5000/entrenar-modelo
Sin body
```

Respuesta esperada:
```json
{
    "mensaje": "Modelo de fatiga entrenado correctamente",
    "modelo_version": "fatigue_rf_v1",
    "mae": 25.13,
    "rmse": 40.30,
    "r2": 0.92,
    "umbral_bajo": 184.0,
    "umbral_alto": 258.0,
    "total_registros": 174
}
```

### 2. Predecir fatiga

```
POST http://localhost:5000/prediccion
Content-Type: application/json
```

Body (ejemplo):
```json
{
    "parte": 1,
    "tipo_f11": 1,
    "tipo_fsala": 0,
    "tipo_entreno": 0,
    "dist_total_1": 1048,
    "correr_alta_vel_1": 0,
    "dist_alta_int_1": 112,
    "dist_por_min_1": 70,
    "segmento_1": 15,
    "dist_total_2": 1318,
    "correr_alta_vel_2": 43,
    "dist_alta_int_2": 208,
    "dist_por_min_2": 88,
    "segmento_2": 30,
    "dist_total_3": 1440,
    "correr_alta_vel_3": 119,
    "dist_alta_int_3": 295,
    "dist_por_min_3": 96,
    "segmento_3": 45,
    "subsegmento": 1,
    "tiempo_restante": 15,
    "impactos": 26,
    "velocidad_max": 27.56,
    "num_sprints": 8,
    "dist_sprint": 127,
    "aceleraciones": 39,
    "desaceleraciones": 29,
    "calorias": 684,
    "hsr_por_min": 3,
    "hid_por_min": 14,
    "dist_sprint_por_min": 2,
    "step_balance_l": 50,
    "step_balance_r": 50
}
```

Respuesta esperada:
```json
{
    "dsl_estimado": 377.8,
    "nivel_fatiga": "alto",
    "recomendacion": "Monitorear al jugador y considerar sustitucion si la carga continua aumentando.",
    "modelo_version": "fatigue_rf_v1"
}
```

### 3. Consultar informacion del modelo

```
GET http://localhost:5000/modelo-info
```

### 4. Prediccion con jugador_id (persiste en BD)

Incluir `jugador_id` en el body de `/prediccion` para que la
prediccion se guarde automaticamente en la tabla `fatiga_predicciones`.

---

## Limitaciones

- El dataset tiene solo 174 registros; el modelo podria beneficiarse de mas
  datos para mejorar la generalizacion.
- La columna `tipo_f11` domina la importancia de features (~69%),
  posiblemente porque ciertos tipos de sesion (F11) tienen inherentemente
  DSL mas alto. Esto debe validarse con datos adicionales.
- El dataset actual es por sesion/segmento, no minuto a minuto. No es posible
  estimar en que minuto exacto ocurre la fatiga.
- Los datos provienen de una fuente unica; la calibracion para otros equipos
  o contextos requiere validacion externa.
- El sistema es una herramienta de apoyo. No reemplaza la evaluacion del
  preparador fisico ni del cuerpo medico.
