#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Ejecuta este script con sudo: sudo bash $0"
  exit 1
fi

echo "[1/4] Instalando UFW y Fail2Ban..."
apt-get update -y
apt-get install -y --no-install-recommends ufw fail2ban

echo "[2/4] Configurando reglas de firewall (UFW)..."
ufw default deny incoming
ufw default allow outgoing
# 'limit' bloquea IPs que intenten más de 6 conexiones SSH en 30 segundos
ufw limit 22/tcp comment 'SSH con rate-limit'
ufw --force enable

echo "[3/4] Aplicando hardening a SSH (archivo drop-in)..."
cat <<'EOF' > /etc/ssh/sshd_config.d/99-homelab-hardening.conf
PermitRootLogin no
MaxAuthTries 3
X11Forwarding no
AllowTcpForwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
# Descomenta la siguiente línea SOLO después de copiar tu llave pública SSH (ssh-copy-id):
# PasswordAuthentication no
EOF

# Valida sintaxis antes de reiniciar SSH para evitar quedar fuera
sshd -t
systemctl restart ssh

echo "[4/4] Configurando y activando Fail2Ban para SSH..."
cat <<'EOF' > /etc/fail2ban/jail.local
[sshd]
enabled = true
port = ssh
maxretry = 5
bantime = 1h
findtime = 10m
EOF

systemctl enable --now fail2ban

echo "[OK] Hardening aplicado. Estado actual de UFW:"
ufw status verbose