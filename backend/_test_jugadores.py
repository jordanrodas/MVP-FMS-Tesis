"""Pruebas de CRUD de jugadores deportivos (FASE B-13)."""
import json
import os
import sqlite3
import subprocess
import sys
import time
import urllib.request
import socket
from database.init_db import crear_tablas

BASE = os.path.dirname(os.path.abspath(__file__))
VENV_PY = os.path.join(BASE, "venv", "Scripts", "python.exe")
DB_PATH = os.path.join(BASE, "database", "database.db")


def wait_for_server(host, port, timeout=14):
    for _ in range(timeout):
        try:
            with socket.create_connection((host, port), timeout=1):
                return True
        except (ConnectionRefusedError, OSError):
            time.sleep(0.5)
    return False


def limpiar():
    con = sqlite3.connect(DB_PATH)
    con.execute("DELETE FROM fatiga_predicciones")
    con.execute("DELETE FROM sesiones")
    con.execute("DELETE FROM predicciones")
    con.execute("DELETE FROM supervivencia")
    con.execute("DELETE FROM jugadores")
    con.execute("DELETE FROM usuarios")
    con.commit()
    con.close()


def req(m, u, d=None):
    b = json.dumps(d).encode() if d else None
    return urllib.request.Request(
        u, data=b, method=m,
        headers={'Content-Type': 'application/json'}
    )


def auth_req(token, m, u, d=None):
    r = req(m, u, d)
    r.add_header("Authorization", f"Bearer {token}")
    return r


crear_tablas()
limpiar()

test_env = {**os.environ, "AUTH_SECRET_KEY": "test-secret-for-jugadores-test"}
proc = subprocess.Popen(
    [VENV_PY, '_run_server.py'],
    cwd=BASE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    env=test_env
)

if not wait_for_server("localhost", 5000, 14):
    proc.terminate()
    print("ERROR: Server did not start")
    sys.exit(1)

URL = 'http://localhost:5000'

