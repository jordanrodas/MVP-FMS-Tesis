"""Pruebas locales aisladas. No requieren el CSV privado ni credenciales reales."""
import os
import secrets
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import numpy as np
import pandas as pd

from app import app
from database import connection, init_db
from ml.training.entrenar_modelo_fatiga import COLUMNAS, entrenar_fatiga, particiones, preparar_datos
from services import modelo_service
from services.auth_service import crear_usuario, generar_token


class ModelosTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        temp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(temp.cleanup)
        carpeta = Path(temp.name)
        for cambio in (
            patch.object(connection, "DB_PATH", str(carpeta / "test.db")),
            patch.object(modelo_service, "PAQUETE", carpeta / "prueba.joblib"),
            patch.dict(os.environ, AUTH_SECRET_KEY=secrets.token_hex(32), FMS_ALLOW_TRAINING="0",
                       FMS_DISABLE_BOOTSTRAP="1", FMS_DATASET_PATH=str(carpeta / "prueba.csv")),
        ):
            cambio.start()
            cls.addClassCleanup(cambio.stop)
        cls.addClassCleanup(modelo_service.recargar_modelo_fatiga)
        init_db.crear_tablas()
        cls.client = app.test_client()
        cls.headers = {}
        for rol in ("admin", "profesor", "jugador"):
            usuario = crear_usuario(rol, secrets.token_urlsafe(18), rol, 1 if rol == "jugador" else None)
            cls.headers[rol] = {"Authorization": "Bearer " + generar_token(usuario)}
        conn = connection.get_connection()
        conn.execute("INSERT INTO jugadores(id, nombre) VALUES(1, 'Prueba')")
        conn.commit()
        conn.close()
        cls.datos = pd.DataFrame(np.random.default_rng(42).uniform(1, 50, (30, 33)), columns=COLUMNAS)
        cls.datos["dsl"] = np.linspace(90, 310, 30)
        cls.datos["id"] = np.repeat(np.arange(10), 3)
        cls.datos.to_csv(carpeta / "prueba.csv", index=False)
        cls.entrada = cls.datos[COLUMNAS].iloc[0].to_dict()
        entrenar_fatiga(destino=modelo_service.PAQUETE)
        modelo_service.recargar_modelo_fatiga()

    def test_grupos(self):
        x, y, grupos = preparar_datos(self.datos)
        self.assertEqual(x.shape[1], 33)
        prueba = []
        for train, test in particiones(x, y, grupos):
            self.assertFalse(set(grupos[train]) & set(grupos[test]))
            prueba.extend(test)
        self.assertEqual(sorted(prueba), list(range(30)))
        with self.assertRaises(ValueError):
            preparar_datos(self.datos.drop(columns="id"))
        with self.assertRaises(ValueError):
            preparar_datos(self.datos.assign(parte=np.nan))

    def test_predictors(self):
        staff = self.headers["profesor"]
        self.assertEqual(self.client.get("/health").status_code, 200)
        catalogo = self.client.get("/modelos", headers=staff).get_json()
        self.assertEqual({m["id"] for m in catalogo["modelos"]},
                         {"rf", "ridge", "extra_trees", "gradient_boosting"})
        for item in catalogo["modelos"]:
            nombre = item["id"]
            info = self.client.get("/modelo-info?modelo=" + nombre, headers=staff).get_json()
            self.assertEqual(info["columnas_features"], COLUMNAS)
            respuesta = self.client.post("/prediccion", headers=staff,
                                         json={**self.entrada, "modelo": nombre})
            self.assertEqual(respuesta.status_code, 200)
            self.assertEqual(respuesta.json["modelo_version"], item["version"])
            self.assertTrue(np.isfinite(respuesta.json["dsl_estimado"]))
        normal = self.client.post("/prediccion", headers=staff,
                                  json={**self.entrada, "jugador_id": 1})
        self.assertEqual(normal.json["id_modelo"], catalogo["predeterminado"])
        historial = self.client.get("/fatiga-predicciones/1", headers=self.headers["jugador"])
        self.assertEqual(historial.json[0]["modelo_version"], normal.json["modelo_version"])

    def test_rechaza_entradas(self):
        for data in ({"parte": 1}, {**self.entrada, "modelo": "otro"},
                     {**self.entrada, "modelo": []}, {**self.entrada, "parte": "NaN"}):
            self.assertEqual(self.client.post("/prediccion", json=data,
                                             headers=self.headers["profesor"]).status_code, 400)

    def test_permisos(self):
        for ruta in ("/modelos", "/modelo-info", "/fatiga-predicciones", "/sesiones", "/supervivencia"):
            self.assertEqual(self.client.get(ruta).status_code, 401)
        for ruta in ("/fatiga-predicciones/2", "/fatiga-predicciones", "/modelos"):
            self.assertEqual(self.client.get(ruta, headers=self.headers["jugador"]).status_code, 403)
        for rol in self.headers:
            self.assertEqual(self.client.post("/entrenar-modelo", headers=self.headers[rol]).status_code, 403)
        self.assertEqual(self.client.post("/prediccion", headers=self.headers["jugador"]).status_code, 403)

    def test_compatibilidad_sin_paquete(self):
        with patch.object(modelo_service, "PAQUETE", modelo_service.PAQUETE.with_suffix(".ausente")):
            modelo_service.recargar_modelo_fatiga()
            self.addCleanup(modelo_service.recargar_modelo_fatiga)
            previo = modelo_service.predecir_fatiga(self.entrada, "rf")
            self.assertEqual(previo["modelo_version"], "fatigue_rf_v1")
            self.assertEqual(len(modelo_service.listar_modelos()["modelos"]), 1)
