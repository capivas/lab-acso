#!/usr/bin/env python3

import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

entrada, saida = sys.argv[1], sys.argv[2]
cab, linhas = None, []
with open(entrada) as f:
	for l in f:
		campos = l.split()
		if "swpd" in campos:
			cab = campos
		elif cab and campos and campos[0].isdigit():
			linhas.append(dict(zip(cab, campos)))

t = list(range(len(linhas)))
mb = lambda k: [int(x[k]) / 1024 for x in linhas]

fig, (a1, a2) = plt.subplots(2, 1, figsize=(10, 6), sharex=True)

a1.plot(t, mb("free"), label="RAM livre (free)")
a1.plot(t, mb("cache"), label="cache")
a1.plot(t, mb("swpd"), label="swap usada (swpd)")
a1.set_ylabel("MiB")
a1.legend()
a1.grid(alpha=.3)

a2.plot(t, [int(x["si"]) for x in linhas], label="swap in (si)")
a2.plot(t, [int(x["so"]) for x in linhas], label="swap out (so)")
a2.set_ylabel("KiB/s")
a2.set_xlabel("tempo (s)")
a2.legend()
a2.grid(alpha=.3)

fig.suptitle("Memória durante a carga controlada (vmstat)")
fig.tight_layout()
fig.savefig(saida, dpi=300)
print(f"Grafico salvo em {saida}")
