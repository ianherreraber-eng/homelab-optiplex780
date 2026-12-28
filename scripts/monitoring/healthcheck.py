#!/usr/bin/env python3
"""Script ligero de monitoreo (RAM, disco, carga y servicios) con alertas a Discord."""

from datetime import datetime, timezone
import json
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request

# Umbrales de alerta (%)
RAM_THRESHOLD = 85.0
DISK_THRESHOLD = 85.0
SERVICES = ["ssh", "ufw", "fail2ban", "docker"]


def get_ram_usage() -> tuple[float, int, int]:
    """Lee /proc/meminfo para calcular RAM usada sin dependencias externas."""
    meminfo = {}
    try:
        with open("/proc/meminfo", encoding="utf-8") as f:
            for line in f:
                key, value = line.split(":", 1)
                meminfo[key.strip()] = int(value.strip().split()[0])
    except FileNotFoundError:
        return 0.0, 0, 0

    total_kb = meminfo.get("MemTotal", 0)
    avail_kb = meminfo.get("MemAvailable", 0)
    if total_kb == 0:
        return 0.0, 0, 0

    used_kb = total_kb - avail_kb
    percent = (used_kb / total_kb) * 100
    return percent, used_kb // 1024, total_kb // 1024


def get_disk_usage(path: str = "/") -> tuple[float, float, float]:
    """Obtiene uso de disco en GB."""
    usage = shutil.disk_usage(path)
    total_gb = usage.total / (1024**3)
    used_gb = usage.used / (1024**3)
    percent = (usage.used / usage.total) * 100
    return percent, used_gb, total_gb


def check_service(service: str) -> str:
    """Verifica el estado de un servicio con systemctl."""
    try:
        result = subprocess.run(
            ["systemctl", "is-active", service],
            capture_output=True,
            text=True,
            check=False,
        )
        return result.stdout.strip() or "inactive"
    except FileNotFoundError:
        return "no-systemd"


def send_discord_alert(title: str, description: str, color: int = 0xE74C3C) -> bool:
    """Envía un embed a Discord usando la variable de entorno DISCORD_WEBHOOK_URL."""
    webhook_url = os.environ.get("DISCORD_WEBHOOK_URL", "").strip()
    if not webhook_url:
        print("[INFO] DISCORD_WEBHOOK_URL no configurada; omitiendo envío a Discord.")
        return False

    payload = {
        "username": "OptiPlex 780 Monitor",
        "embeds": [
            {
                "title": title,
                "description": description,
                "color": color,
                "timestamp": datetime.now(timezone.utc).isoformat(),
            }
        ],
    }

    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        webhook_url,
        data=data,
        headers={
            "Content-Type": "application/json",
            "User-Agent": "OptiPlex780-Healthcheck/1.0",
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(req, timeout=10) as response:
            return 200 <= response.status < 300
    except urllib.error.URLError as err:
        print(f"[ERROR] No se pudo enviar alerta a Discord: {err}")
        return False


def main() -> int:
    test_mode = "--test" in sys.argv
    timestamp = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")
    alerts = []

    ram_pct, ram_used_mb, ram_total_mb = get_ram_usage()
    disk_pct, disk_used_gb, disk_total_gb = get_disk_usage("/")
    load_1m = os.getloadavg()[0] if hasattr(os, "getloadavg") else 0.0

    print(f"=== Healthcheck OptiPlex 780 | {timestamp} ===")
    print(f"RAM  : {ram_used_mb} MB / {ram_total_mb} MB ({ram_pct:.1f}%)")
    print(f"Disco: {disk_used_gb:.1f} GB / {disk_total_gb:.1f} GB ({disk_pct:.1f}%)")
    print(f"Carga: {load_1m:.2f} (1m)")

    if ram_pct >= RAM_THRESHOLD:
        alerts.append(f"RAM al **{ram_pct:.1f}%** (umbral {RAM_THRESHOLD}%)")
    if disk_pct >= DISK_THRESHOLD:
        alerts.append(f"Disco al **{disk_pct:.1f}%** (umbral {DISK_THRESHOLD}%)")

    print("Servicios:")
    for svc in SERVICES:
        status = check_service(svc)
        print(f"  - {svc}: {status}")
        if status not in ("active", "no-systemd"):
            alerts.append(f"Servicio `{svc}` en estado **{status}**")

    if test_mode:
        summary = (
            f"**RAM:** {ram_used_mb} MB / {ram_total_mb} MB ({ram_pct:.1f}%)\n"
            f"**Disco:** {disk_used_gb:.1f} GB / {disk_total_gb:.1f} GB ({disk_pct:.1f}%)\n"
            f"**Carga:** {load_1m:.2f}"
        )
        sent = send_discord_alert(
            "Prueba de monitoreo — OptiPlex 780",
            summary,
            color=0x2ECC71,
        )
        print("[OK] Alerta de prueba enviada a Discord." if sent else "[WARN] No se envió la prueba.")
        return 0

    if alerts:
        print("\n--- RESUMEN DE ALERTAS ---")
        for alert in alerts:
            print(f"- {alert}")

        body = "\n".join(f"- {a}" for a in alerts)
        send_discord_alert("Alerta en Home Lab (OptiPlex 780)", body, color=0xE74C3C)
        return 1

    print("\n[OK] Todos los indicadores dentro de rango.")
    return 0


if __name__ == "__main__":
    sys.exit(main())