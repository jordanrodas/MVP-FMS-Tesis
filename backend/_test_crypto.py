"""Pruebas automatizadas del servicio de cifrado (Fase 5A-1)."""

import os
import sys

from cryptography.fernet import Fernet

from security.crypto_service import (
    obtener_clave,
    encrypt_value,
    decrypt_value,
    encrypt_json,
    decrypt_json,
)

KEY_A = Fernet.generate_key().decode()
KEY_B = Fernet.generate_key().decode()
CLAVE_ORIGINAL = os.environ.get("APP_ENCRYPTION_KEY")
pasaron = 0
total = 0


def test(nombre, condicion):
    global pasaron, total
    total += 1
    if condicion:
        pasaron += 1
        print(f"  OK  {nombre}")
    else:
        print(f"  FAIL {nombre}")


def limpiar():
    if CLAVE_ORIGINAL:
        os.environ["APP_ENCRYPTION_KEY"] = CLAVE_ORIGINAL
    elif "APP_ENCRYPTION_KEY" in os.environ:
        del os.environ["APP_ENCRYPTION_KEY"]


os.environ["APP_ENCRYPTION_KEY"] = KEY_A

try:
    # ── encrypt_value / decrypt_value ──────────────────
    print("\n[encrypt_value / decrypt_value]")

    t = encrypt_value("Jugador menor")
    d = decrypt_value(t)
    test("texto simple", d == "Jugador menor")

    t = encrypt_value("María José Álvarez Ñuñez  rápido")
    d = decrypt_value(t)
    test("tildes y caracteres especiales",
         d == "María José Álvarez Ñuñez  rápido")

    t = encrypt_value("")
    d = decrypt_value(t)
    test("string vacio", d == "")

    t = encrypt_value(42)
    d = decrypt_value(t)
    test("int 42", d == "42")

    t = encrypt_value(3.1416)
    d = decrypt_value(t)
    test("float 3.1416", d == "3.1416")

    t = encrypt_value(True)
    d = decrypt_value(t)
    test("bool True", d == "True")

    t = encrypt_value(None)
    d = decrypt_value(t)
    test("None", d == "None")

    # ── encrypt_json / decrypt_json ────────────────────
    print("\n[encrypt_json / decrypt_json]")

    orig = {"jugador": "demo", "dsl": 250.5}
    t = encrypt_json(orig)
    d = decrypt_json(t)
    test("dict simple", d == orig)

    orig_u = {"nombre": "José", "ciudad": "São Paulo"}
    t = encrypt_json(orig_u)
    d = decrypt_json(t)
    test("dict con Unicode", d == orig_u)

    orig_n = {"entero": 100, "flotante": 99.9, "nulo": None}
    t = encrypt_json(orig_n)
    d = decrypt_json(t)
    test("dict valores numericos y nulos", d == orig_n)

    # ── Token invalido ─────────────────────────────────
    print("\n[Errores controlados]")

    try:
        decrypt_value("token-invalido")
        test("token invalido lanza error", False)
    except ValueError:
        test("token invalido lanza ValueError", True)
    except Exception:
        test("token invalido lanza ValueError (otra excepcion)", False)

    try:
        decrypt_json("token-invalido")
        test("decrypt_json token invalido lanza error", False)
    except ValueError:
        test("decrypt_json token invalido lanza ValueError", True)
    except Exception:
        test("decrypt_json token invalido lanza ValueError (otra)",
             False)

    # ── Clave incorrecta ───────────────────────────────
    print("\n[Clave incorrecta]")

    t = encrypt_value("secreto")
    os.environ["APP_ENCRYPTION_KEY"] = KEY_B
    try:
        decrypt_value(t)
        test("descifrar con clave B no debe funcionar", False)
    except ValueError:
        test("descifrar con clave B lanza ValueError", True)
    except Exception:
        test("descifrar con clave B lanza ValueError (otra)", False)
    os.environ["APP_ENCRYPTION_KEY"] = KEY_A

    # ── obtener_clave sin variable ─────────────────────
    print("\n[obtener_clave sin variable]")

    del os.environ["APP_ENCRYPTION_KEY"]
    try:
        obtener_clave()
        test("obtener_clave sin variable lanza error", False)
    except ValueError:
        test("obtener_clave sin variable lanza ValueError", True)
    except Exception:
        test("obtener_clave sin variable lanza ValueError (otra)", False)

    print(f"\nRESULTADO: {pasaron}/{total} exitoso")

finally:
    limpiar()
    if pasaron != total:
        sys.exit(1)
