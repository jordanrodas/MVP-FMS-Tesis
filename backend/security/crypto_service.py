import json
import os

from cryptography.fernet import Fernet, InvalidToken


def obtener_clave() -> bytes:
    clave = os.environ.get("APP_ENCRYPTION_KEY")
    if not clave:
        raise ValueError(
            "Variable APP_ENCRYPTION_KEY no encontrada.\n"
            "Genera una clave con:\n"
            "  python -c \"from cryptography.fernet import Fernet; "
            "print(Fernet.generate_key().decode())\"\n"
            "Luego asignala como variable de entorno:\n"
            "  $env:APP_ENCRYPTION_KEY=\"<clave>\"  (PowerShell)\n"
            "  export APP_ENCRYPTION_KEY=\"<clave>\" (Linux/Mac)\n\n"
            "  O crea un archivo .env en backend/ con:\n"
            "  APP_ENCRYPTION_KEY=tu-clave-base64-de-44-bytes-aqui"
        )
    return clave.encode() if isinstance(clave, str) else clave


def encrypt_value(valor) -> str:
    clave = obtener_clave()
    fernet = Fernet(clave)
    texto = str(valor)
    token = fernet.encrypt(texto.encode("utf-8"))
    return token.decode("utf-8")


def decrypt_value(token: str) -> str:
    clave = obtener_clave()
    fernet = Fernet(clave)
    try:
        texto = fernet.decrypt(token.encode("utf-8"))
        return texto.decode("utf-8")
    except InvalidToken:
        raise ValueError("El token no es valido o la clave es incorrecta.")
    except Exception as e:
        raise ValueError(f"Error al descifrar: {e}")


def encrypt_json(data: dict) -> str:
    clave = obtener_clave()
    fernet = Fernet(clave)
    texto = json.dumps(data, ensure_ascii=False)
    token = fernet.encrypt(texto.encode("utf-8"))
    return token.decode("utf-8")


def decrypt_json(token: str) -> dict:
    clave = obtener_clave()
    fernet = Fernet(clave)
    try:
        texto = fernet.decrypt(token.encode("utf-8"))
        return json.loads(texto.decode("utf-8"))
    except InvalidToken:
        raise ValueError("El token no es valido o la clave es incorrecta.")
    except json.JSONDecodeError:
        raise ValueError("El contenido descifrado no es un JSON valido.")
    except Exception as e:
        raise ValueError(f"Error al descifrar JSON: {e}")