ok = 0
try:
    # ── Setup users ────────────────────────────────
    r = urllib.request.urlopen(req('POST', URL + '/auth/register', {
        'username': 'admin1', 'password': 'pass123', 'rol': 'admin'
    }))
    assert r.status == 201
    print(f'1. Setup: admin creado -> {r.status} OK')
    ok += 1

    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'admin1', 'password': 'pass123'
    }))
    d = json.loads(r.read())
    token_admin = d['token']
    assert r.status == 200
    print(f'2. Setup: admin logueado -> {r.status} OK')
    ok += 1

    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/auth/register', {
        'username': 'profe1', 'password': 'pass456', 'rol': 'profesor'
    }))
    assert r.status == 201
    print(f'3. Setup: profesor creado -> {r.status} OK')
    ok += 1

    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'profe1', 'password': 'pass456'
    }))
    d = json.loads(r.read())
    token_profe = d['token']
    assert r.status == 200
    print(f'4. Setup: profesor logueado -> {r.status} OK')
    ok += 1

    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/auth/register', {
        'username': 'juga1', 'password': 'pass789', 'rol': 'jugador'
    }))
    assert r.status == 201
    print(f'5. Setup: jugador creado -> {r.status} OK')
    ok += 1

    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'juga1', 'password': 'pass789'
    }))
    d = json.loads(r.read())
    token_juga = d['token']
    assert r.status == 200
    print(f'6. Setup: jugador logueado -> {r.status} OK')
    ok += 1

    # ── Admin CRUD ─────────────────────────────────

    # 7. Admin crea jugador
    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/jugadores', {
        'nombre': 'Juan Perez', 'edad': 17, 'posicion': 'Delantero',
        'peso': 70.0, 'talla': 1.75
    }))
    d = json.loads(r.read())
    id_juan = d['id']
    assert r.status == 201 and d['nombre'] == 'Juan Perez' and d['activo'] == 1
    assert 'password_hash' not in d
    print(f'7. POST /jugadores admin -> {r.status} (id={id_juan}) OK')
    ok += 1

    # 8. Admin lista jugadores
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + '/jugadores'))
    d = json.loads(r.read())
    assert r.status == 200 and isinstance(d, list) and len(d) >= 1
    print(f'8. GET /jugadores admin -> {r.status} ({len(d)} jugadores) OK')
    ok += 1

    # 9. Admin obtiene jugador por id
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + f'/jugadores/{id_juan}'))
    d = json.loads(r.read())
    assert r.status == 200 and d['id'] == id_juan and d['nombre'] == 'Juan Perez'
    print(f'9. GET /jugadores/{id_juan} admin -> {r.status} OK')
    ok += 1

    # 10. Admin edita jugador
    r = urllib.request.urlopen(auth_req(token_admin, 'PUT', URL + f'/jugadores/{id_juan}', {
        'nombre': 'Juan Actualizado', 'edad': 18
    }))
    d = json.loads(r.read())
    assert r.status == 200 and d['nombre'] == 'Juan Actualizado' and d['edad'] == 18
    print(f'10. PUT /jugadores/{id_juan} admin -> {r.status} OK')
    ok += 1

    # 11. Admin desactiva jugador
    r = urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/jugadores/{id_juan}/estado', {
        'activo': False
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'11. PATCH /jugadores/{id_juan}/estado desactivar -> {r.status} OK')
    ok += 1

    # 12. Admin reactiva jugador
    r = urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/jugadores/{id_juan}/estado', {
        'activo': True
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'12. PATCH /jugadores/{id_juan}/estado activar -> {r.status} OK')
    ok += 1

    # 13. Filtrar por activo
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + '/jugadores?activo=true'))
    d = json.loads(r.read())
    assert r.status == 200 and all(j['activo'] == 1 for j in d)
    print(f'13. GET /jugadores?activo=true -> {r.status} ({len(d)} activos) OK')
    ok += 1

    # ── Profesor CRUD ──────────────────────────────

    # 14. Profesor crea jugador
    r = urllib.request.urlopen(auth_req(token_profe, 'POST', URL + '/jugadores', {
        'nombre': 'Pedro Gomez', 'edad': 16, 'posicion': 'Defensa',
        'peso': 65.0, 'talla': 1.70
    }))
    d = json.loads(r.read())
    id_pedro = d['id']
    assert r.status == 201 and d['nombre'] == 'Pedro Gomez'
    print(f'14. POST /jugadores profesor -> {r.status} (id={id_pedro}) OK')
    ok += 1

    # 15. Profesor lista jugadores
    r = urllib.request.urlopen(auth_req(token_profe, 'GET', URL + '/jugadores'))
    d = json.loads(r.read())
    assert r.status == 200 and isinstance(d, list) and len(d) >= 2
    print(f'15. GET /jugadores profesor -> {r.status} ({len(d)} jugadores) OK')
    ok += 1

    # 16. Profesor obtiene jugador
    r = urllib.request.urlopen(auth_req(token_profe, 'GET', URL + f'/jugadores/{id_pedro}'))
    d = json.loads(r.read())
    assert r.status == 200 and d['nombre'] == 'Pedro Gomez'
    print(f'16. GET /jugadores/{id_pedro} profesor -> {r.status} OK')
    ok += 1

    # 17. Profesor edita jugador
    r = urllib.request.urlopen(auth_req(token_profe, 'PUT', URL + f'/jugadores/{id_pedro}', {
        'posicion': 'Lateral'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and d['posicion'] == 'Lateral'
    print(f'17. PUT /jugadores/{id_pedro} profesor -> {r.status} OK')
    ok += 1

    # 18. Profesor desactiva jugador
    r = urllib.request.urlopen(auth_req(token_profe, 'PATCH', URL + f'/jugadores/{id_pedro}/estado', {
        'activo': False
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'18. PATCH /jugadores/{id_pedro}/estado profesor -> {r.status} OK')
    ok += 1

    # 19. Profesor reactiva jugador
    r = urllib.request.urlopen(auth_req(token_profe, 'PATCH', URL + f'/jugadores/{id_pedro}/estado', {
        'activo': True
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'19. PATCH /jugadores/{id_pedro}/estado profesor -> {r.status} OK')
    ok += 1

    # ── Jugador restricciones ──────────────────────

    # 20. Jugador no puede listar jugadores
    try:
        urllib.request.urlopen(auth_req(token_juga, 'GET', URL + '/jugadores'))
        print('20. GET /jugadores jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'20. GET /jugadores jugador -> {e.code} OK')
        ok += 1

    # 21. Jugador no puede crear jugador
    try:
        urllib.request.urlopen(auth_req(token_juga, 'POST', URL + '/jugadores', {
            'nombre': 'Jugador Malo'
        }))
        print('21. POST /jugadores jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'21. POST /jugadores jugador -> {e.code} OK')
        ok += 1

    # 22. Jugador no puede editar jugador
    try:
        urllib.request.urlopen(auth_req(token_juga, 'PUT', URL + f'/jugadores/{id_juan}', {
            'nombre': 'Hackeado'
        }))
        print('22. PUT /jugadores jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'22. PUT /jugadores jugador -> {e.code} OK')
        ok += 1

    # 23. Jugador no puede desactivar jugador
    try:
        urllib.request.urlopen(auth_req(token_juga, 'PATCH', URL + f'/jugadores/{id_juan}/estado', {
            'activo': False
        }))
        print('23. PATCH /jugadores/estado jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'23. PATCH /jugadores/estado jugador -> {e.code} OK')
        ok += 1

    # 24. Jugador no puede eliminar jugador
    try:
        urllib.request.urlopen(auth_req(token_juga, 'DELETE', URL + f'/jugadores/{id_juan}'))
        print('24. DELETE /jugadores jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'24. DELETE /jugadores jugador -> {e.code} OK')
        ok += 1

    # ── Jugador acceso a su propio perfil ──────────

    # 25. Crear jugador con id conocido
    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/jugadores', {
        'nombre': 'Jugador Vinculado'
    }))
    d = json.loads(r.read())
    id_vinculado = d['id']
    assert r.status == 201
    print(f'25. POST /jugadores jugador vinculo -> {r.status} (id={id_vinculado}) OK')
    ok += 1

    # 26. Crear usuario jugador con jugador_id
    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/auth/register', {
        'username': 'juga_vinculado', 'password': 'pass1234',
        'rol': 'jugador', 'jugador_id': id_vinculado
    }))
    assert r.status == 201
    print(f'26. POST /auth/register juga_vinculado con jugador_id -> {r.status} OK')
    ok += 1

    # 27. Login como juga_vinculado
    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'juga_vinculado', 'password': 'pass1234'
    }))
    d = json.loads(r.read())
    token_vinculado = d['token']
    assert r.status == 200
    print(f'27. POST /auth/login juga_vinculado -> {r.status} OK')
    ok += 1

    # 28. Jugador vinculado puede ver su propio perfil
    r = urllib.request.urlopen(auth_req(token_vinculado, 'GET', URL + f'/jugadores/{id_vinculado}'))
    d = json.loads(r.read())
    assert r.status == 200 and d['id'] == id_vinculado
    print(f'28. GET /jugadores/{id_vinculado} jugador vinculado -> {r.status} OK')
    ok += 1

    # 29. Jugador vinculado NO puede ver otro jugador
    try:
        urllib.request.urlopen(auth_req(token_vinculado, 'GET', URL + f'/jugadores/{id_juan}'))
        print('29. GET /jugadores/ otro jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'29. GET /jugadores/ otro jugador -> {e.code} OK')
        ok += 1

    # ── Sin token ──────────────────────────────────

    # 30. Sin token no puede listar
    try:
        urllib.request.urlopen(req('GET', URL + '/jugadores'))
        print('30. GET /jugadores sin token -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 401
        print(f'30. GET /jugadores sin token -> {e.code} OK')
        ok += 1

    # 31. Sin token no puede crear
    try:
        urllib.request.urlopen(req('POST', URL + '/jugadores', {
            'nombre': 'Sin Token'
        }))
        print('31. POST /jugadores sin token -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 401
        print(f'31. POST /jugadores sin token -> {e.code} OK')
        ok += 1

    # ── Validaciones ───────────────────────────────

    # 32. Sin nombre
    try:
        urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/jugadores', {
            'edad': 17
        }))
        print('32. POST /jugadores sin nombre -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'32. POST /jugadores sin nombre -> {e.code} OK')
        ok += 1

    # 33. Edad negativa
    try:
        urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/jugadores', {
            'nombre': 'Edad Mala', 'edad': -5
        }))
        print('33. POST /jugadores edad negativa -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'33. POST /jugadores edad negativa -> {e.code} OK')
        ok += 1

    # 34. Peso negativo
    try:
        urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/jugadores', {
            'nombre': 'Peso Malo', 'peso': -10.0
        }))
        print('34. POST /jugadores peso negativo -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'34. POST /jugadores peso negativo -> {e.code} OK')
        ok += 1

    # 35. Talla negativa
    try:
        urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/jugadores', {
            'nombre': 'Talla Mala', 'talla': -1.0
        }))
        print('35. POST /jugadores talla negativa -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'35. POST /jugadores talla negativa -> {e.code} OK')
        ok += 1

    # 36. Jugador creado con solo nombre funciona
    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/jugadores', {
        'nombre': 'Solo Nombre'
    }))
    d = json.loads(r.read())
    assert r.status == 201 and d['nombre'] == 'Solo Nombre'
    print(f'36. POST /jugadores solo nombre -> {r.status} OK')
    ok += 1

    # 37. GET jugador no encontrado
    try:
        urllib.request.urlopen(auth_req(token_admin, 'GET', URL + '/jugadores/9999'))
        print('37. GET /jugadores/9999 -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 404
        print(f'37. GET /jugadores/9999 -> {e.code} OK')
        ok += 1

    print(f'\nRESULTADO: {ok}/37 exitoso')
finally:
    proc.terminate()
    proc.wait()
    if ok != 37:
        sys.exit(1)
