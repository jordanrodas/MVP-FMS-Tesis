"""Test de endpoints legacy."""
import urllib.request, json, time, subprocess, sys, os, socket
from database.init_db import crear_tablas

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

crear_tablas()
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

ok=0
try:
    # 1. GET /modelo-legacy-info
    r = urllib.request.urlopen(URL + '/modelo-legacy-info')
    d = json.loads(r.read())
    assert d.get('run_id'), "Sin run_id"
    print(f'1. GET /modelo-legacy-info -> 200 | run_id={d["run_id"][:12]}... OK')
    ok+=1

    # 2. POST /entrenar-modelo-legacy
    r = urllib.request.urlopen(req('POST', URL + '/entrenar-modelo-legacy'))
    d = json.loads(r.read())
    assert d.get('run_id'), "Sin run_id en respuesta"
    assert d.get('mensaje') == 'Modelo legacy entrenado correctamente'
    print(f'2. POST /entrenar-modelo-legacy -> {r.status} | acc={d["accuracy"]} auc={d["auc_roc"]} OK')
    ok+=1

    # 3. POST /prediccion-legacy - bajo
    bajo = {"Age":19,"Height_cm":170,"Weight_kg":65,"Position":"Midfielder","Training_Hours_Per_Week":8,"Matches_Played_Past_Season":10,"Previous_Injury_Count":0,"Knee_Strength_Score":85,"Hamstring_Flexibility":90,"Reaction_Time_ms":220,"Balance_Test_Score":90,"Sprint_Speed_10m_s":5.2,"Agility_Score":88,"Sleep_Hours_Per_Night":9,"Stress_Level_Score":2,"Nutrition_Quality_Score":90,"Warmup_Routine_Adherence":1,"BMI":22.5}
    r = urllib.request.urlopen(req('POST', URL + '/prediccion-legacy', bajo))
    p = json.loads(r.read())
    assert 'riesgo' in p and 'probabilidad' in p and 'clase_predicha' in p
    print(f'3. POST /prediccion-legacy (bajo) -> {r.status} | riesgo={p["riesgo"]} prob={p["probabilidad"]} clase={p["clase_predicha"]} OK')
    ok+=1

    # 4. POST /prediccion-legacy - alto
    alto = {"Age":23,"Height_cm":185,"Weight_kg":82,"Position":"Forward","Training_Hours_Per_Week":18,"Matches_Played_Past_Season":35,"Previous_Injury_Count":3,"Knee_Strength_Score":40,"Hamstring_Flexibility":25,"Reaction_Time_ms":320,"Balance_Test_Score":45,"Sprint_Speed_10m_s":6.8,"Agility_Score":35,"Sleep_Hours_Per_Night":5,"Stress_Level_Score":8,"Nutrition_Quality_Score":35,"Warmup_Routine_Adherence":0,"BMI":24.0}
    r = urllib.request.urlopen(req('POST', URL + '/prediccion-legacy', alto))
    p = json.loads(r.read())
    print(f'4. POST /prediccion-legacy (alto) -> {r.status} | riesgo={p["riesgo"]} prob={p["probabilidad"]} clase={p["clase_predicha"]} OK')
    ok+=1

    # 5. Endpoints historicos intactos (GET /jugadores ya no es publico)
    r = urllib.request.urlopen(URL + '/sesiones')
    assert r.status == 200
    r = urllib.request.urlopen(URL + '/predicciones')
    assert r.status == 200
    print(f'5. Endpoints historicos -> 200 OK')
    ok+=1

    print(f'\nRESULTADO: {ok}/5 exitoso')
finally:
    proc.terminate(); proc.wait()
