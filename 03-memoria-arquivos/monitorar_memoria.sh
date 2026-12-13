#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "$0")"
R=../resultados
mkdir -p "$R"
make -s -C .. bin/carga_memoria

DISP_MB=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)
MB=${1:-$((DISP_MB * 60 / 100))}

foto() {
	echo "--- $1 ($(date +%T)) ---"
	free -m
	echo
	grep -E '^(MemTotal|MemFree|MemAvailable|Cached|SwapTotal|SwapFree|Committed_AS|CommitLimit|VmallocTotal|PageTables)' /proc/meminfo
	echo
	vmstat -s | grep -Ei 'paged|swapped|pages'
	echo
}

{
	echo "=== Memoria: $(date) | PAGESIZE=$(getconf PAGESIZE) bytes | carga=${MB} MB ==="
	echo "=== SWAP configurada ==="
	swapon --show || echo "(sem swap)"
	echo "vm.swappiness=$(cat /proc/sys/vm/swappiness)"
	echo
	foto "ANTES"
} | tee "$R/03_memoria.txt"

vmstat -t 1 > "$R/03_vmstat.log" &
VMSTAT=$!
sleep 3

: > "$R/03_carga.txt"
../bin/carga_memoria "$MB" 100 10 | tee "$R/03_carga.txt" &
CARGA=$!

until grep -q mantendo "$R/03_carga.txt" 2>/dev/null; do sleep .5; done
sleep 1
foto "DURANTE" | tee -a "$R/03_memoria.txt"
echo "--- Mapa de memoria do processo de carga (pmap) ---" | tee -a "$R/03_memoria.txt"
pmap -x "$(pgrep -n carga_memoria)" | tail -4 | tee -a "$R/03_memoria.txt"
wait "$CARGA"
sleep 3
foto "DEPOIS" | tee -a "$R/03_memoria.txt"
kill "$VMSTAT"

python3 grafico_memoria.py "$R/03_vmstat.log" "$R/03_memoria.png" || true
echo "Logs em $R/03_*"
