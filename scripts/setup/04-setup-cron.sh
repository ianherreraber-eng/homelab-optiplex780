#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Ejecuta este script con sudo: sudo bash $0"
  exit 1
fi

TARGET_USER="${SUDO_USER:-ian_herrera}"
USER_HOME="$(getent passwd "${TARGET_USER}" | cut -d: -f6)"

if [[ -z "${USER_HOME}" ]]; then
  echo "[ERROR] No se encontró el directorio home para el usuario '${TARGET_USER}'."
  exit 1
fi

REPO_DIR="${USER_HOME}/homelab-optiplex780"
SCRIPT_PATH="${REPO_DIR}/scripts/monitoring/healthcheck.py"
ENV_FILE="${REPO_DIR}/scripts/monitoring/.env"
LOG_DIR="${USER_HOME}/logs"
LOG_FILE="${LOG_DIR}/healthcheck.log"
CRON_FILE="/etc/cron.d/homelab-healthcheck"

echo "[1/4] Verificando que el script de monitoreo exista..."
if [[ ! -f "${SCRIPT_PATH}" ]]; then
  echo "[ERROR] No se encontró ${SCRIPT_PATH}. Clona el repo en ${REPO_DIR} primero."
  exit 1
fi
chmod +x "${SCRIPT_PATH}"

echo "[2/4] Creando carpeta de logs en ${LOG_DIR}..."
mkdir -p "${LOG_DIR}"
chown "${TARGET_USER}:${TARGET_USER}" "${LOG_DIR}"

echo "[3/4] Ajustando permisos del archivo .env (si existe)..."
if [[ -f "${ENV_FILE}" ]]; then
  chown "${TARGET_USER}:${TARGET_USER}" "${ENV_FILE}"
  chmod 600 "${ENV_FILE}"
else
  echo "[AVISO] Aún no existe ${ENV_FILE}. Créalo desde .env.example para activar alertas en Discord."
fi

echo "[4/4] Instalando tarea programada en ${CRON_FILE}..."
cat <<EOF > "${CRON_FILE}"
# Monitoreo automático del Home Lab OptiPlex 780
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin

# Ejecuta healthcheck cada 30 minutos cargando .env si existe
*/30 * * * * ${TARGET_USER} set -a; [ -f "${ENV_FILE}" ] && . "${ENV_FILE}"; set +a; /usr/bin/python3 "${SCRIPT_PATH}" >> "${LOG_FILE}" 2>&1

# Limpia el archivo de log cada domingo a medianoche
0 0 * * 0 ${TARGET_USER} /usr/bin/truncate -s 0 "${LOG_FILE}"
EOF

chmod 644 "${CRON_FILE}"
chown root:root "${CRON_FILE}"

echo "[OK] Cron configurado correctamente."
echo "     Logs disponibles en: ${LOG_FILE}"