#!/usr/bin/env bash

set -uo pipefail
cd "$(dirname "$0")"
R=resultados
mkdir -p "$R"

etapa() {
	echo;
	echo "##### $* #####"
}

rnm() {
	for f in 03_memoria.txt 03_vmstat.log 03_carga.txt 03_memoria.png; do
		[ -f "$R/$f" ] && mv "$R/$f" "$R/${f/03_/$1}"
	done
}

sudo -v || { echo "Precisa de sudo para as etapas 3 e 5"; exit 1;  }
make

etapa "1. Assembly RISC-V (RARS)"
bash 01-arquitetura/executar.sh

etapa "2a. Processos e Threads"
bash 02-processos/coleta_processos.sh

etapa "2b. Escalonamento (FCFS, SJF, RR q=3)"
python3 02-processos/escalonamento.py 02-processos/processos.csv --quantum 3 --saida "$R" | tee "$R/02_escalonamento.txt"
for q in 1 2 3 4 5 9; do
	python3 02-processos/escalonamento.py 02-processos/processos.csv --quantum "$q" --saida /tmp/rr | grep "Round Robin" | tail -1
done | tee "$R/02_rr_quantum.txt"

etapa "3a. Memoria: carga de 400MB (cabe na RAM)"
bash 03-memoria-arquivos/monitorar_memoria.sh 400 && rnm 03a_

etapa "3b. Memoria: carga de 900MB (usa swap)"
bash 03-memoria-arquivos/monitorar_memoria.sh 900 && rnm 03b_

etapa "3c. Memoria: 1200MB sem swap (OOM killer)"
f_swapon() { sudo swapon -a; }
trap f_swapon EXIT
trap 'exit 130' INT TERM
sudo swapoff -a
(
	echo "=== Teste OOM (sem swap): $(date) ==="
	free -m
	echo "vm.overcommit_memory=$(cat /proc/sys/vm/overcommit_memory) | vm.overcommit_ratio=$(cat /proc/sys/vm/overcommit_ratio)"
	grep -E "^(MemTotal|CommitLimit|Committed_AS):" /proc/meminfo
	echo "THP: $(cat /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null || echo indisponivel)"
	echo "MGLRU (lru_gen): $(cat /sys/kernel/mm/lru_gen/enabled 2>/dev/null || echo indisponivel)"
	./bin/carga_memoria 1200 100 5
	echo "codigo de saida: $?"
) > "$R/03c_oom.txt" 2>&1
sudo dmesg | grep -iE "out of memory|oom-kill" | tail -2 >> "$R/03c_oom.txt"
sudo swapon -a
trap - EXIT INT TERM
cat "$R/03c_oom.txt"

etapa "3d. Permissoes"
sudo bash 03-memoria-arquivos/permissoes.sh
sudo bash 03-memoria-arquivos/permissoes.sh --limpar

etapa "4. Concorrencia e Deadlock"
bash 04-concorrencia/executar.sh

etapa "5. Virtualizacao"
sudo bash 05-virtualizacao/info_vm.sh

etapa "Versoes das ferramentas"
bash versoes.sh

echo
echo "Concluido. Resultados em $R/"
