# Datasheet: MVP Tesis

## Dataset principal — Fatiga (Fase 4)

### Motivacion
Este dataset contiene metricas fisicas por segmento de sesion de entrenamiento de futbolistas. Se utiliza para estimar el DSL (Dynamic Stress Load) como score de fatiga mediante regresion supervisada.

### Composicion
- **Total de instancias:** 174
- **Variables predictoras:** 33 (numericas)
- **Variable objetivo:** `DSL` (entero, 70–575)
- **Sin valores nulos**

### Columnas (normalizadas)
| Columna | Descripcion |
|---|---|
| `parte` | Parte de la sesion |
| `tipo_f11` | Tipo de sesion F11 |
| `tipo_fsala` | Tipo de sesion sala |
| `tipo_entreno` | Tipo de entrenamiento |
| `dist_total_1/2/3` | Distancia total por segmento (m) |
| `correr_alta_vel_1/2/3` | Distancia corriendo a alta velocidad (m) |
| `dist_alta_int_1/2/3` | Distancia a alta intensidad (m) |
| `dist_por_min_1/2/3` | Distancia por minuto (m/min) |
| `segmento_1/2/3` | Tiempo del segmento (min) |
| `subsegmento` | Subsegmento de la sesion |
| `tiempo_restante` | Tiempo restante de la sesion (min) |
| `impactos` | Numero de impactos |
| `velocidad_max` | Velocidad maxima (km/h) |
| `num_sprints` | Numero de sprints |
| `dist_sprint` | Distancia de sprint (m) |
| `aceleraciones` | Numero de aceleraciones |
| `desaceleraciones` | Numero de desaceleraciones |
| `calorias` | Calorias quemadas |
| `hsr_por_min` | High Speed Running por minuto |
| `hid_por_min` | High Intensity Distance por minuto |
| `dist_sprint_por_min` | Distancia de sprint por minuto |
| `step_balance_l/r` | Balance de paso izquierdo/derecho |

### Preprocesamiento
- Carga con encoding UTF-8 (fallback a latin-1)
- Normalizacion de nombres: acentos -> letras simples, espacios -> guion bajo, parentesis eliminados
- Columna `ID` eliminada (no predictora)
- `StandardScaler` via Pipeline

### Consideraciones
- `tipo_f11` domina la importancia de features (~69%)
- No contiene columna temporal para analisis de supervivencia
- Dataset por sesion/segmento, no minuto a minuto

---

## Dataset legacy — Lesion (Fase 3)

**Mantenido por compatibilidad; no usar para nuevos desarrollos.**

### Motivacion
Dataset creado para predecir lesiones en futbolistas universitarios mediante clasificacion binaria. Proviene de Kaggle (University Football Injury Prediction Dataset).

### Composicion
- **Total de instancias:** 800
- **Variables predictoras:** 18 (17 numericas + 1 categorica)
- **Variable objetivo:** `Injury_Next_Season` (0/1)
- **Balance:** ~50/50

### Columnas principales
- Caracteristicas fisicas: `Age`, `Height_cm`, `Weight_kg`, `BMI`
- Metricas de futbol: `Position`, `Training_Hours_Per_Week`, `Matches_Played_Past_Season`, `Previous_Injury_Count`
- Evaluacion fisica: `Knee_Strength_Score`, `Hamstring_Flexibility`, `Reaction_Time_ms`, `Balance_Test_Score`, `Sprint_Speed_10m_s`, `Agility_Score`
- Estilo de vida: `Sleep_Hours_Per_Night`, `Stress_Level_Score`, `Nutrition_Quality_Score`
- Adherencia: `Warmup_Routine_Adherence`

### Limitaciones
- No contiene columna de tiempo hasta evento (no apto para supervivencia)
- Dataset de futbolistas universitarios chinos; no representa directamente poblacion peruana
- Validacion inicial del MVP solamente
