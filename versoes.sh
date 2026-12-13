#!/usr/bin/env bash

set -uo pipefail
cd "$(dirname "$0")"
mkdir -p resultados
JAR=01-arquitetura/ferramentas/rars1_6.jar

{
	echo "=== Versoes das ferramentas: $(date) ==="
	echo "SO: $(grep PRETTY_NAME /etc/os-release | cut -d'"' -f2)"
	echo "Kernel: $(uname -r)"
	echo "GCC: $(gcc --version | head -1)"
	echo "Padrao C: $(echo | gcc -dM -E -x c - | grep __STDC_VERSION__)"
	echo "glibc: $(ldd --version | head -1)"
	echo "Make: $(make --version | head -1)"
	echo "Bash: $(bash --version | head -1)"
	echo "Python: $(python3 --version)"
	echo "matplotlib: $(python3 -c 'import matplotlib; print(matplotlib.__version__)')"
	echo "Java: $(java -version 2>&1 | head -1)"
	if [ -f "$JAR" ]; then
		echo "RARS: 1.6 (sha256 $(sha256sum "$JAR" | cut -d' ' -f1))"
	else
		echo "RARS: nao baixado (rode 01-arquitetura/executar.sh)"
	fi
	echo "procps: $(ps --version)"
	echo "util-linux: $(lscpu --version)"
	echo "Git: $(git --version)"
} | tee resultados/00_versoes.txt
