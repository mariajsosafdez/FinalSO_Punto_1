# ─────────────────────────────────────────────────────────────────────────────
# Imagen base oficial de AWS para Lambda con Python 3.11
# Incluye el Lambda Runtime Interface Client (RIC) listo para usar
# ─────────────────────────────────────────────────────────────────────────────
FROM public.ecr.aws/lambda/python:3.11

# Directorio de trabajo dentro del contenedor (definido por la imagen base)
WORKDIR ${LAMBDA_TASK_ROOT}

# Copiar dependencias primero (aprovecha la caché de capas de Docker)
COPY requirements.txt .

# Instalar dependencias sin caché para mantener la imagen liviana
RUN pip install --no-cache-dir -r requirements.txt

# Copiar el código fuente de la aplicación
COPY app.py .

# Handler: <módulo>.<objeto_mangum>
# app.py  →  mangum_handler = Mangum(fastapi)
CMD ["app.mangum_handler"]
