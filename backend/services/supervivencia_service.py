import io
import base64
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
import numpy as np
from database.connection import get_connection
from lifelines import KaplanMeierFitter, CoxPHFitter


# ── Cache de modelos ──────────────────────────────────
_km_model = None
_cox_model = None


def _cargar_datos_supervivencia():
    """Carga todos los registros de supervivencia + datos del jugador."""
    conn = get_connection()
    rows = conn.execute("""
        SELECT s.*, j.edad, j.posicion
        FROM supervivencia s
        JOIN jugadores j ON s.jugador_id = j.id
    """).fetchall()
    conn.close()
    if not rows:
        return pd.DataFrame()
    df = pd.DataFrame([dict(r) for r in rows])
    return df


def _cargar_km():
    global _km_model
    if _km_model is not None:
        return _km_model
    df = _cargar_datos_supervivencia()
    if df.empty:
        return None
    kmf = KaplanMeierFitter()
    kmf.fit(durations=df["tiempo_hasta_disminucion"], event_observed=df["evento_ocurrido"])
    _km_model = kmf
    return _km_model


def _cargar_cox():
    global _cox_model
    if _cox_model is not None:
        return _cox_model
    df = _cargar_datos_supervivencia()
    if df.empty:
        return None
    if len(df) < 5:
        return None
    # One-hot encode posicion
    df_cox = pd.get_dummies(df, columns=["posicion"], prefix="pos", drop_first=True)
    cols = [c for c in df_cox.columns if c not in ("id", "jugador_id", "fecha")]
    try:
        cph = CoxPHFitter()
        cph.fit(df_cox[cols], duration_col="tiempo_hasta_disminucion", event_col="evento_ocurrido")
        _cox_model = cph
    except Exception:
        return None
    return _cox_model


def recargar_modelos_supervivencia():
    global _km_model, _cox_model
    _km_model = None
    _cox_model = None


# ── Kaplan-Meier ──────────────────────────────────────

def obtener_curva_km():
    """Retorna los puntos (x, y) de la curva de supervivencia KM."""
    kmf = _cargar_km()
    if kmf is None:
        return {"error": "No hay datos de supervivencia en la base de datos"}, 0
    return {
        "tiempos": kmf.timeline.tolist(),
        "supervivencia": kmf.survival_function_.iloc[:, 0].tolist(),
        "numero_eventos": int(kmf.event_table["observed"].sum()),
        "numero_censurados": int(kmf.event_table["censored"].sum()),
        "tiempo_mediano": float(kmf.median_survival_time_) if not np.isnan(kmf.median_survival_time_) else None
    }, 1


def generar_grafico_km():
    """Genera la grafica KM y la retorna como base64."""
    kmf = _cargar_km()
    if kmf is None:
        return None
    fig, ax = plt.subplots(figsize=(8, 5))
    kmf.plot_survival_function(ax=ax)
    ax.set_title("Curva de Supervivencia Kaplan-Meier")
    ax.set_xlabel("Tiempo (dias)")
    ax.set_ylabel("Probabilidad de Supervivencia")
    ax.grid(True, alpha=0.3)
    buf = io.BytesIO()
    fig.savefig(buf, format="png", dpi=100, bbox_inches="tight")
    plt.close(fig)
    buf.seek(0)
    return base64.b64encode(buf.read()).decode("utf-8")


# ── Cox Proportional Hazards ──────────────────────────

