#!/usr/bin/env bash
set -euo pipefail

# Verifica ejecución como root
if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Ejecuta este script con sudo: sudo bash $0"
  exit 1
fi

echo "[1/4] Actualizando índices e instalando paquetes base..."
apt-get update -y
apt-get install -y --no-install-recommends \
  openssh-server \
  curl \
  git \
  htop \
  ca-certificates \
  gnupg

echo "[2/4] Habilitando servicio SSH..."
systemctl enable --now ssh

echo "[3/4] Desactivando entorno gráfico (LXQt) para modo headless..."
systemctl set-default multi-user.target

echo "[4/4] Optimizando uso de memoria swap (vm.swappiness=10)..."
cat <<'EOF' > /etc/sysctl.d/99-homelab-memory.conf
vm.swappiness=10
EOF
sysctl --system > /dev/null

echo "[OK] Configuración headless completada."
echo "     Reinicia con 'sudo reboot' para aplicar el modo sin interfaz gráfica."