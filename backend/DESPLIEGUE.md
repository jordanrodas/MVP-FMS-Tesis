# FatigueMetricSoccer | Backend multimodelo

La API estima DSL (carga dinámica) con 33 variables. Flutter puede seguir enviando
el mismo formulario. Este paquete es solo el servidor. Trabaja desde la carpeta
que contiene `server.py`. No se necesitan Flutter, el CSV ni MLflow para servir DSL.

## Arranque en otra PC

Windows PowerShell, con Python 3.13 de 64 bits instalado:

```powershell
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements-runtime.txt
.\.venv\Scripts\python.exe server.py configurar
.\.venv\Scripts\python.exe server.py verificar
.\.venv\Scripts\python.exe server.py admin
.\.venv\Scripts\python.exe server.py servir
```

En Linux usa `python3.13 -m venv .venv` y sustituye el ejecutable por
`.venv/bin/python`. Solo la instalación de dependencias necesita Internet.
`configurar` crea claves aleatorias en .env, sin sobrescribirlo. Conserva esas
claves al restaurar una base. `admin` es interactivo y solo para la primera cuenta.
Los siguientes arranques necesitan únicamente `servir`. La base local es
`database/database.db`. Comprueba http://127.0.0.1:5000/health y detén con Ctrl+C.

En la PC original abre el área de trabajo FMS en VS Code y ejecuta
**FMS completo**. Usa el entorno y la base que ya tenías, con el código de New.
No lances dos servidores en el mismo puerto.

## Probar la API

Desde otra terminal, con la API activa y una cuenta de profesor o administrador:

```powershell
$base = 'http://127.0.0.1:5000'
$cuenta = Get-Credential -Message 'Usuario y contraseña de FMS'
$body = @{username=$cuenta.UserName; password=$cuenta.GetNetworkCredential().Password} | ConvertTo-Json
$login = Invoke-RestMethod "$base/auth/login" -Method Post -ContentType 'application/json' -Body $body
$headers = @{Authorization="Bearer $($login.token)"}
(Invoke-RestMethod "$base/modelos" -Headers $headers).modelos | Select-Object id,nombre,metricas
Invoke-RestMethod "$base/modelo-info?modelo=ridge" -Headers $headers
$ejemplo = Get-Content -Raw 'ejemplo_dsl.json' | ConvertFrom-Json
foreach ($id in 'rf','ridge','extra_trees','gradient_boosting') {
    $ejemplo.modelo = $id
    Invoke-RestMethod "$base/prediccion" -Headers $headers -Method Post -ContentType 'application/json' -Body ($ejemplo | ConvertTo-Json)
}
```

El ejemplo es ficticio. No incluye `jugador_id`, por lo que no escribe en el
historial. Si se especifica, se guarda la versión del modelo utilizado. Omitir
`modelo` usa `FMS_MODEL`, por defecto `rf`. El selector es de la API, no un nuevo
control de Flutter. Un identificador desconocido devuelve 400.

## Comparación para la tesis

Resultados del CSV local de 174 registros con 56 ID distintos. Los ID se usan
solo para separar los grupos; su significado debe corroborarse en la fuente.
Cada regresor y la referencia usan los mismos cinco pliegues de GroupKFold
con mezcla y semilla 42. El escalado se ajusta dentro de cada pliegue. Las
métricas se calculan sobre las 174 predicciones fuera de muestra, no sobre
el ajuste final que se guarda para servir.

| Modelo | MAE (DSL) | RMSE (DSL) | R² |
|---|---:|---:|---:|
| Media de entrenamiento | 102,8172 | 127,9577 | -0,0692 |
| Random Forest | 36,9935 | 53,0441 | 0,8163 |
| Ridge | 34,0851 | 44,8402 | 0,8687 |
| Extra Trees | 40,3809 | 52,5009 | 0,8200 |
| Gradient Boosting | 38,3126 | 52,7571 | 0,8183 |

Ridge obtuvo el menor MAE en esta evaluación interna. No es una validación
externa. No compares estos resultados directamente con el R² de 0,9204
de la ficha anterior: aquel usaba una sola partición aleatoria por filas.
La clasificación posterior usa los percentiles 33 y 66 de los DSL históricos,
no umbrales clínicos. El estudio no prueba que DSL equivalga a fatiga fisiológica.

