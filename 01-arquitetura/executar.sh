#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "$0")"

RARS_VER="1.6"
RARS_JAR="ferramentas/rars1_6.jar"
RARS_URL="https://github.com/TheThirdOne/rars/releases/download/v${RARS_VER}/rars1_6.jar"
OUT="../resultados"
mkdir -p ferramentas "$OUT"

command -v java >/dev/null || { echo "Instale o Java: sudo apt install default-jre-headless"; exit 1; }
[ -f "$RARS_JAR" ] || curl -L -o "$RARS_JAR" "$RARS_URL"
echo "780f730eb457b1ba609e968accc2c8b77d8f92c3d9dbf30cc7fdb3cfb14e8c24  ferramentas/rars1_6.jar" | sha256sum -c - || exit 1

{
	echo "=== Ambiente ==="
	date
	uname -m
	java -version 2>&1 | head -1
	echo "RARS ${RARS_VER} sha256: $(sha256sum "$RARS_JAR" | cut -d' ' -f1)"
	echo
	echo "=== Execucao (saida do programa, registradores e memoria) ==="
	java -jar "$RARS_JAR" nc me ic t0 t1 t2 t3 t4 t5 t6 a0 0x10010000-0x10010018 enderecamento.asm 2>&1
} | tee "$OUT/01_rars_execucao.txt"

java -jar "$RARS_JAR" nc a dump .text HexText "$OUT/01_codigo_maquina.txt" enderecamento.asm
echo
echo "=== Codigo de maquina (.text) ==="
cat "$OUT/01_codigo_maquina.txt"
