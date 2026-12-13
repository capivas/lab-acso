#!/usr/bin/env python3

import argparse
import csv
import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from collections import deque

def ler_processos(caminho):
	with open(caminho, newline="") as f:
		return [{
			"nome": r["processo"],
			"chegada": int(r["chegada"]),
			"duracao": int(r["duracao"])
		} for r in csv.DictReader(f)]

def fcfs(procs):
	t, gantt = 0, []
	for p in sorted(procs, key=lambda p: (p["chegada"], p["nome"])):
		if t < p["chegada"]:
			gantt.append(("ocioso", t, p["chegada"]))
			t = p["chegada"]
		gantt.append((p["nome"], t, t + p["duracao"]))
		t += p["duracao"]
	return gantt

def sjf(procs):
	pendentes, t, gantt = list(procs), 0, []
	while pendentes:
		prontos = [p for p in pendentes if p["chegada"] <= t]
		if not prontos:
			prox = min(p["chegada"] for p in pendentes)
			gantt.append(("ocioso", t, prox))
			t = prox
			continue
		p = min(prontos, key=lambda p: (p["duracao"], p["chegada"], p["nome"]))
		gantt.append((p["nome"], t, t + p["duracao"]))
		t += p["duracao"]
		pendentes.remove(p)
	return gantt

def round_robin(procs, quantum):
	chegadas = sorted(procs, key=lambda p: (p["chegada"], p["nome"]))
	restante = { p["nome"]: p["duracao"] for p in procs }
	fila, t, i, gantt = deque(), 0, 0, []

	def admitir(ate):
		nonlocal i
		while i < len(chegadas) and chegadas[i]["chegada"] <= ate:
			fila.append(chegadas[i]["nome"])
			i += 1

	admitir(t)
	while fila or i < len(chegadas):
		if not fila:
			gantt.append(("ocioso", t, chegadas[i]["chegada"]))
			t = chegadas[i]["chegada"]
			admitir(t)
			continue
		nome = fila.popleft()
		fatia = min(quantum, restante[nome])
		gantt.append((nome, t, t + fatia))
		t += fatia
		restante[nome] -= fatia
		admitir(t)
		if restante[nome] > 0:
			fila.append(nome)
	return gantt

def metricas(procs, gantt):
	termino = {}
	for nome, _, fim in gantt:
		if nome != "ocioso":
			termino[nome] = fim
	linhas = []
	for p in procs:
		ret = termino[p["nome"]] - p["chegada"]
		linhas.append({
			"processo": p["nome"],
			"chegada": p["chegada"],
			"duracao": p["duracao"],
			"termino": termino[p["nome"]],
			"retorno": ret,
			"espera": ret - p["duracao"]
		})
	return linhas

def gantt_texto(gantt):
	barra, eixo = "|", "0"
	for nome, ini, fim in gantt:
		largura = max(len(nome) + 2, (fim - ini) * 2)
		barra += nome.center(largura) + "|"
		eixo += str(fim).rjust(largura + 1)
	return barra + "\n" + eixo

def gantt_png(resultados, caminho):
	cores = {
		"P1": "#4C72B0",
		"P2": "#DD8452",
		"P3": "#55A868",
		"P4": "#C44E52",
		"P5": "#8172B3",
		"ocioso": "#DDD"
	}

	fig, eixos = plt.subplots(len(resultados), 1, figsize=(11, 1.6 * len(resultados)), sharex=True)
	for ax, (titulo, gantt) in zip(eixos, resultados):
		for nome, ini, fim in gantt:
			ax.barh(0, fim - ini, left=ini, color=cores.get(nome, "#999"), edgecolor="black")
			ax.text((ini + fim) / 2, 0, nome, ha="center", va="center", fontsize=10)
		ax.set_yticks([])
		ax.set_title(titulo, loc="left", fontsize=10)
	fim_total = max(g[-1][2] for _, g in resultados)
	eixos[-1].set_xticks(range(0, fim_total + 1, 2))
	eixos[-1].set_xlabel("tempo (unidades)")
	fig.tight_layout()
	fig.savefig(caminho, dpi=300)
	print(f"Diagrama salvo em {caminho}")

def main():
	ap = argparse.ArgumentParser()
	ap.add_argument("csv")
	ap.add_argument("--quantum", type=int, default=3)
	ap.add_argument("--saida", default="../resultados")
	a = ap.parse_args()
	os.makedirs(a.saida, exist_ok=True)

	procs = ler_processos(a.csv)
	algoritmos = [
		("FCFS", fcfs(procs)),
		("SJF nao preemptivo", sjf(procs)),
		(f"Round Robin (q={a.quantum})", round_robin(procs, a.quantum))
	]

	resumo = []
	with open(os.path.join(a.saida, "02_escalonamento_metricas.csv"), "w", newline="") as f:
		w = csv.writer(f)
		w.writerow(["algoritmo", "processo", "chegada", "duracao", "termino", "retorno", "espera"])
		for titulo, gantt in algoritmos:
			m = metricas(procs, gantt)
			print(f"\n=== {titulo} ===")
			print(gantt_texto(gantt))
			print(f"{'Proc':<5}{'Cheg':>6}{'Dur':>6}{'Term':>6}{'Retorno':>9}{'Espera':>8}")
			for l in m:
				print(f"{l['processo']:<5}{l['chegada']:>6}{l['duracao']:>6}"
					f"{l['termino']:>6}{l['retorno']:>9}{l['espera']:>8}")
				w.writerow([titulo] + list(l.values()))

			me = sum(l["espera"] for l in m) / len(m)
			mr = sum(l["retorno"] for l in m) / len(m)
			print(f"Espera media = {me:.2f} | Retorno medio = {mr:.2f}")
			resumo.append((titulo, me, mr))

	print("\n=== Comparacao ===")
	for titulo, me, mr in resumo:
		print(f"{titulo:<24} espera media {me:6.2f} | retorno medio {mr:6.2f}")
	gantt_png(algoritmos, os.path.join(a.saida, "02_gantt.png"))

if __name__ == "__main__":
	main()
