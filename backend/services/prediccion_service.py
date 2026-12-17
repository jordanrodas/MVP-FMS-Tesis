"""
prediccion_service.py
=====================
Logica de negocio para predicciones de riesgo.
"""

from database.connection import get_connection


def obtener_predicciones():
    """Retorna todas las predicciones con nombre del jugador."""
    conn = get_connection()
    predicciones = conn.execute("""
        SELECT p.*, j.nombre AS jugador_nombre
        FROM predicciones p
        JOIN jugadores j ON p.jugador_id = j.id
        ORDER BY p.fecha DESC
    """).fetchall()
    conn.close()
    return [dict(p) for p in predicciones]


def crear_prediccion(data):
    """
    Inserta una prediccion en la base de datos.

    Campos esperados en data:
        jugador_id, riesgo, probabilidad, tiempo_estimado
    """
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO predicciones
            (jugador_id, riesgo, probabilidad, tiempo_estimado)
        VALUES (?, ?, ?, ?)
    """, (
        data["jugador_id"],
        data.get("riesgo"),
        data.get("probabilidad"),
        data.get("tiempo_estimado")
    ))
    conn.commit()
    conn.close()


def crear_prediccion_fatiga(data):
    """
    Inserta una prediccion de fatiga en la base de datos.

    Campos esperados en data:
        jugador_id, dsl_estimado, nivel_fatiga, recomendacion, modelo_version
    """
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO fatiga_predicciones
            (jugador_id, dsl_estimado, nivel_fatiga, recomendacion, modelo_version)
        VALUES (?, ?, ?, ?, ?)
    """, (
        data["jugador_id"],
        data.get("dsl_estimado"),
        data.get("nivel_fatiga"),
        data.get("recomendacion"),
        data.get("modelo_version")
    ))
    conn.commit()
    conn.close()


def obtener_predicciones_fatiga():
    """Retorna todas las predicciones de fatiga con nombre del jugador."""
    conn = get_connection()
    rows = conn.execute("""
        SELECT fp.*, j.nombre AS jugador_nombre
        FROM fatiga_predicciones fp
        JOIN jugadores j ON fp.jugador_id = j.id
        ORDER BY fp.fecha DESC
    """).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def obtener_predicciones_fatiga_por_jugador(jugador_id):
    """Retorna las predicciones de fatiga de un jugador especifico."""
    conn = get_connection()
    rows = conn.execute("""
        SELECT fp.*, j.nombre AS jugador_nombre
        FROM fatiga_predicciones fp
        JOIN jugadores j ON fp.jugador_id = j.id
        WHERE fp.jugador_id = ?
        ORDER BY fp.fecha DESC
    """, (jugador_id,)).fetchall()
    conn.close()
    return [dict(r) for r in rows]