def obtener_resumen_cox():
    """Retorna coeficientes, hazard ratios y metricas del modelo Cox."""
    cph = _cargar_cox()
    if cph is None:
        return {"error": "No hay datos de supervivencia en la base de datos"}, 0
    try:
        summary = cph.summary
    except Exception:
        return {"error": "El modelo Cox no pudo converger con los datos actuales. Se necesitan mas registros con eventos variados."}, 0
    coeficientes = {}
    for idx, row in summary.iterrows():
        coeficientes[str(idx)] = {
            "coef": round(row["coef"], 4),
            "exp(coef)": round(row["exp(coef)"], 4),
            "se(coef)": round(row["se(coef)"], 4),
            "z": round(row["z"], 4),
            "p": round(row["p"], 4),
            "ci_lower": round(row["coef lower 95%"], 4),
            "ci_upper": round(row["coef upper 95%"], 4)
        }
    return {
        "coeficientes": coeficientes,
        "log_likelihood": round(cph.log_likelihood_, 4),
        "concordance_index": round(cph.concordance_index_, 4),
        "numero_observaciones": int(cph.weights.sum()),
        "numero_eventos": int(cph.event_observed.sum())
    }, 1


def predecir_supervivencia_jugador(jugador_id, tiempos=None):
    """
    Predice la probabilidad de supervivencia de un jugador a partir de su edad y posicion.
    Usa el modelo Cox si hay datos suficientes; sino, usa la curva KM general.
    """
    conn = get_connection()
    jugador = conn.execute("SELECT * FROM jugadores WHERE id = ?", (jugador_id,)).fetchone()
    conn.close()
    if not jugador:
        return {"error": "Jugador no encontrado"}, 0

    jugador = dict(jugador)
    if tiempos is None:
        tiempos = [30, 60, 90, 180, 365]

    cph = _cargar_cox()
    if cph is not None:
        df_jugador = pd.DataFrame([{
            "edad": jugador["edad"],
            "posicion": jugador["posicion"]
        }])
        df_jugador = pd.get_dummies(df_jugador, columns=["posicion"], prefix="pos", drop_first=True)
        # Asegurar mismas columnas que el modelo
        cols_modelo = [c for c in cph.params_.index if c != "baseline"]
        for c in cols_modelo:
            if c not in df_jugador.columns:
                df_jugador[c] = 0
        df_jugador = df_jugador[cols_modelo]
        surv = cph.predict_survival_function(df_jugador, times=tiempos)
        probas = surv.iloc[:, 0].tolist()
    else:
        kmf = _cargar_km()
        if kmf is None:
            return {"error": "No hay datos de supervivencia para generar prediccion"}, 0
        probas = [float(kmf.predict(t)) for t in tiempos]

    predicciones = []
    for t, p in zip(tiempos, probas):
        riesgo = "bajo" if p >= 0.7 else ("medio" if p >= 0.4 else "alto")
        predicciones.append({
            "tiempo_dias": t,
            "probabilidad_supervivencia": round(p, 4),
            "riesgo": riesgo
        })

    return {
        "jugador_id": jugador_id,
        "jugador_nombre": jugador["nombre"],
        "predicciones": predicciones,
        "modelo_usado": "Cox" if cph is not None else "Kaplan-Meier"
    }, 1


# ── CRUD ──────────────────────────────────────────────

def registrar_supervivencia(data):
    conn = get_connection()
    cursor = conn.cursor()
    cursor.execute("""
        INSERT INTO supervivencia
            (jugador_id, tiempo_hasta_disminucion, evento_ocurrido)
        VALUES (?, ?, ?)
    """, (
        data["jugador_id"],
        data["tiempo_hasta_disminucion"],
        data["evento_ocurrido"]
    ))
    conn.commit()
    conn.close()
    recargar_modelos_supervivencia()


def obtener_todos_supervivencia():
    conn = get_connection()
    rows = conn.execute("""
        SELECT s.*, j.nombre AS jugador_nombre
        FROM supervivencia s
        JOIN jugadores j ON s.jugador_id = j.id
        ORDER BY s.fecha DESC
    """).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def obtener_supervivencia_por_id(supervivencia_id):
    conn = get_connection()
    row = conn.execute(
        "SELECT * FROM supervivencia WHERE id = ?", (supervivencia_id,)
    ).fetchone()
    conn.close()
    return dict(row) if row else None
