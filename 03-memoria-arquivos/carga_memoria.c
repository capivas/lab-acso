#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <unistd.h>

static void faltas(const char *rotulo) {
	struct rusage r;
	getrusage(RUSAGE_SELF, &r);
	printf("[%s] page faults: menores=%ld maiores=%ld | RSS max=%ld MB\n", rotulo, r.ru_minflt, r.ru_majflt, r.ru_maxrss / 1024);
	fflush(stdout);
}

int main(int argc, char **argv) {
	if (argc < 2) {
		fprintf(stderr, "uso: %s TOTAL_MB [PASSO_MB] [ESPERA_S]\n", argv[0]);
		return 1;
	}

	long total = atol(argv[1]);
	long passo = argc > 2 ? atol(argv[2]) : 100;
	int espera = argc > 3 ? atoi(argv[3]) : 10;
	long pagina = sysconf(_SC_PAGESIZE);
	long nblocos = (total + passo - 1) / passo;
	char **blocos = calloc(nblocos, sizeof(char *));

	printf("PID=%d | tamanho da pagina=%ld bytes | alvo=%ld MB\n", getpid(), pagina, total);
	faltas("inicio");

	for (long i = 0; i < nblocos; i++) {
		size_t bytes = (size_t)passo * 1024 * 1024;
		blocos[i] = malloc(bytes);
		if (!blocos[i]) {
			perror("malloc");
			break;
		}

		for (size_t off = 0; off < bytes; off += pagina) blocos[i][off] = 1;
		printf("alocados %ld MB\n", (i + 1) * passo);
		fflush(stdout);
		usleep(300000);
	}

	faltas("apos alocar");
	printf("mantendo memoria por %d s...\n", espera);
	fflush(stdout);
	sleep(espera);

	for (long i = 0; i < nblocos; i++) free(blocos[i]);
	free(blocos);
	faltas("apos liberar");
	return 0;
}
