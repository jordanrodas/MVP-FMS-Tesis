# Helper interno para tests. Lanzado como subprocess desde
# _test_correcciones.py y _test_supervivencia.py.
from app import app

if __name__ == "__main__":
    app.run(port=5000, debug=False)
