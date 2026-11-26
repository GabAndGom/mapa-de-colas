#!/usr/bin/env bash
# Corre un script R con la memoria limitada para no colgar la compu (7,5 GB de RAM).
# Uso (desde prototipo/):  ./correr.sh guanay R/03_colas.R
set -euo pipefail
zona="$1"; script="$2"
exec systemd-run --user --scope --collect -p MemoryMax=2500M -p MemorySwapMax=1500M \
  --setenv=ZONA="$zona" nice -n 10 env ZONA="$zona" Rscript "$script"