**Revisión necesaria antes de usar el cuestionario en campo.** En el CSV,
140 filas tienen Segmento2 positivo. En ninguna se reproduce DistanciaPorMinuto2
al dividir DistanciaTotal2 entre Segmento2 con tolerancia de 0,51 m/min.
Hay 34 ceros en Segmento2 y 71 en Segmento3. Verifica con el diccionario
original si son marcas de tiempo o duraciones y cómo se registran tramos
ausentes. El entrenamiento conserva las mediciones originales. La app asume
tres duraciones positivas sin solapamiento. Evalúa esta diferencia antes de
interpretar las predicciones con datos introducidos por entrenadores.

## Reentrenar y reproducir

Con el entorno activo, desde backend y con el CSV autorizado fuera de Git:

```text
python -m ml.training.entrenar_modelo_fatiga --csv "ruta/football_fatigue_dsl.csv" --informe ml/docs/comparacion_fatiga.json
python -m unittest -v test_modelos
```

El archivo de comparación registra la huella SHA-256 de los datos, columnas,
versión, método, hiperparámetros y métricas. El entrenamiento genera
`ml/models/fatiga.joblib`. Reinicia el servicio después de sustituirlo por
consola. Solo usa artefactos generados por ti o procedentes de una fuente de
confianza. Git ignora los joblib. En un clon sin ese archivo se ofrece
únicamente el bosque original si ambos archivos anteriores están presentes.
Copia el paquete de modelos por un canal privado o entrena antes de desplegar.
El entrenamiento por HTTP está desactivado por defecto. Solo para desarrollo:
`FMS_ALLOW_TRAINING=1` y `FMS_DATASET_PATH` con el CSV local, más cuenta admin.
Las pruebas unitarias entrenan con datos sintéticos temporales, no generan la tabla anterior.

## Docker Compose

Con Docker y Compose instalados y el paquete de modelos en `ml/models`,
crea primero el archivo .env **solo si falta**. En PowerShell, desde backend:

```powershell
docker build -t fms-local .
docker run --rm --mount "type=bind,source=$($PWD.Path),target=/config" -w /config fms-local python /app/server.py configurar
```

Si el host usa Linux, crea el archivo con `python server.py configurar`
en el entorno virtual del host. Luego, con .env ya presente, ejecuta:

```text
docker compose build
docker compose run --rm api python server.py admin
docker compose up -d
docker compose ps
docker compose logs api
```

Para detenerlo, usa `docker compose down`. El servicio expone el puerto 5000 solo en la máquina local y guarda SQLite
en el volumen `fms_data`. La base del contenedor es independiente de la de
VS Code. No borres el volumen ni las claves si necesitas conservar los datos.

## Nube: requisitos previos

- Despliega la imagen con una sola réplica y almacenamiento persistente en
  `/data`, escribible por UID 10001. El archivo de SQLite no debe estar en
  el sistema efímero. Para múltiples réplicas, migra la persistencia primero.
- Monta el paquete privado como `/artifacts/fatiga.joblib` en modo de solo
  lectura. La imagen no incluye el CSV, las claves, la base ni este paquete.
  Verifica con `python server.py verificar` que aparecen los cuatro modelos.
- Configura `AUTH_SECRET_KEY` y `APP_ENCRYPTION_KEY` desde el gestor de secretos.
  Usa `FMS_MODEL=rf` o `ridge`, `FMS_ALLOW_TRAINING=0` y `FMS_CORS_ORIGINS`
  con los orígenes web exactos separados por comas. El servidor admite `PORT`.
- Ejecuta `python server.py admin` una vez en una consola privada con el
  mismo volumen y secretos. Arranca con `python server.py servir`. No uses el
  servidor de desarrollo de Flask ni expongas el registro inicial en Internet.
- Antes de abrir acceso público configura HTTPS, limitación de solicitudes,
  copias de seguridad y revisión de permisos y tratamiento de datos personales.
  Usa `/health` para verificar disponibilidad y `/modelos` para confirmar el catálogo.
- Desde frontend: `flutter run -d chrome --dart-define=FMS_API_URL=https://api.ejemplo.com`.
  Sustituye el dominio por el real, sin barra final. En desarrollo web usa
  `--web-hostname=127.0.0.1 --web-port=8080` para coincidir con CORS.

Referencias técnicas: [GroupKFold](https://scikit-learn.org/stable/modules/generated/sklearn.model_selection.GroupKFold.html),
[Waitress con Flask](https://flask.palletsprojects.com/en/stable/deploying/waitress/),
[volúmenes Docker](https://docs.docker.com/engine/storage/volumes/).
