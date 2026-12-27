#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Ejecuta este script con sudo: sudo bash $0"
  exit 1
fi

TARGET_USER="${SUDO_USER:-ian_herrera}"

echo "[1/5] Instalando dependencias previas..."
apt-get update -y
apt-get install -y --no-install-recommends ca-certificates curl gnupg

echo "[2/5] Agregando llave GPG y repositorio oficial de Docker..."
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

ARCH="$(dpkg --print-architecture)"
CODENAME="$(awk -F= '/^VERSION_CODENAME=/{print $2}' /etc/os-release | tr -d '"')"

echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${CODENAME} stable" \
  > /etc/apt/sources.list.d/docker.list

echo "[3/5] Instalando Docker Engine y Docker Compose..."
apt-get update -y
apt-get install -y --no-install-recommends \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-compose-plugin

echo "[4/5] Configurando rotación de logs de Docker (daemon.json)..."
cat <<'EOF' > /etc/docker/daemon.json
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "10m",
    "max-file": "3"
  }
}
EOF

echo "[5/5] Habilitando Docker y agregando usuario '${TARGET_USER}' al grupo docker..."
if id "${TARGET_USER}" &>/dev/null; then
  usermod -aG docker "${TARGET_USER}"
fi

systemctl enable --now docker
systemctl restart docker

echo "[OK] Docker instalado. Cierra sesión y vuelve a entrar por SSH para usar 'docker' sin sudo."