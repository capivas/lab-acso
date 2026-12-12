#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "$0")"
OUT="../resultados/02_processos.txt"
mkdir -p ../resultados
make -s -C .. bin/threads_demo

{
	echo "=== Data: $(date) | Kernel: $(uname -r) | CPUs: $(nproc) ==="
	echo
	echo "=== Top 10 processos do sistema por CPU ==="
	ps -eo pid,ppid,user,stat,%cpu,%mem,nlwp,comm --sort=-%cpu | head -11
	echo
	echo "=== Iniciando threads_demo (3 threads CPU + 1 dormindo) ==="
} | tee "$OUT"

../bin/threads_demo 10 | tee -a "$OUT" &
sleep 3
PID=$(pgrep -n threads_demo)

{
	echo
	echo "=== Processo $PID: threads (ps -L) ==="
	ps -L -o pid,tid,stat,%cpu,time,psr,comm -p "$PID"
	echo
	echo "=== /proc/$PID/status (campos principais) ==="
	grep -E '^(Name|State|Pid|PPid|Threads|VmRSS|voluntary_ctxt|nonvoluntary_ctxt)' /proc/$PID/status
	echo
	echo "=== Threads em /proc/$PID/task ==="
	for t in /proc/$PID/task/*; do
		printf "TID %-8s estado: %s\n" "$(basename "$t")" "$(awk '/^State/{print $2,$3}' "$t/status")"
	done
	echo
	echo "=== top -H (uma amostra, por thread) ==="
	top -b -n 1 -H -p "$PID" | tail -n +7
} | tee -a "$OUT"

wait
echo "Log salvo em $OUT"
