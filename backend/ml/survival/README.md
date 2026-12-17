# Survival — Modelos de Supervivencia (Fase 5)

## Estado actual

Experimental funcional. La logica operativa de Kaplan-Meier y Cox PH
vive en `services/supervivencia_service.py` y se expone via
`routes/supervivencia.py`. Usa la libreria `lifelines`.

## Limitacion

No esta validado con `football_fatigue_dsl.csv` porque ese dataset
carece de una variable temporal util (duracion, minuto, tiempo acumulado).
Requiere datos en la tabla `supervivencia` de SQLite con las columnas
`tiempo_hasta_disminucion` y `evento_ocurrido`.

## Contenido de esta carpeta

Actualmente vacia. Queda reservada para:

- Scripts de entrenamiento de modelos de supervivencia especificos
- Notebooks de analisis exploratorio de datos longitudinales
- Modelos serializados (`.pkl`) cuando se disponga de datos reales

## Probar con datos simulados

```bash
cd backend
venv\Scripts\python _seed_supervivencia.py
```
