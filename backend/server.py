"""Entrada local y de contenedor para FMS. No inicia el depurador de Flask."""
import argparse
import os
import secrets
from getpass import getpass
from pathlib import Path

from cryptography.fernet import Fernet


def configurar():
    destino = Path(".env")
    with destino.open("x", encoding="utf-8") as archivo:
        archivo.write(f"AUTH_SECRET_KEY={secrets.token_hex(32)}\n")
        archivo.write(f"APP_ENCRYPTION_KEY={Fernet.generate_key().decode()}\n")
    print("Claves creadas en .env. Conservalas en privado.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("accion", choices=["configurar", "admin", "servir", "verificar"],
                        default="servir", nargs="?")
    args = parser.parse_args()
    if args.accion == "configurar":
        try:
            configurar()
        except FileExistsError:
            raise SystemExit("Ya existe .env. Se conservo sin cambios.")
        return

    os.environ["FMS_DISABLE_BOOTSTRAP"] = "1"
    from app import app
    from database.connection import DB_PATH
    from database.init_db import crear_tablas
    from services.auth_service import contar_usuarios, crear_usuario
    from services.modelo_service import obtener_info_modelo_fatiga, listar_modelos
    from waitress import serve

    if len(os.getenv("AUTH_SECRET_KEY", "")) < 32:
        raise SystemExit("Define AUTH_SECRET_KEY con al menos 32 caracteres.")
    try:
        Fernet(os.environ["APP_ENCRYPTION_KEY"].encode())
    except (KeyError, ValueError):
        raise SystemExit("Define una APP_ENCRYPTION_KEY Fernet valida.")
    Path(DB_PATH).parent.mkdir(parents=True, exist_ok=True)
    crear_tablas()
    if args.accion == "admin":
        if contar_usuarios():
            raise SystemExit("Ya existen usuarios. Usa la administracion de FMS.")
        usuario = input("Usuario administrador: ").strip()
        clave = getpass("Contrasena (minimo 12 caracteres): ")
        if not usuario or len(clave.strip()) < 12 or clave != getpass("Confirmar: "):
            raise SystemExit("Datos invalidos. No se creo la cuenta.")
        crear_usuario(usuario, clave, "admin")
        print("Administrador creado.")
        return

    info = obtener_info_modelo_fatiga()
    ids = [item["id"] for item in listar_modelos()["modelos"]]
    print(f"Modelos: {', '.join(ids)}. Activo: {info['id_modelo']}.", flush=True)
    if args.accion == "verificar":
        return
    if not contar_usuarios():
        raise SystemExit("Crea el primer administrador con python server.py admin.")
    serve(app, host=os.getenv("FMS_HOST", "127.0.0.1"), port=int(os.getenv("PORT", "5000")),
          threads=4, max_request_body_size=1024 * 1024)


if __name__ == "__main__":
    main()
