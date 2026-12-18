import os
from pathlib import Path

from flask import Flask, jsonify, request
from flask_cors import CORS


def _cargar_env():
    ruta = Path(os.getenv("FMS_ENV_FILE", Path(__file__).parent / ".env"))
    if not ruta.exists():
        return
    with open(ruta, encoding="utf-8") as f:
        for linea in f:
            linea = linea.strip()
            if not linea or linea.startswith("#") or "=" not in linea:
                continue
            clave, _, valor = linea.partition("=")
            clave = clave.strip()
            valor = valor.strip().strip("'\"")
            if clave not in os.environ:
                os.environ[clave] = valor


_cargar_env()

from routes.jugadores import jugadores_bp
from routes.sesiones import sesiones_bp
from routes.predicciones import predicciones_bp
from routes.modelos import modelos_bp
# Fase 5 — preparado para datos longitudinales futuros
from routes.supervivencia import supervivencia_bp
from routes.auth import auth_bp
from security.auth_guard import obtener_usuario_actual
from services.modelo_service import obtener_info_modelo_fatiga
from database.connection import get_connection

app = Flask(__name__)

origenes = os.getenv("FMS_CORS_ORIGINS", "http://127.0.0.1:8080,http://localhost:8080")
CORS(app, origins=[url.strip() for url in origenes.split(",") if url.strip()])
app.config["MAX_CONTENT_LENGTH"] = 1024 * 1024

app.register_blueprint(jugadores_bp)
app.register_blueprint(sesiones_bp)
app.register_blueprint(predicciones_bp)
app.register_blueprint(modelos_bp)
app.register_blueprint(supervivencia_bp)
app.register_blueprint(auth_bp)


@app.before_request
def proteger_datos():
    if request.method == "OPTIONS" or request.blueprint not in {"sesiones", "supervivencia", "predicciones"}:
        return None
    usuario, error = obtener_usuario_actual()
    if error:
        return jsonify(error=error), 401
    if usuario["rol"] in ("admin", "profesor"):
        return None
    if (request.endpoint in {"predicciones.listar_predicciones_fatiga_por_jugador",
                             "sesiones.listar_sesiones_jugador", "supervivencia.predecir_jugador"}
            and usuario["jugador_id"] == request.view_args["jugador_id"]):
        return None
    return jsonify(error="No tienes permiso para acceder a estos datos."), 403


@app.get("/health")
def health():
    try:
        modelo = obtener_info_modelo_fatiga()
        db = get_connection()
        try:
            db.execute("SELECT 1 FROM usuarios LIMIT 1")
        finally:
            db.close()
        return jsonify(estado="ok", modelo=modelo["id_modelo"])
    except Exception:
        app.logger.exception("Servicio no disponible")
        return jsonify(estado="no_disponible"), 503

@app.route("/")
def home():

    return {
        "mensaje": "Backend funcionando"
    }

if __name__ == "__main__":
    app.run(host="127.0.0.1", port=int(os.getenv("PORT", "5000")), debug=False)
