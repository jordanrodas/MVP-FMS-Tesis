"""Test de endpoints de supervivencia Phase 5."""
import urllib.request, json, time, subprocess, sys, os, socket

BASE = os.path.dirname(os.path.abspath(__file__))
VENV_PY = os.path.join(BASE, "venv", "Scripts", "python.exe")

def wait_for_server(host, port, timeout=10):
    for _ in range(timeout):
        try:
            with socket.create_connection((host, port), timeout=1):
                return True
        except (ConnectionRefusedError, OSError):
            time.sleep(0.5)
    return False

proc = subprocess.Popen(
    [VENV_PY, '_run_server.py'],
    cwd=BASE, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
)

if not wait_for_server("localhost", 5000, 10):
    proc.terminate()
    print("ERROR: Server did not start")
    sys.exit(1)

URL = 'http://localhost:5000'
def req(m, u, d=None):
    b = json.dumps(d).encode() if d else None
    return urllib.request.Request(u, data=b, method=m, headers={'Content-Type':'application/json'})

ok = 0
try:
    # 1. GET /supervivencia
    r = urllib.request.urlopen(URL + '/supervivencia')
    data = json.loads(r.read())
    assert isinstance(data, list)
    print(f'1. GET /supervivencia -> {r.status} | {len(data)} registros OK')
    ok += 1

    # 2. GET /supervivencia/kaplan-meier
    r = urllib.request.urlopen(URL + '/supervivencia/kaplan-meier')
    data = json.loads(r.read())
    assert "tiempos" in data
    assert "supervivencia" in data
    assert "grafico_base64" in data
    print(f'2. GET /supervivencia/kaplan-meier -> {r.status} | {len(data["tiempos"])} puntos OK')
    ok += 1

    # 3. GET /supervivencia/cox
    r = urllib.request.urlopen(URL + '/supervivencia/cox')
    data = json.loads(r.read())
    assert "coeficientes" in data
    assert "concordance_index" in data
    print(f'3. GET /supervivencia/cox -> {r.status} | c-index={data["concordance_index"]} OK')
    ok += 1

    # 4. POST /supervivencia/registrar valido
    r = urllib.request.urlopen(req('POST', URL + '/supervivencia/registrar', {
        "jugador_id": 1,
        "tiempo_hasta_disminucion": 150,
        "evento_ocurrido": 1
    }))
    assert r.status == 201
    print(f'4. POST /supervivencia/registrar -> 201 OK')
    ok += 1

    # 5. POST /supervivencia/registrar incompleto -> 400
    try:
        urllib.request.urlopen(req('POST', URL + '/supervivencia/registrar', {}))
    except urllib.error.HTTPError as e:
        assert e.code == 400
        print(f'5. POST /supervivencia/registrar (incompleto) -> 400 OK')
        ok += 1

    # 6. GET /supervivencia/jugador/1
    r = urllib.request.urlopen(URL + '/supervivencia/jugador/1')
    data = json.loads(r.read())
    assert "predicciones" in data
    assert "jugador_nombre" in data
    assert len(data["predicciones"]) == 5  # 5 time points by default
    print(f'6. GET /supervivencia/jugador/1 -> {r.status} | {len(data["predicciones"])} predicciones OK')
    ok += 1

    # 7. GET /supervivencia/jugador/999 (no existe)
    try:
        urllib.request.urlopen(URL + '/supervivencia/jugador/999')
    except urllib.error.HTTPError as e:
        assert e.code == 404
        print(f'7. GET /supervivencia/jugador/999 -> 404 OK')
        ok += 1

    # 8. GET /supervivencia/<id> detalle
    r = urllib.request.urlopen(URL + '/supervivencia')
    todos = json.loads(r.read())
    if todos:
        first_id = todos[0]["id"]
        r = urllib.request.urlopen(URL + f'/supervivencia/{first_id}')
        data = json.loads(r.read())
        assert "jugador_id" in data
        print(f'8. GET /supervivencia/{first_id} -> {r.status} OK')
        ok += 1

    # 9. Endpoints historicos intactos
    r = urllib.request.urlopen(URL + '/jugadores')
    assert r.status == 200
    r = urllib.request.urlopen(URL + '/sesiones')
    assert r.status == 200
    r = urllib.request.urlopen(URL + '/predicciones')
    assert r.status == 200
    r = urllib.request.urlopen(URL + '/modelo-legacy-info')
    assert r.status == 200
    print(f'9. Endpoints historicos -> 200 OK')
    ok += 1

    print(f'\nRESULTADO: {ok}/9 exitoso')
finally:
    proc.terminate()
    proc.wait()
