import os
import sqlite3

# Obtiene la ruta absoluta al directorio raiz del backend
# __file__ es la ruta de ESTE archivo (connection.py)
# subimos un nivel para llegar a backend/
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Ruta completa a la base de datos
DB_PATH = os.getenv("FMS_DB_PATH", os.path.join(BASE_DIR, "database", "database.db"))

def get_connection():
    """Retorna una conexion a SQLite con row_factory activado."""
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row  # Permite acceder por nombre de columna
    return conn
