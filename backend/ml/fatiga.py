"""Paquete de modelos DSL: una sola version para predictores y metadatos."""
import os
from pathlib import Path
from tempfile import NamedTemporaryFile

import joblib

DIRECTORIO = Path(__file__).resolve().parent
PAQUETE = Path(os.getenv("FMS_MODEL_BUNDLE", DIRECTORIO / "models" / "fatiga.joblib"))
PREDETERMINADO = os.getenv("FMS_MODEL", "rf")


def guardar_paquete(paquete, destino):
    destino = Path(destino)
    destino.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=destino.parent, delete=False) as archivo:
        temporal = Path(archivo.name)
    try:
        joblib.dump(paquete, temporal, compress=3)
        temporal.replace(destino)
    finally:
        temporal.unlink(missing_ok=True)
