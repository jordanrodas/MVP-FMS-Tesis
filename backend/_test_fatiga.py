"""Test de endpoints principales de fatiga (Fase 4)."""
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
    # 1. POST /entrenar-modelo (fatiga)
    r = urllib.request.urlopen(req('POST', URL + '/entrenar-modelo'))
    d = json.loads(r.read())
    assert 'mae' in d and 'rmse' in d and 'r2' in d, f"Faltan metricas: {list(d.keys())}"
    assert 'modelo_version' in d
    assert 'umbral_bajo' in d and 'umbral_alto' in d
    # No debe tener campos de lesion
    assert 'accuracy' not in d
    assert 'precision' not in d
    assert 'recall' not in d
    print(f'1. POST /entrenar-modelo (fatiga) -> {r.status} | mae={d["mae"]} rmse={d["rmse"]} r2={d["r2"]} OK')
    ok += 1

    # 2. POST /prediccion (fatiga)
    payload = {
        'parte': 1, 'tipo_f11': 1, 'tipo_fsala': 0, 'tipo_entreno': 0,
        'dist_total_1': 1048, 'correr_alta_vel_1': 0, 'dist_alta_int_1': 112,
        'dist_por_min_1': 70, 'segmento_1': 15, 'dist_total_2': 1318,
        'correr_alta_vel_2': 43, 'dist_alta_int_2': 208, 'dist_por_min_2': 88,
        'segmento_2': 30, 'dist_total_3': 1440, 'correr_alta_vel_3': 119,
        'dist_alta_int_3': 295, 'dist_por_min_3': 96, 'segmento_3': 45,
        'subsegmento': 1, 'tiempo_restante': 15, 'impactos': 26,
        'velocidad_max': 27.56, 'num_sprints': 8, 'dist_sprint': 127,
        'aceleraciones': 39, 'desaceleraciones': 29, 'calorias': 684,
        'hsr_por_min': 3, 'hid_por_min': 14, 'dist_sprint_por_min': 2,
        'step_balance_l': 50, 'step_balance_r': 50
    }
    r = urllib.request.urlopen(req('POST', URL + '/prediccion', payload))
    p = json.loads(r.read())
    assert 'dsl_estimado' in p, f"Falta dsl_estimado: {list(p.keys())}"
    assert 'nivel_fatiga' in p
    assert 'recomendacion' in p
    assert 'modelo_version' in p
    # No debe tener campos de lesion
    assert 'riesgo' not in p
    assert 'probabilidad' not in p
    assert 'clase_predicha' not in p
    print(f'2. POST /prediccion (fatiga) -> {r.status} | dsl={p["dsl_estimado"]} nivel={p["nivel_fatiga"]} OK')
    ok += 1

    # 3. GET /modelo-info (fatiga)
    r = urllib.request.urlopen(URL + '/modelo-info')
    d = json.loads(r.read())
    assert 'modelo_version' in d, f"Falta modelo_version: {list(d.keys())}"
    assert 'metricas' in d
    assert 'mae' in d['metricas'] or 'mae' in d
    assert 'umbrales_fatiga' in d
    # No debe tener campos de lesion
    assert 'run_id' not in d
    assert 'accuracy_test' not in d
    print(f'3. GET /modelo-info (fatiga) -> {r.status} | version={d["modelo_version"]} OK')
    ok += 1

    print(f'\nRESULTADO: {ok}/3 exitoso')
finally:
    proc.terminate()
    proc.wait()
