# Home Lab — Dell OptiPlex 780 (IaC & Hardening)

![CI - Validate Home Lab IaC](https://github.com/ianherreraber-eng/homelab-optiplex780/actions/workflows/ci-validate.yml/badge.svg)

Infraestructura como código (IaC), scripts de hardening y stack de contenedores ligero diseñado para reutilizar una **Dell OptiPlex 780 con 3 GB de RAM** como servidor *headless* de laboratorio en red local.

## Estructura del Repositorio

```text
homelab-optiplex780/
├── .github/workflows/ci-validate.yml   # Pipeline CI (ShellCheck, Python, Docker Compose)
├── docker/
│   ├── docker-compose.yml              # Stack ligero con límites de RAM (Uptime Kuma, Dozzle, Nginx)
│   └── .env.example                    # Plantilla de variables de entorno
├── docs/
│   └── architecture.md                 # Topología de red y presupuesto de RAM
└── scripts/
    ├── setup/
    │   ├── 01-headless-lubuntu.sh      # Modo servidor sin GUI + ajuste de swappiness
    │   ├── 02-hardening-ssh-ufw.sh     # Hardening SSH, firewall UFW y Fail2Ban
    │   └── 03-install-docker.sh        # Docker Engine + Compose + rotación de logs
    └── monitoring/
        └── healthcheck.py              # Auditoría ligera de RAM, disco, carga y servicios