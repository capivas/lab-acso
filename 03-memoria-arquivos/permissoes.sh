#!/usr/bin/env bash

set -uo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Execute com sudo"; exit 1; }
cd "$(dirname "$0")"
BASE=/tmp/lab_permissoes
R=../resultados/03_permissoes.txt
mkdir -p ../resultados

if [ "${1:-}" = "--limpar" ]; then
	rm -rf "$BASE"
	for u in a_lab b_lab c_lab; do userdel "$u" 2>/dev/null; done
	groupdel projeto_lab 2>/dev/null
	echo "Ambiente removido."; exit 0
fi

getent group projeto_lab >/dev/null || groupadd projeto_lab
for u in a_lab b_lab c_lab; do
	id "$u" &>/dev/null || useradd -M -s /bin/bash "$u"
done
usermod -aG projeto_lab a_lab
usermod -aG projeto_lab b_lab

rm -rf "$BASE"
mkdir -p "$BASE"/{publico,equipe,privado}
echo "conteudo publico" > "$BASE/publico/read.txt"
echo "relatorio da equipe" > "$BASE/equipe/relatorio.txt"
echo "senha=senha123" > "$BASE/privado/senha.txt"
printf '#!/bin/bash\necho "script executado por $(whoami)"\n' > "$BASE/equipe/run.sh"

chown -R a_lab:projeto_lab "$BASE"
chmod 755 "$BASE" "$BASE/publico"
chmod 644 "$BASE/publico/read.txt"
chmod 770 "$BASE/equipe"
chmod 660 "$BASE/equipe/relatorio.txt"
chmod 750 "$BASE/equipe/run.sh"
chmod 700 "$BASE/privado"
chmod 600 "$BASE/privado/senha.txt"

testar() {
	local u=$1 desc=$2 cmd=$3 esp=$4 res
	if su -s /bin/bash "$u" -c "$cmd" >/dev/null 2>&1; then res=PERMITIDO; else res=NEGADO; fi
	local ok="OK"; [ "$res" = "$esp" ] || ok="DIVERGENTE"
	printf "%-10s %-44s %-10s (esperado %-9s) %s\n" "$u" "$desc" "$res" "$esp" "$ok"
}

{
	echo "=== Permissoes: $(date) ==="
	echo "umask atual: $(umask)"
	id a_lab; id b_lab; id c_lab
	echo
	ls -lR "$BASE"
	echo
	stat -c '%A %a %U:%G %n' "$BASE"/*/* "$BASE"/*
	echo
	printf "%-10s %-44s %-10s\n" USUARIO TESTE RESULTADO

	echo "Usuario A - OWNER"
	testar a_lab "ler privado/senha.txt" "cat $BASE/privado/senha.txt" PERMITIDO
	testar a_lab "escrever privado/senha.txt" "echo a >> $BASE/privado/senha.txt" PERMITIDO
	testar a_lab "criar arquivo em privado/" "touch $BASE/privado/a.txt" PERMITIDO

	testar a_lab "ler equipe/relatorio.txt" "cat $BASE/equipe/relatorio.txt" PERMITIDO
	testar a_lab "escrever equipe/relatorio.txt" "echo a >> $BASE/equipe/relatorio.txt" PERMITIDO
	testar a_lab "criar arquivo em equipe/" "touch $BASE/equipe/a.txt" PERMITIDO
	testar a_lab "executar equipe/run.sh" "$BASE/equipe/run.sh" PERMITIDO

	testar a_lab "ler publico/read.txt" "cat $BASE/publico/read.txt" PERMITIDO
	testar a_lab "escrever publico/read.txt" "echo a >> $BASE/publico/read.txt" PERMITIDO
	testar a_lab "criar arquivo em publico/" "touch $BASE/publico/a.txt" PERMITIDO

	echo "Usuario B - GRUPO"
	testar b_lab "ler privado/senha.txt" "cat $BASE/privado/senha.txt" NEGADO
	testar b_lab "escrever privado/senha.txt" "echo b >> $BASE/privado/senha.txt" NEGADO
	testar b_lab "criar arquivo em privado/" "touch $BASE/privado/b.txt" NEGADO

	testar b_lab "ler equipe/relatorio.txt" "cat $BASE/equipe/relatorio.txt" PERMITIDO
	testar b_lab "escrever equipe/relatorio.txt" "echo b >> $BASE/equipe/relatorio.txt" PERMITIDO
	testar b_lab "criar arquivo em equipe/" "touch $BASE/equipe/b.txt" PERMITIDO
	testar b_lab "executar equipe/run.sh" "$BASE/equipe/run.sh" PERMITIDO

	testar b_lab "ler publico/read.txt" "cat $BASE/publico/read.txt" PERMITIDO
	testar b_lab "escrever publico/read.txt" "echo b >> $BASE/publico/read.txt" NEGADO
	testar b_lab "criar arquivo em publico/" "touch $BASE/publico/b.txt" NEGADO

	echo "Usuario C - OUTROS"
	testar c_lab "ler privado/senha.txt" "cat $BASE/privado/senha.txt" NEGADO
	testar c_lab "escrever privado/senha.txt" "echo c >> $BASE/privado/senha.txt" NEGADO
	testar c_lab "criar arquivo em privado/" "touch $BASE/privado/c.txt" NEGADO

	testar c_lab "ler equipe/relatorio.txt" "cat $BASE/equipe/relatorio.txt" NEGADO
	testar c_lab "escrever equipe/relatorio.txt" "echo c >> $BASE/equipe/relatorio.txt" NEGADO
	testar c_lab "criar arquivo em equipe/" "touch $BASE/equipe/c.txt" NEGADO
	testar c_lab "executar equipe/run.sh" "$BASE/equipe/run.sh" NEGADO

	testar c_lab "ler publico/read.txt" "cat $BASE/publico/read.txt" PERMITIDO
	testar c_lab "escrever publico/read.txt" "echo c >> $BASE/publico/read.txt" NEGADO
	testar c_lab "criar arquivo em publico/" "touch $BASE/publico/c.txt" NEGADO
	echo

	echo "=== Mensagem real de erro (c_lab lendo senha) ==="
	su -s /bin/bash c_lab -c "cat $BASE/privado/senha.txt" 2>&1
	echo

	echo "=== Alterando permissao: chmod o+r privado/senha.txt (diretorio ainda 700) ==="
	chmod o+r "$BASE/privado/senha.txt"
	testar c_lab "ler senha (arquivo o+r, dir 700)" "cat $BASE/privado/senha.txt" NEGADO
	echo "-> negado porque o diretorio pai nao concede 'x' (travessia) a outros."
	chmod o-r "$BASE/privado/senha.txt"
} 2>&1 | tee "$R"
echo "Log salvo em $R"
