# Arquitectura del Home Lab (Dell OptiPlex 780)

## 1. Hardware y Sistema Operativo
* **Equipo:** Dell OptiPlex 780
* **Memoria RAM:** 3 GB
* **SO Base:** Lubuntu (convertido a modo servidor *headless* mediante `multi-user.target` para liberar ~400–600 MB de RAM del entorno gráfico LXQt).

## 2. Topología de Red y Acceso
* **IP Local Estática:** `192.168.1.17` (asignada vía reserva DHCP en módem ZTE).
* **Acceso Remoto:** SSH (`22/tcp`) con usuario dedicado (`ian_herrera`), *rate-limiting* en UFW y protección contra fuerza bruta con Fail2Ban.

## 3. Presupuesto de Memoria RAM (3 GB)

| Componente | Límite / Estimado | Propósito |
| :--- | :--- | :--- |
| Lubuntu Headless (SO + SSH + UFW + Fail2Ban) | ~200–300 MB | Sistema base sin entorno gráfico |
| Docker Engine + containerd | ~150 MB | Motor de contenedores |
| `uptime-kuma` | máx. 256 MB | Monitoreo de disponibilidad de servicios |
| `dozzle` | máx. 64 MB | Visor web de logs de contenedores en tiempo real |
| `nginx:alpine` | máx. 64 MB | Servidor web / proxy base |
| **Margen libre (caché y picos)** | **~2.0 GB** | Estabilidad y margen para futuros laboratorios |

## 4. Seguridad y Automatización
* **Hardening:** `PermitRootLogin no`, `MaxAuthTries 3`, `X11Forwarding no` y rotación de logs en `/etc/docker/daemon.json` (`10m` x 3 archivos).
* **Monitoreo:** `scripts/monitoring/healthcheck.py` (librería estándar de Python, sin dependencias externas) listo para ejecutarse con Cron.
* **CI:** GitHub Actions valida sintaxis de Bash (`ShellCheck` + `bash -n`), Python (`py_compile`) y `docker-compose.yml` en cada `push`.