#!/usr/bin/env bash

set -uo pipefail
cd "$(dirname "$0")"
R=../resultados/05_vm.txt
mkdir -p ../resultados

{
	echo "=== VM: $(date) ==="
	echo "--- Sistema ---"
	hostnamectl 2>/dev/null || uname -a
	echo

	echo "--- Kernel ---"
	uname -r
	echo

	echo "--- Tipo de virtualizacao (systemd-detect-virt) ---"
	systemd-detect-virt 2>/dev/null || echo "nao detectado"
	echo

	echo "--- Flag 'hypervisor' na CPU ---"
	grep -m1 -o hypervisor /proc/cpuinfo || echo "ausente (maquina fisica)"
	echo

	echo "--- CPU (lscpu) ---"
	lscpu | grep -E '^(Architecture|CPU\(s\)|Model name|Thread|Core|Socket|Hypervisor vendor|Virtualization)'
	echo

	echo "--- RAM ---"
	free -h
	echo

	echo "--- Swap ---"
	swapon --show
	echo

	echo "--- Discos ---"
	lsblk -o NAME,SIZE,TYPE,MOUNTPOINT
	echo

	df -h -x tmpfs -x devtmpfs
	if [ "$(id -u)" -eq 0 ]; then
		echo
		echo "--- DMI (fabricante/produto informado pelo hipervisor) ---"
		dmidecode -s system-manufacturer
		dmidecode -s system-product-name
		echo
		echo "--- Log do kernel desde o boot (journalctl -k -b) ---"
		journalctl -k -b | grep -i -m5 -E "hypervisor|qemu"
	fi

	if command -v docker >/dev/null; then
		echo
		echo "=== Conteiner x VM: o conteiner usa o mesmo kernel do hospedeiro ==="
		echo "kernel da VM: $(uname -r)"
		echo "kernel do conteiner: $(docker run --rm alpine uname -r)"
		echo "PID 1 no conteiner: $(docker run --rm alpine ps -o pid,comm | sed -n 2p)"
	fi
} 2>&1 | tee "$R"
echo "Log salvo em $R"
