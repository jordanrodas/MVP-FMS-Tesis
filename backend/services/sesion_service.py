"""
sesion_service.py
=================
Logica de negocio para sesiones de entrenamiento.
"""

from database.connection import get_connection


def obtener_sesiones():
    """Retorna todas las sesiones con nombre del jugador."""
    conn = get_connection()
    sesiones = conn.execute("""
        SELECT s.*, j.nombre AS jugador_nombre
        FROM sesiones s
        JOIN jugadores j ON s.jugador_id = j.id
        ORDER BY s.fecha DESC
    """).fetchall()
    conn.close()
    return [dict(s) for s in sesiones]


def obtener_sesiones_por_jugador(jugador_id):
    """Retorna las sesiones de un jugador especifico."""
    conn = get_connection()
    sesiones = conn.execute("""
        SELECT s.*, j.nombre AS jugador_nombre
        FROM sesiones s
        JOIN jugadores j ON s.jugador_id = j.id
        WHERE s.jugador_id = ?
        ORDER BY s.fecha DESC
    """, (jugador_id,)).fetchall()
    conn.close()
    return [dict(s) for s in sesiones]


def crear_sesion(data):
    """
    Inserta una nueva sesion de entrenamiento.

    Campos esperados en data:
        jugador_id, distancia, velocidad_max, aceleraciones,
        desaceleraciones, frecuencia_cardiaca, rpe
    """
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO sesiones
            (jugador_id, distancia, velocidad_max, aceleraciones,
             desaceleraciones, frecuencia_cardiaca, rpe)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    """, (
        data["jugador_id"],
        data.get("distancia"),
        data.get("velocidad_max"),
        data.get("aceleraciones"),
        data.get("desaceleraciones"),
        data.get("frecuencia_cardiaca"),
        data.get("rpe")
    ))
    conn.commit()
    conn.close()
