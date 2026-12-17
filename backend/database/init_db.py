"""
init_db.py
===========
Crea/actualiza la estructura completa de la base de datos SQLite.

Relaciones entre tablas:
- jugadores (1) ─── (N) sesiones      Un jugador tiene muchas sesiones de entrenamiento
- jugadores (1) ─── (N) predicciones   Un jugador puede tener muchas predicciones
- jugadores (1) ─── (N) supervivencia  Un jugador tiene datos de supervivencia asociados
"""

from database.connection import get_connection


def crear_tablas():
    """Crea todas las tablas del sistema si no existen."""

    conn = get_connection()
    cursor = conn.cursor()

    # ──────────────────────────────────────────────
    # Tabla: jugadores
    # Almacena datos demograficos y fisicos base
    # ──────────────────────────────────────────────
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS jugadores (
            id          INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre      TEXT    NOT NULL,
            edad        INTEGER,
            posicion    TEXT,
            peso        REAL,
            talla       REAL,
            activo      INTEGER DEFAULT 1
        )
    """)
    try:
        cursor.execute("ALTER TABLE jugadores ADD COLUMN activo INTEGER DEFAULT 1")
    except Exception:
        pass

    # ──────────────────────────────────────────────
    # Tabla: sesiones
    # Registro de cada sesion de entrenamiento o partido
    # FK -> jugadores(id)
    # ──────────────────────────────────────────────
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS sesiones (
            id                  INTEGER PRIMARY KEY AUTOINCREMENT,
            jugador_id          INTEGER NOT NULL,
            distancia           REAL,
            velocidad_max       REAL,
            aceleraciones       INTEGER,
            desaceleraciones    INTEGER,
            frecuencia_cardiaca REAL,
            rpe                 INTEGER,
            fecha               DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (jugador_id) REFERENCES jugadores(id)
        )
    """)

    # ──────────────────────────────────────────────
    # Tabla: predicciones
    # Resultados de la prediccion de riesgo de cada jugador
    # FK -> jugadores(id)
    # ──────────────────────────────────────────────
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS predicciones (
            id              INTEGER PRIMARY KEY AUTOINCREMENT,
            jugador_id      INTEGER NOT NULL,
            riesgo          TEXT,       -- 'bajo', 'medio', 'alto'
            probabilidad    REAL,       -- 0.0 a 1.0
            tiempo_estimado REAL,       -- tiempo estimado hasta disminucion (dias)
            fecha           DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (jugador_id) REFERENCES jugadores(id)
        )
    """)

    # ──────────────────────────────────────────────
    # Tabla: supervivencia
    # Datos para analisis de supervivencia (Kaplan-Meier / Cox)
    # FK -> jugadores(id)
    # ──────────────────────────────────────────────
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS supervivencia (
            id                      INTEGER PRIMARY KEY AUTOINCREMENT,
            jugador_id              INTEGER NOT NULL,
            tiempo_hasta_disminucion REAL,   -- dias hasta el evento
            evento_ocurrido         INTEGER, -- 1 = disminucion ocurrio, 0 = censurado
            fecha                   DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (jugador_id) REFERENCES jugadores(id)
        )
    """)

    # ──────────────────────────────────────────────
    # Tabla: fatiga_predicciones
    # Predicciones del modelo de fatiga (DSL) — Fase 4
    # FK -> jugadores(id)
    # ──────────────────────────────────────────────
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS fatiga_predicciones (
            id              INTEGER PRIMARY KEY AUTOINCREMENT,
            jugador_id      INTEGER NOT NULL,
            dsl_estimado    REAL,
            nivel_fatiga    TEXT,
            recomendacion   TEXT,
            modelo_version  TEXT,
            fecha           DATETIME DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (jugador_id) REFERENCES jugadores(id)
        )
    """)

    # ──────────────────────────────────────────────
    # Tabla: usuarios
    # Autenticacion y control de acceso
    # ──────────────────────────────────────────────
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS usuarios (
            id           INTEGER PRIMARY KEY AUTOINCREMENT,
            username     TEXT    NOT NULL UNIQUE,
            password_hash TEXT   NOT NULL,
            rol          TEXT    NOT NULL,
            activo       INTEGER DEFAULT 1,
            jugador_id   INTEGER NULL,
            created_at   TEXT    DEFAULT CURRENT_TIMESTAMP
        )
    """)

    conn.commit()
    conn.close()

    print(" Base de datos creada / verificada correctamente")
    print(" Tablas: jugadores, sesiones, predicciones, supervivencia, fatiga_predicciones, usuarios")


if __name__ == "__main__":
    crear_tablas()
