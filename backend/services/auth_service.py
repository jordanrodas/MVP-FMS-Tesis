import os
from datetime import datetime, timedelta, timezone

from itsdangerous import URLSafeTimedSerializer, SignatureExpired, BadSignature
from werkzeug.security import generate_password_hash, check_password_hash

from database.connection import get_connection

ROLES_PERMITIDOS = {"admin", "profesor", "jugador"}


def _obtener_secret() -> str:
    clave = os.environ.get("AUTH_SECRET_KEY")
    if not clave:
        raise ValueError(
            "Variable AUTH_SECRET_KEY no encontrada.\n"
            "Asignala como variable de entorno:\n"
            "  $env:AUTH_SECRET_KEY=\"<clave>\"  (PowerShell)\n"
            "  export AUTH_SECRET_KEY=\"<clave>\" (Linux/Mac)\n\n"
            "  O crea un archivo .env en backend/ con:\n"
            "  AUTH_SECRET_KEY=tu-clave-segura-aqui"
        )
    return clave


def _serializer():
    return URLSafeTimedSerializer(_obtener_secret(), salt="auth-mvp-fatiga")


def crear_usuario(username: str, password: str, rol: str, jugador_id=None):
    if rol not in ROLES_PERMITIDOS:
        raise ValueError(f"Rol no permitido: {rol}. Usar: {', '.join(sorted(ROLES_PERMITIDOS))}")
    password_hash = generate_password_hash(password)
    conn = get_connection()
    cursor = conn.cursor()
    try:
        cursor.execute("""
            INSERT INTO usuarios (username, password_hash, rol, jugador_id)
            VALUES (?, ?, ?, ?)
        """, (username, password_hash, rol, jugador_id))
        conn.commit()
        user_id = cursor.lastrowid
    except Exception as e:
        conn.close()
        if "UNIQUE" in str(e):
            raise ValueError(f"El username '{username}' ya existe.")
        raise
    conn.close()
    return {"id": user_id, "username": username, "rol": rol, "jugador_id": jugador_id}


def autenticar_usuario(username: str, password: str):
    conn = get_connection()
    row = conn.execute("""
        SELECT id, username, password_hash, rol, jugador_id, activo
        FROM usuarios WHERE username = ?
    """, (username,)).fetchone()
    conn.close()
    if not row:
        return None
    usuario = dict(row)
    if not usuario["activo"]:
        return None
    if not check_password_hash(usuario["password_hash"], password):
        return None
    return usuario


def generar_token(usuario: dict) -> str:
    payload = {
        "user_id": usuario["id"],
        "username": usuario["username"],
        "rol": usuario["rol"],
    }
    s = _serializer()
    return s.dumps(payload)


def verificar_token(token: str):
    s = _serializer()
    try:
        payload = s.loads(token, max_age=86400)
        return payload
    except SignatureExpired:
        raise ValueError("Token expirado.")
    except BadSignature:
        raise ValueError("Token invalido.")


def obtener_usuario_por_id(user_id: int):
    conn = get_connection()
    row = conn.execute(
        "SELECT id, username, rol, jugador_id, activo, created_at FROM usuarios WHERE id = ?",
        (user_id,),
    ).fetchone()
    conn.close()
    return dict(row) if row else None


def contar_usuarios() -> int:
    conn = get_connection()
    row = conn.execute("SELECT COUNT(*) AS total FROM usuarios").fetchone()
    conn.close()
    return row["total"] if row else 0


def contar_admins_activos() -> int:
    conn = get_connection()
    row = conn.execute(
        "SELECT COUNT(*) AS total FROM usuarios WHERE rol = 'admin' AND activo = 1"
    ).fetchone()
    conn.close()
    return row["total"] if row else 0


def validar_no_dejar_sin_admin(user_id, nuevo_rol=None, nuevo_activo=None):
    usuario = obtener_usuario_por_id(user_id)
    if not usuario:
        return
    if usuario["rol"] != "admin" or not usuario["activo"]:
        return
    if nuevo_rol is not None and nuevo_rol != "admin":
        pass
    elif nuevo_activo is not None and not nuevo_activo:
        pass
    else:
        return
    if contar_admins_activos() <= 1:
        raise ValueError("No se puede dejar el sistema sin un administrador activo.")


def listar_usuarios(rol=None):
    conn = get_connection()
    if rol:
        if rol not in ROLES_PERMITIDOS:
            conn.close()
            raise ValueError(f"Rol no permitido: {rol}")
        rows = conn.execute(
            "SELECT id, username, rol, jugador_id, activo, created_at FROM usuarios WHERE rol = ?",
            (rol,),
        ).fetchall()
    else:
        rows = conn.execute(
            "SELECT id, username, rol, jugador_id, activo, created_at FROM usuarios"
        ).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def listar_usuarios_por_rol(rol):
    return listar_usuarios(rol=rol)


def actualizar_usuario(user_id, username=None, rol=None, activo=None, jugador_id=None):
    validar_no_dejar_sin_admin(user_id, nuevo_rol=rol, nuevo_activo=activo)
    conn = get_connection()
    cursor = conn.cursor()
    campos = []
    valores = []
    if username is not None:
        campos.append("username = ?")
        valores.append(username)
    if rol is not None:
        if rol not in ROLES_PERMITIDOS:
            conn.close()
            raise ValueError(f"Rol no permitido: {rol}")
        campos.append("rol = ?")
        valores.append(rol)
    if activo is not None:
        campos.append("activo = ?")
        valores.append(1 if activo else 0)
    if jugador_id is not None:
        campos.append("jugador_id = ?")
        valores.append(jugador_id)
    if not campos:
        conn.close()
        return obtener_usuario_por_id(user_id)
    valores.append(user_id)
    try:
        cursor.execute(
            f"UPDATE usuarios SET {', '.join(campos)} WHERE id = ?",
            valores,
        )
        conn.commit()
    except Exception as e:
        conn.close()
        if "UNIQUE" in str(e):
            raise ValueError(f"El username '{username}' ya existe.")
        raise
    conn.close()
    return obtener_usuario_por_id(user_id)


def cambiar_password_usuario(user_id, nueva_password):
    password_hash = generate_password_hash(nueva_password)
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute(
        "UPDATE usuarios SET password_hash = ? WHERE id = ?",
        (password_hash, user_id),
    )
    conn.commit()
    conn.close()
    return {"mensaje": "Contrasena actualizada correctamente"}


def desactivar_usuario(user_id):
    validar_no_dejar_sin_admin(user_id, nuevo_activo=False)
    conn = get_connection()
    conn.execute("UPDATE usuarios SET activo = 0 WHERE id = ?", (user_id,))
    conn.commit()
    conn.close()
    return {"mensaje": "Usuario desactivado correctamente"}


def activar_usuario(user_id):
    conn = get_connection()
    conn.execute("UPDATE usuarios SET activo = 1 WHERE id = ?", (user_id,))
    conn.commit()
    conn.close()
    return {"mensaje": "Usuario activado correctamente"}
