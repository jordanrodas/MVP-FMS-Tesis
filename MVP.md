# FatigueMetricSoccer (FMS)

Proyecto de tesis de Ingeniería de Software para el seguimiento de futbolistas. La aplicación incluye acceso por roles, registro de jugadores y sesiones, consulta de carga física e historial de predicciones.

## Componentes

- [Frontend en Flutter y Dart](frontend/lib/main.dart). Vistas de administrador, profesor y jugador.
- [API en Flask](backend/README.md). Persistencia en SQLite y [gestión de usuarios](backend/docs/auth_roles.md).
- [Modelos y métricas](backend/ml/docs/MODEL_CARD.md). El módulo principal estima la carga dinámica de la sesión (DSL) con un bosque aleatorio. El módulo de supervivencia es experimental.
- [Descripción de los datos](backend/ml/docs/DATASHEET.md). Los registros para estimar DSL no tienen la información temporal necesaria para validar la predicción de tiempo hasta el evento.

## Preparación local

1. Desde `backend`, crea un entorno virtual de Python e instala `requirements.txt`. Consulta la [guía del servidor](backend/README.md).
2. En una instalación nueva, crea `backend/.env` a partir de [la plantilla](backend/.env.example) con claves propias. Mantén fuera del repositorio tanto las claves como los datos de los jugadores.
3. Inicializa las tablas de SQLite según la guía del servidor. Crea el primer administrador siguiendo la [guía de acceso](backend/docs/auth_roles.md). La base de datos de desarrollo se conserva fuera del repositorio.
4. Para las predicciones de carga se necesitan `modelo_fatiga_rf.pkl` y `metricas_fatiga.json` de la misma ejecución en `backend/ml/models/`. Si faltan los modelos, coloca los CSV autorizados en `backend/ml/datasets/` y usa los [scripts de entrenamiento](backend/ml/training/). Los CSV y las ejecuciones de MLflow se mantienen en local.
5. Inicia el servidor local con `python app.py` desde `backend`. En otra terminal, entra en `frontend` y ejecuta `flutter pub get` y `flutter run`. Revisa [la dirección de la API](frontend/lib/services/api_config.dart) si usas un dispositivo distinto del equipo que ejecuta Flask.
