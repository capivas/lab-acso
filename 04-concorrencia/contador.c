#include <pthread.h>
#include <semaphore.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static volatile long contador = 0;
static long iteracoes;
static int modo;
static pthread_mutex_t trava = PTHREAD_MUTEX_INITIALIZER;
static sem_t sem;

static void *trabalho(void *arg) {
	(void)arg;
	for (long i = 0; i < iteracoes; i++) {
		if (modo == 1) pthread_mutex_lock(&trava);
		if (modo == 2) sem_wait(&sem);

		long tmp = contador;
		tmp = tmp + 1;
		contador = tmp;

		if (modo == 1) pthread_mutex_unlock(&trava);
		if (modo == 2) sem_post(&sem);
	}

	return NULL;
}

int main(int argc, char **argv) {
	if (argc < 2) {
		fprintf(stderr, "uso: %s sem_sync|mutex|semaforo [threads] [iteracoes]\n", argv[0]);
		return 1;
	}

	if (!strcmp(argv[1], "sem_sync")) modo = 0;
	else if (!strcmp(argv[1], "mutex")) modo = 1;
	else if (!strcmp(argv[1], "semaforo")) modo = 2;
	else {
		fprintf(stderr, "modo invalido\n");
		return 1;
	}

	int n = argc > 2 ? atoi(argv[2]) : 4;
	iteracoes = argc > 3 ? atol(argv[3]) : 1000000;
	sem_init(&sem, 0, 1);

	struct timespec a, b;
	clock_gettime(CLOCK_MONOTONIC, &a);
	pthread_t *t = malloc(n * sizeof *t);

	for (int i = 0; i < n; i++) pthread_create(&t[i], NULL, trabalho, NULL);
	for (int i = 0; i < n; i++) pthread_join(t[i], NULL);

	clock_gettime(CLOCK_MONOTONIC, &b);

	long esperado = n * iteracoes;
	double ms = (b.tv_sec - a.tv_sec) * 1e3 + (b.tv_nsec - a.tv_nsec) / 1e6;
	printf("modo=%-9s threads=%d esperado=%ld obtido=%ld perdidos=%ld (%.2f%%) tempo=%.1f ms\n", argv[1], n, esperado, contador, (esperado - contador), (100.0 * (esperado - contador) / esperado), ms);
	free(t);

	return contador == esperado ? 0 : 2;
}
