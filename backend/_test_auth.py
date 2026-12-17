"""Pruebas de autenticacion (FASE 5B-1), autorizacion (FASE 5B-2A),
gestion de usuarios (FASE 5D-2A), lockout prevention y password validation."""

import json
import os
import sqlite3
import subprocess
import sys
import time
import urllib.request
import socket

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


def limpiar_usuarios():
    con = sqlite3.connect(DB_PATH)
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


limpiar_usuarios()

test_env = {**os.environ, "AUTH_SECRET_KEY": "test-secret-for-auth-test"}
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
    # ── Bootstrap ──────────────────────────────────────
    try:
        urllib.request.urlopen(req('POST', URL + '/auth/register', {
            'username': 'profe_x', 'password': 'pass', 'rol': 'profesor'
        }))
        print('1. POST /auth/register primer usuario no admin -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'1. POST /auth/register primer usuario no admin -> {e.code} OK')
        ok += 1

    r = urllib.request.urlopen(req('POST', URL + '/auth/register', {
        'username': 'admin1', 'password': 'pass123', 'rol': 'admin'
    }))
    d = json.loads(r.read())
    assert r.status == 201 and d['rol'] == 'admin' and 'password_hash' not in d
    print(f'2. POST /auth/register primer admin sin token -> {r.status} OK')
    ok += 1

    # ── Login admin ────────────────────────────────────
    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'admin1', 'password': 'pass123'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and 'token' in d and d['rol'] == 'admin'
    token_admin = d['token']
    admin_id = d['id']
    print(f'3. POST /auth/login admin -> {r.status} OK')
    ok += 1

    # ── Crear profesor y jugador con token admin ───────
    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/auth/register', {
        'username': 'profe1', 'password': 'pass456', 'rol': 'profesor'
    }))
    d = json.loads(r.read())
    profe_id = d['id']
    assert r.status == 201 and d['rol'] == 'profesor'
    print(f'4. POST /auth/register profesor con token admin -> {r.status} OK')
    ok += 1

    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/auth/register', {
        'username': 'juga1', 'password': 'pass789', 'rol': 'jugador'
    }))
    d = json.loads(r.read())
    juga_id = d['id']
    assert r.status == 201 and d['rol'] == 'jugador'
    print(f'5. POST /auth/register jugador con token admin -> {r.status} OK')
    ok += 1

    # ── Auth validation ────────────────────────────────
    try:
        urllib.request.urlopen(req('POST', URL + '/auth/register', {
            'username': 'nobody', 'password': 'x', 'rol': 'admin'
        }))
        print('6. POST /auth/register sin token -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 401
        print(f'6. POST /auth/register sin token -> {e.code} OK')
        ok += 1

    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'profe1', 'password': 'pass456'
    }))
    d = json.loads(r.read())
    token_profe = d['token']
    print(f'7. POST /auth/login profesor -> {r.status} OK')
    ok += 1

    try:
        urllib.request.urlopen(auth_req(token_profe, 'POST', URL + '/auth/register', {
            'username': 'profe2', 'password': 'x', 'rol': 'profesor'
        }))
        print('8. POST /auth/register con token profesor -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'8. POST /auth/register con token profesor -> {e.code} OK')
        ok += 1

    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'juga1', 'password': 'pass789'
    }))
    d = json.loads(r.read())
    token_juga = d['token']
    print(f'9. POST /auth/login jugador -> {r.status} OK')
    ok += 1

    try:
        urllib.request.urlopen(auth_req(token_juga, 'POST', URL + '/auth/register', {
            'username': 'juga2', 'password': 'x', 'rol': 'jugador'
        }))
        print('10. POST /auth/register con token jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'10. POST /auth/register con token jugador -> {e.code} OK')
        ok += 1

    try:
        urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/auth/register', {
            'username': 'bad', 'password': 'x', 'rol': 'invalido'
        }))
        print('11. POST /auth/register rol invalido -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'11. POST /auth/register rol invalido -> {e.code} OK')
        ok += 1

    # ── /auth/me ───────────────────────────────────────
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + '/auth/me'))
    d = json.loads(r.read())
    assert r.status == 200 and d['username'] == 'admin1' and 'password_hash' not in d
    print(f'12. GET /auth/me con token -> {r.status} OK')
    ok += 1

    try:
        urllib.request.urlopen(req('GET', URL + '/auth/me'))
        print('13. GET /auth/me sin token -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 401
        print(f'13. GET /auth/me sin token -> {e.code} OK')
        ok += 1

    try:
        urllib.request.urlopen(auth_req('token-falso', 'GET', URL + '/auth/me'))
        print('14. GET /auth/me token invalido -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 401
        print(f'14. GET /auth/me token invalido -> {e.code} OK')
        ok += 1

    # ── Gestion de usuarios (FASE 5D-2A) ──────────────

    # 15. Admin lista usuarios
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + '/auth/users'))
    d = json.loads(r.read())
    assert r.status == 200 and isinstance(d, list) and len(d) >= 3
    assert all('password_hash' not in u for u in d)
    print(f'15. GET /auth/users por admin -> {r.status} ({len(d)} usuarios) OK')
    ok += 1

    # 16. Admin filtra usuarios por rol
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + '/auth/users?rol=profesor'))
    d = json.loads(r.read())
    assert r.status == 200 and isinstance(d, list)
    assert all(u['rol'] == 'profesor' for u in d)
    print(f'16. GET /auth/users?rol=profesor -> {r.status} ({len(d)} usuarios) OK')
    ok += 1

    # 17. Admin obtiene usuario por id
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + f'/auth/users/{profe_id}'))
    d = json.loads(r.read())
    assert r.status == 200 and d['id'] == profe_id and d['username'] == 'profe1'
    assert 'password_hash' not in d
    print(f'17. GET /auth/users/{profe_id} -> {r.status} OK')
    ok += 1

    # 18. Admin actualiza username
    r = urllib.request.urlopen(auth_req(token_admin, 'PUT', URL + f'/auth/users/{profe_id}', {
        'username': 'profe_actualizado'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and d['username'] == 'profe_actualizado'
    assert 'password_hash' not in d
    print(f'18. PUT /auth/users/{profe_id} username -> {r.status} OK')
    ok += 1

    # 19. Admin actualiza rol valido
    r = urllib.request.urlopen(auth_req(token_admin, 'PUT', URL + f'/auth/users/{profe_id}', {
        'rol': 'jugador'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and d['rol'] == 'jugador'
    print(f'19. PUT /auth/users/{profe_id} rol jugador -> {r.status} OK')
    ok += 1

    # 20. Admin no puede asignar rol invalido
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PUT', URL + f'/auth/users/{profe_id}', {
            'rol': 'invalido'
        }))
        print('20. PUT /auth/users rol invalido -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'20. PUT /auth/users rol invalido -> {e.code} OK')
        ok += 1

    # 21. Admin desactiva usuario
    r = urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{profe_id}/estado', {
        'activo': False
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'21. PATCH /auth/users/{profe_id}/estado desactivar -> {r.status} OK')
    ok += 1

    # 22. Usuario desactivado no puede autenticarse
    try:
        urllib.request.urlopen(req('POST', URL + '/auth/login', {
            'username': 'profe_actualizado', 'password': 'pass456'
        }))
        print('22. POST /auth/login desactivado -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 401
        print(f'22. POST /auth/login desactivado -> {e.code} OK')
        ok += 1

    # 23. Admin reactiva usuario
    r = urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{profe_id}/estado', {
        'activo': True
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'23. PATCH /auth/users/{profe_id}/estado activar -> {r.status} OK')
    ok += 1

    # 24. Admin cambia password
    r = urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{profe_id}/password', {
        'nueva_password': 'nueva_pass_123'
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'24. PATCH /auth/users/{profe_id}/password -> {r.status} OK')
    ok += 1

    # 25. Login funciona con nueva password
    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'profe_actualizado', 'password': 'nueva_pass_123'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and 'token' in d
    print(f'25. POST /auth/login con nueva password -> {r.status} OK')
    ok += 1

    # 26. Profesor no puede listar usuarios
    try:
        urllib.request.urlopen(auth_req(token_profe, 'GET', URL + '/auth/users'))
        print('26. GET /auth/users por profesor -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'26. GET /auth/users por profesor -> {e.code} OK')
        ok += 1

    # 27. Jugador no puede listar usuarios
    try:
        urllib.request.urlopen(auth_req(token_juga, 'GET', URL + '/auth/users'))
        print('27. GET /auth/users por jugador -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 403
        print(f'27. GET /auth/users por jugador -> {e.code} OK')
        ok += 1

    # 28. Request sin token no puede listar usuarios
    try:
        urllib.request.urlopen(req('GET', URL + '/auth/users'))
        print('28. GET /auth/users sin token -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 401
        print(f'28. GET /auth/users sin token -> {e.code} OK')
        ok += 1

    # 29. No se devuelve password_hash en GET /auth/users
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + '/auth/users'))
    d = json.loads(r.read())
    for u in d:
        assert 'password_hash' not in u
    print('29. password_hash no aparece en listado OK')
    ok += 1

    # 30. Admin puede consultar su propio perfil via users/:id
    r = urllib.request.urlopen(auth_req(token_admin, 'GET', URL + f'/auth/users/{admin_id}'))
    d = json.loads(r.read())
    assert r.status == 200 and d['id'] == admin_id
    print(f'30. GET /auth/users/{admin_id} admin propio -> {r.status} OK')
    ok += 1

    # ── Lockout prevention (FASE 5D-2A correccion) ────

    # 31. No permitir cambiar rol del unico admin a profesor
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PUT', URL + f'/auth/users/{admin_id}', {
            'rol': 'profesor'
        }))
        print('31. PUT /auth/users admin rol profesor (unico admin) -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'31. PUT /auth/users admin rol profesor (unico admin) -> {e.code} OK')
        ok += 1

    # 32. No permitir cambiar rol del unico admin a jugador
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PUT', URL + f'/auth/users/{admin_id}', {
            'rol': 'jugador'
        }))
        print('32. PUT /auth/users admin rol jugador (unico admin) -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'32. PUT /auth/users admin rol jugador (unico admin) -> {e.code} OK')
        ok += 1

    # 33. No permitir desactivar al unico admin via PATCH estado
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{admin_id}/estado', {
            'activo': False
        }))
        print('33. PATCH /auth/users/.../estado desactivar unico admin -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'33. PATCH /auth/users/.../estado desactivar unico admin -> {e.code} OK')
        ok += 1

    # 34. No permitir desactivar al unico admin via PUT con activo=false
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PUT', URL + f'/auth/users/{admin_id}', {
            'activo': False
        }))
        print('34. PUT /auth/users admin activo=false (unico admin) -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'34. PUT /auth/users admin activo=false (unico admin) -> {e.code} OK')
        ok += 1

    # 35. Crear segundo admin
    r = urllib.request.urlopen(auth_req(token_admin, 'POST', URL + '/auth/register', {
        'username': 'admin2', 'password': 'pass_admin2', 'rol': 'admin'
    }))
    d = json.loads(r.read())
    admin2_id = d['id']
    assert r.status == 201 and d['rol'] == 'admin'
    print(f'35. POST /auth/register admin2 -> {r.status} OK')
    ok += 1

    # 36. Login admin2
    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'admin2', 'password': 'pass_admin2'
    }))
    d = json.loads(r.read())
    token_admin2 = d['token']
    assert r.status == 200 and 'token' in d and d['rol'] == 'admin'
    print(f'36. POST /auth/login admin2 -> {r.status} OK')
    ok += 1

    # 37. Desactivar admin1 (2 admins activos -> permitido)
    r = urllib.request.urlopen(auth_req(token_admin2, 'PATCH', URL + f'/auth/users/{admin_id}/estado', {
        'activo': False
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'37. PATCH /auth/users/{admin_id}/estado desactivar (2 admins) -> {r.status} OK')
    ok += 1

    # 38. Reactivar admin1
    r = urllib.request.urlopen(auth_req(token_admin2, 'PATCH', URL + f'/auth/users/{admin_id}/estado', {
        'activo': True
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'38. PATCH /auth/users/{admin_id}/estado reactivar -> {r.status} OK')
    ok += 1

    # 39. Cambiar rol admin1 a profesor (2 admins -> permitido)
    r = urllib.request.urlopen(auth_req(token_admin2, 'PUT', URL + f'/auth/users/{admin_id}', {
        'rol': 'profesor'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and d['rol'] == 'profesor'
    print(f'39. PUT /auth/users/{admin_id} rol profesor (2 admins) -> {r.status} OK')
    ok += 1

    # 40. Restaurar rol admin1 a admin via admin2
    r = urllib.request.urlopen(auth_req(token_admin2, 'PUT', URL + f'/auth/users/{admin_id}', {
        'rol': 'admin'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and d['rol'] == 'admin'
    print(f'40. PUT /auth/users/{admin_id} restaurar admin -> {r.status} OK')
    ok += 1

    # ── Password validation (FASE 5D-2A correccion) ──

    # 41. Password vacio rechazado
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{juga_id}/password', {
            'nueva_password': ''
        }))
        print('41. PATCH password vacio -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'41. PATCH password vacio -> {e.code} OK')
        ok += 1

    # 42. Password demasiado corta (1 char)
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{juga_id}/password', {
            'nueva_password': 'a'
        }))
        print('42. PATCH password 1 char -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'42. PATCH password 1 char -> {e.code} OK')
        ok += 1

    # 43. Password demasiado corta (2 chars)
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{juga_id}/password', {
            'nueva_password': 'ab'
        }))
        print('43. PATCH password 2 chars -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'43. PATCH password 2 chars -> {e.code} OK')
        ok += 1

    # 44. Password demasiado corta (3 chars)
    try:
        urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{juga_id}/password', {
            'nueva_password': 'abc'
        }))
        print('44. PATCH password 3 chars -> FAIL')
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'44. PATCH password 3 chars -> {e.code} OK')
        ok += 1

    # 45. Password valida (4 chars)
    r = urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{juga_id}/password', {
        'nueva_password': 'abcd'
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'45. PATCH password 4 chars -> {r.status} OK')
    ok += 1

    # 46. Login con nueva password valida
    r = urllib.request.urlopen(req('POST', URL + '/auth/login', {
        'username': 'juga1', 'password': 'abcd'
    }))
    d = json.loads(r.read())
    assert r.status == 200 and 'token' in d
    print(f'46. POST /auth/login con nueva password -> {r.status} OK')
    ok += 1

    # 47. Restaurar password original
    r = urllib.request.urlopen(auth_req(token_admin, 'PATCH', URL + f'/auth/users/{juga_id}/password', {
        'nueva_password': 'pass789'
    }))
    d = json.loads(r.read())
    assert r.status == 200
    print(f'47. PATCH restaurar password original -> {r.status} OK')
    ok += 1

    print(f'\nRESULTADO: {ok}/47 exitoso')
finally:
    proc.terminate()
    proc.wait()
    if ok != 47:
        sys.exit(1)
