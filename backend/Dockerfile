FROM python:3.13-slim
ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1 \
    FMS_HOST=0.0.0.0 PORT=5000 FMS_DB_PATH=/data/database.db \
    FMS_MODEL_BUNDLE=/artifacts/fatiga.joblib MPLCONFIGDIR=/tmp/matplotlib \
    OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1

WORKDIR /app
COPY requirements-runtime.txt ./
RUN pip install --no-cache-dir -r requirements-runtime.txt
RUN useradd --create-home --uid 10001 fms && mkdir /data /artifacts && chown fms:fms /data /artifacts
COPY . .
USER fms
EXPOSE 5000
HEALTHCHECK --interval=30s --timeout=5s --start-period=40s --retries=3 \
    CMD python -c "import os,urllib.request; urllib.request.urlopen('http://127.0.0.1:'+os.environ['PORT']+'/health',timeout=3).close()"
CMD ["python", "server.py", "servir"]
