#!/usr/bin/env bash

set -uo pipefail
cd "$(dirname "$0")"
R=../resultados
mkdir -p "$R"
make -s -C .. bin/contador bin/deadlock

{
	echo "=== Condicao de corrida: $(date) | CPUs: $(nproc) ==="
	for modo in sem_sync mutex semaforo; do
		for i in 1 2 3 4 5; do ../bin/contador "$modo" 4 1000000; done
		echo
	done
} | tee "$R/04_corrida.txt"

{
	echo "=== Deadlock: $(date) ==="
	for modo in deadlock prevencao recuperacao; do
		echo "### $modo ###"
		timeout 10 ../bin/deadlock "$modo" 5
		echo "codigo de saida: $? [0 = ok, 3 = tempo limite esgotado (provavel deadlock), 124 = morto pelo timeout]"
		echo
	done
} | tee "$R/04_deadlock.txt"
