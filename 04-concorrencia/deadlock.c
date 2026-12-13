#define _GNU_SOURCE
#include <errno.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static pthread_mutex_t A = PTHREAD_MUTEX_INITIALIZER;
static pthread_mutex_t B = PTHREAD_MUTEX_INITIALIZER;
static enum { DEADLOCK, PREVENCAO, RECUPERACAO } modo;

typedef struct {
	const char *nome;
	pthread_mutex_t *r1, *r2;
	const char *n1, *n2;
} Arg;

static void log_t(const char *who, const char *msg) {
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	printf("[%6.3f] %s: %s\n", ts.tv_sec % 1000 + ts.tv_nsec / 1e9, who, msg);
	fflush(stdout);
}

static struct timespec prazo_ms(long ms) {
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	t.tv_sec += ms / 1000;
	t.tv_nsec += (ms % 1000) * 1000000L;

	if (t.tv_nsec >= 1000000000L) {
		t.tv_sec++;
		t.tv_nsec -= 1000000000L;
	}

	return t;
}

static void *work(void *p) {
	Arg *a = p;
	char m[128];
	unsigned seed = (unsigned)time(NULL) ^ (unsigned)pthread_self();

	for (int tentativa = 1; ; tentativa++) {
		pthread_mutex_lock(a->r1);
		snprintf(m, sizeof m, "obteve %s (tentativa %d)", a->n1, tentativa);
		log_t(a->nome, m);
		usleep(200000);
		snprintf(m, sizeof m, "aguardando %s...", a->n2);
		log_t(a->nome, m);

		if (modo == RECUPERACAO) {
			struct timespec pz = prazo_ms(500);
			if (pthread_mutex_clocklock(a->r2, CLOCK_MONOTONIC, &pz) == ETIMEDOUT) {
				snprintf(m, sizeof m, "TIMEOUT em %s -> libera %s e recua", a->n2, a->n1);
				log_t(a->nome, m);
				pthread_mutex_unlock(a->r1);
				usleep(100000 + rand_r(&seed) % 400000);
				continue;
			}
		} else {
			pthread_mutex_lock(a->r2);
		}

		snprintf(m, sizeof m, "obteve %s -> secao critica com A e B", a->n2);
		log_t(a->nome, m);
		usleep(100000);
		pthread_mutex_unlock(a->r2);
		pthread_mutex_unlock(a->r1);
		log_t(a->nome, "liberou ambos e terminou");
		return NULL;
	}
}

int main(int argc, char **argv) {
	if (argc < 2) {
		fprintf(stderr, "uso: %s deadlock|prevencao|recuperacao [limite_s]\n", argv[0]);
		return 1;
	}

	if (!strcmp(argv[1], "deadlock")) modo = DEADLOCK;
	else if (!strcmp(argv[1], "prevencao")) modo = PREVENCAO;
	else if (!strcmp(argv[1], "recuperacao")) modo = RECUPERACAO;
	else {
		fprintf(stderr, "modo invalido\n");
		return 1;
	}

	int limite = argc > 2 ? atoi(argv[2]) : 3;

	Arg t1 = { "T1", &A, &B, "A", "B" };
	Arg t2 = (modo == PREVENCAO) ? (Arg){ "T2", &A, &B, "A", "B" } : (Arg){ "T2", &B, &A, "B", "A" };

	printf("Modo: %s | limite de tempo: %d s\n", argv[1], limite);
	pthread_t h1, h2;
	pthread_create(&h1, NULL, work, &t1);
	pthread_create(&h2, NULL, work, &t2);

	struct timespec fim;
	clock_gettime(CLOCK_MONOTONIC, &fim);
	fim.tv_sec += limite;

	int r1 = pthread_clockjoin_np(h1, NULL, CLOCK_MONOTONIC, &fim);
	int r2 = pthread_clockjoin_np(h2, NULL, CLOCK_MONOTONIC, &fim);

	if (r1 == ETIMEDOUT || r2 == ETIMEDOUT) {
		printf(">>> TEMPO LIMITE ESGOTADO: threads nao terminaram em %d segundos (provavel deadlock). Encerrando o processo.\n", limite);
		return 3;
	}

	printf(">>> Concluido sem deadlock.\n");
	return 0;
}
