#!/usr/bin/env bash
# =============================================================================
# deploy.sh — Construye la imagen Docker y la sube a Amazon ECR
#
# Uso:
#   chmod +x deploy.sh
#   ./deploy.sh
#
# Variables de entorno requeridas (o editar los valores por defecto abajo):
#   AWS_ACCOUNT_ID  — ID de la cuenta AWS (12 dígitos)
#   AWS_REGION      — Región donde existe / se creará el repositorio ECR
#   ECR_REPO        — Nombre del repositorio en ECR
# =============================================================================

set -euo pipefail   # Salir ante cualquier error, variable no definida o fallo en pipe

# ──────────────────────────────────────────────────────────────────────────────
# 1. Configuración — editar estos valores según tu cuenta AWS
# ──────────────────────────────────────────────────────────────────────────────
AWS_ACCOUNT_ID="${AWS_ACCOUNT_ID:-131867188424}"
AWS_REGION="${AWS_REGION:-us-east-2}"
ECR_REPO="${ECR_REPO:-lambda-fastapi}"
IMAGE_TAG="latest"

ECR_URI="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPO}"

echo "============================================================"
echo "  Despliegue de imagen Lambda — FastAPI + Mangum"
echo "============================================================"
echo "  Cuenta   : ${AWS_ACCOUNT_ID}"
echo "  Región   : ${AWS_REGION}"
echo "  Repo ECR : ${ECR_REPO}"
echo "  URI      : ${ECR_URI}:${IMAGE_TAG}"
echo "============================================================"

# ──────────────────────────────────────────────────────────────────────────────
# 2. Crear el repositorio ECR si todavía no existe
# ──────────────────────────────────────────────────────────────────────────────
echo ""
echo "[1/4] Verificando / creando repositorio ECR..."
aws ecr describe-repositories \
    --repository-names "${ECR_REPO}" \
    --region "${AWS_REGION}" \
    > /dev/null 2>&1 \
  || aws ecr create-repository \
        --repository-name "${ECR_REPO}" \
        --region "${AWS_REGION}" \
        --image-scanning-configuration scanOnPush=true \
        --image-tag-mutability MUTABLE

echo "    ✔  Repositorio listo: ${ECR_REPO}"

# ──────────────────────────────────────────────────────────────────────────────
# 3. Autenticarse en ECR
# ──────────────────────────────────────────────────────────────────────────────
echo ""
echo "[2/4] Autenticando Docker en ECR..."
aws ecr get-login-password \
    --region "${AWS_REGION}" \
  | docker login \
        --username AWS \
        --password-stdin \
        "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

echo "    ✔  Autenticación exitosa"

# ──────────────────────────────────────────────────────────────────────────────
# 4. Construir la imagen Docker (i)
# ──────────────────────────────────────────────────────────────────────────────
echo ""
echo "[3/4] Construyendo imagen Docker..."
docker build \
    --platform linux/amd64 \
    --tag "${ECR_REPO}:${IMAGE_TAG}" \
    .

echo "    ✔  Imagen construida: ${ECR_REPO}:${IMAGE_TAG}"

# ──────────────────────────────────────────────────────────────────────────────
# 5. Etiquetar la imagen con la URI de ECR (ii) y subir (iii)
# ──────────────────────────────────────────────────────────────────────────────
echo ""
echo "[4/4] Etiquetando y subiendo imagen a ECR..."

# Etiquetar con la URI completa de ECR manteniendo la etiqueta "latest"
docker tag "${ECR_REPO}:${IMAGE_TAG}" "${ECR_URI}:${IMAGE_TAG}"
echo "    ✔  Etiqueta asignada: ${ECR_URI}:${IMAGE_TAG}"

# Push al registry de AWS
docker push "${ECR_URI}:${IMAGE_TAG}"
echo "    ✔  Imagen publicada en ECR"

# ──────────────────────────────────────────────────────────────────────────────
# 6. Resumen final
# ──────────────────────────────────────────────────────────────────────────────
echo ""
echo "============================================================"
echo "  ✅  Despliegue completado exitosamente"
echo "  URI de imagen:"
echo "  ${ECR_URI}:${IMAGE_TAG}"
echo "============================================================"
echo ""
echo "Próximos pasos:"
echo "  • Crea la función Lambda con esta imagen desde la consola AWS"
echo "    o ejecuta:"
echo ""
echo "  aws lambda create-function \\"
echo "    --function-name lambda-fastapi \\"
echo "    --package-type Image \\"
echo "    --code ImageUri=${ECR_URI}:${IMAGE_TAG} \\"
echo "    --role arn:aws:iam::${AWS_ACCOUNT_ID}:role/lambda-execution-role \\"
echo "    --region ${AWS_REGION}"
echo ""