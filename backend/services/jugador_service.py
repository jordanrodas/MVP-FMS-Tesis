from database.connection import get_connection


def obtener_jugadores(activo=None):
    conn = get_connection()
    if activo is not None:
        rows = conn.execute(
            "SELECT * FROM jugadores WHERE activo = ?", (1 if activo else 0,)
        ).fetchall()
    else:
        rows = conn.execute("SELECT * FROM jugadores").fetchall()
    conn.close()
    return [dict(r) for r in rows]


def obtener_jugador_por_id(jugador_id):
    conn = get_connection()
    row = conn.execute(
        "SELECT * FROM jugadores WHERE id = ?", (jugador_id,)
    ).fetchone()
    conn.close()
    return dict(row) if row else None


def crear_jugador(data):
    nombre = data.get("nombre")
    if not nombre:
        raise ValueError("nombre es requerido")
    edad = data.get("edad")
    if edad is not None and (not isinstance(edad, (int, float)) or edad <= 0):
        raise ValueError("edad debe ser un numero positivo")
    peso = data.get("peso")
    if peso is not None and (not isinstance(peso, (int, float)) or peso <= 0):
        raise ValueError("peso debe ser un numero positivo")
    talla = data.get("talla")
    if talla is not None and (not isinstance(talla, (int, float)) or talla <= 0):
        raise ValueError("talla debe ser un numero positivo")
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO jugadores (nombre, edad, posicion, peso, talla, activo)
        VALUES (?, ?, ?, ?, ?, 1)
    """, (
        nombre,
        edad,
        data.get("posicion"),
        peso,
        talla,
    ))
    conn.commit()
    user_id = cursor.lastrowid
    conn.close()
    return obtener_jugador_por_id(user_id)


def actualizar_jugador(jugador_id, data):
    conn = get_connection()
    cursor = conn.cursor()
    campos = []
    valores = []
    for campo in ("nombre", "edad", "posicion", "peso", "talla"):
        if campo in data:
            valor = data[campo]
            if campo == "edad" and valor is not None and (not isinstance(valor, (int, float)) or valor <= 0):
                conn.close()
                raise ValueError("edad debe ser un numero positivo")
            if campo == "peso" and valor is not None and (not isinstance(valor, (int, float)) or valor <= 0):
                conn.close()
                raise ValueError("peso debe ser un numero positivo")
            if campo == "talla" and valor is not None and (not isinstance(valor, (int, float)) or valor <= 0):
                conn.close()
                raise ValueError("talla debe ser un numero positivo")
            campos.append(f"{campo} = ?")
            valores.append(valor)
    if not campos:
        conn.close()
        return obtener_jugador_por_id(jugador_id)
    valores.append(jugador_id)
    cursor.execute(f"UPDATE jugadores SET {', '.join(campos)} WHERE id = ?", valores)
    conn.commit()
    conn.close()
    return obtener_jugador_por_id(jugador_id)


def activar_jugador(jugador_id):
    conn = get_connection()
    conn.execute("UPDATE jugadores SET activo = 1 WHERE id = ?", (jugador_id,))
    conn.commit()
    conn.close()
    return {"mensaje": "Jugador activado correctamente"}


def desactivar_jugador(jugador_id):
    conn = get_connection()
    conn.execute("UPDATE jugadores SET activo = 0 WHERE id = ?", (jugador_id,))
    conn.commit()
    conn.close()
    return {"mensaje": "Jugador desactivado correctamente"}


def eliminar_jugador(jugador_id):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("DELETE FROM sesiones WHERE jugador_id = ?", (jugador_id,))
    cursor.execute("DELETE FROM predicciones WHERE jugador_id = ?", (jugador_id,))
    cursor.execute("DELETE FROM fatiga_predicciones WHERE jugador_id = ?", (jugador_id,))
    cursor.execute("DELETE FROM supervivencia WHERE jugador_id = ?", (jugador_id,))
    cursor.execute("DELETE FROM jugadores WHERE id = ?", (jugador_id,))
    conn.commit()
    conn.close()
