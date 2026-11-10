#!/usr/bin/env bash
# Compila GLOTON.BAS con QB64-PE y arma dist/gloton-linux-x86_64.tar.gz (ejecutable + LEEME + licencias).
# Uso: ./empaquetar.sh        (necesita el atajo qb64 → ~/Programas/qb64pe)
set -euo pipefail
cd "$(dirname "$0")"
qb64 GLOTON.BAS
D=dist/gloton
rm -rf dist && mkdir -p "$D"
cp GLOTON LEEME.txt "$D/"
cp -r licencias-qb64pe "$D/licencias"
tar -C dist -czf dist/gloton-linux-x86_64.tar.gz gloton
rm -rf "$D"
ls -la dist
