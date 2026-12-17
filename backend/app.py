import os
from pathlib import Path

from flask import Flask
from flask_cors import CORS


def _cargar_env():
    ruta = Path(__file__).parent / ".env"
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

app = Flask(__name__)

CORS(app, supports_credentials=True)

app.register_blueprint(jugadores_bp)
app.register_blueprint(sesiones_bp)
app.register_blueprint(predicciones_bp)
app.register_blueprint(modelos_bp)
app.register_blueprint(supervivencia_bp)
app.register_blueprint(auth_bp)

@app.route("/")
def home():

    return {
        "mensaje": "Backend funcionando"
    }

if __name__ == "__main__":
    app.run(debug=True, use_reloader=False)