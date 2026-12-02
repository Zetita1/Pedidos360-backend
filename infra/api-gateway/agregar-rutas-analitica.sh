#!/usr/bin/env bash
#
# Agrega al API Gateway existente las rutas que nacieron con la EP5:
#   - ms-analitica (8086), el microservicio nuevo: metricas, stock y alertas
#   - ms-mensajeria (8085): administracion de topicos y grupos de Kafka
#   - ms-notificaciones (8084): el archivo de hechos de pedidos
#
# No recrea el API ni toca las rutas que ya existen: reutiliza su autorizador JWT, asi que
# todo lo nuevo queda protegido igual que lo anterior.
#
# Es idempotente: si una ruta ya existe, la deja como esta y sigue.
#
# Uso:
#   export API_ID=j9w6eomnw5
#   export BACKEND_HOST=54.156.41.241
#   ./agregar-rutas-analitica.sh
set -euo pipefail
export AWS_PAGER="" MSYS_NO_PATHCONV=1

API_ID="${API_ID:?Falta API_ID}"
BACKEND_HOST="${BACKEND_HOST:?Falta BACKEND_HOST}"
REGION="${AWS_REGION:-us-east-1}"

echo "==> 1/5 Buscando el autorizador JWT del API ${API_ID}"
AUTH_ID="$(aws apigatewayv2 get-authorizers --region "${REGION}" --api-id "${API_ID}" \
  --query 'Items[?Name==`entra-external-id`].AuthorizerId | [0]' --output text)"
if [[ -z "${AUTH_ID}" || "${AUTH_ID}" == "None" ]]; then
  echo "No se encontro el autorizador entra-external-id en el API ${API_ID}" >&2
  exit 1
fi
echo "    AuthorizerId=${AUTH_ID}"

echo "==> 2/5 Rutas que ya existen (para no duplicarlas)"
EXISTENTES="$(aws apigatewayv2 get-routes --region "${REGION}" --api-id "${API_ID}" \
  --query 'Items[].RouteKey' --output text)"
ANTES="$(aws apigatewayv2 get-routes --region "${REGION}" --api-id "${API_ID}" \
  --query 'length(Items)' --output text)"
echo "    ${ANTES} rutas publicadas actualmente"

# Reutiliza la integracion que ya apunta a un puerto, o crea una nueva si no hay.
integracion_de() {
  local puerto="$1"
  local existente
  existente="$(aws apigatewayv2 get-integrations --region "${REGION}" --api-id "${API_ID}" \
    --query "Items[?IntegrationUri=='http://${BACKEND_HOST}:${puerto}'].IntegrationId | [0]" \
    --output text)"
  if [[ -n "${existente}" && "${existente}" != "None" ]]; then
    echo "${existente}"
    return
  fi
  aws apigatewayv2 create-integration \
    --region "${REGION}" \
    --api-id "${API_ID}" \
    --integration-type HTTP_PROXY \
    --integration-method ANY \
    --payload-format-version 1.0 \
    --integration-uri "http://${BACKEND_HOST}:${puerto}" \
    --request-parameters 'overwrite:path=$request.path' \
    --query 'IntegrationId' --output text
}

echo "==> 3/5 Resolviendo integraciones"
INT_ANALITICA="$(integracion_de 8086)"
INT_MENSAJERIA="$(integracion_de 8085)"
INT_NOTIFICACIONES="$(integracion_de 8084)"
echo "    analitica=${INT_ANALITICA} mensajeria=${INT_MENSAJERIA} notificaciones=${INT_NOTIFICACIONES}"

echo "==> 4/5 Creando las rutas que falten (todas con validacion JWT)"
NUEVAS=0
crear_ruta() {
  local clave="$1" integracion="$2"
  printf '    %-56s' "${clave}"
  if grep -qF -- "${clave}" <<<"${EXISTENTES}"; then
    echo "ya existia"
    return
  fi
  aws apigatewayv2 create-route \
    --region "${REGION}" \
    --api-id "${API_ID}" \
    --route-key "${clave}" \
    --target "integrations/${integracion}" \
    --authorization-type JWT \
    --authorizer-id "${AUTH_ID}" \
    --query 'AuthorizationType' --output text
  NUEVAS=$((NUEVAS + 1))
}

# ms-analitica (8086): todo lo que construyen los consumidores de Kafka
crear_ruta 'GET /api/v1/analitica/resumen'                        "${INT_ANALITICA}"
crear_ruta 'GET /api/v1/analitica/ventas/diarias'                 "${INT_ANALITICA}"
crear_ruta 'GET /api/v1/analitica/ventas/clientes'                "${INT_ANALITICA}"
crear_ruta 'GET /api/v1/analitica/stock'                          "${INT_ANALITICA}"
crear_ruta 'GET /api/v1/analitica/alertas'                        "${INT_ANALITICA}"
crear_ruta 'GET /api/v1/analitica/eventos'                        "${INT_ANALITICA}"

# ms-mensajeria (8085): administracion de topicos de Kafka
crear_ruta 'GET /api/v1/streaming/topicos'                        "${INT_MENSAJERIA}"
crear_ruta 'POST /api/v1/streaming/topicos'                       "${INT_MENSAJERIA}"
crear_ruta 'GET /api/v1/streaming/topicos/cluster'                "${INT_MENSAJERIA}"
crear_ruta 'GET /api/v1/streaming/topicos/{nombre}'               "${INT_MENSAJERIA}"
crear_ruta 'DELETE /api/v1/streaming/topicos/{nombre}'            "${INT_MENSAJERIA}"
crear_ruta 'PATCH /api/v1/streaming/topicos/{nombre}/configuracion' "${INT_MENSAJERIA}"
crear_ruta 'POST /api/v1/streaming/topicos/{nombre}/particiones'  "${INT_MENSAJERIA}"

# ms-mensajeria (8085): grupos de consumidores, offsets y lag
crear_ruta 'GET /api/v1/streaming/grupos'                         "${INT_MENSAJERIA}"
crear_ruta 'GET /api/v1/streaming/grupos/{grupo}'                 "${INT_MENSAJERIA}"
crear_ruta 'DELETE /api/v1/streaming/grupos/{grupo}'              "${INT_MENSAJERIA}"

# ms-notificaciones (8084): el archivo de hechos que alimenta el tercer grupo
crear_ruta 'GET /api/v1/notificaciones/archivo'                   "${INT_NOTIFICACIONES}"
crear_ruta 'GET /api/v1/notificaciones/archivo/pedido/{numero}'   "${INT_NOTIFICACIONES}"

echo "==> 5/5 Resumen"
TOTAL="$(aws apigatewayv2 get-routes --region "${REGION}" --api-id "${API_ID}" \
  --query 'length(Items)' --output text)"
URL="$(aws apigatewayv2 get-api --region "${REGION}" --api-id "${API_ID}" \
  --query 'ApiEndpoint' --output text)"

cat <<RESUMEN

==========================================================
 Rutas de analitica y streaming agregadas
==========================================================
 ApiId     : ${API_ID}
 Endpoint  : ${URL}
 Rutas     : ${NUEVAS} nuevas (${TOTAL} en total, antes habia ${ANTES})
 Backend   : ${BACKEND_HOST} (8084, 8085 y 8086)

 Con auto-deploy en el stage \$default quedan publicadas al instante.

 Prueba rapida (debe responder 401, porque no lleva token):
   curl -i ${URL}/api/v1/analitica/resumen

RESUMEN
