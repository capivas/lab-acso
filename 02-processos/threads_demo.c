#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/syscall.h>
#include <time.h>
#include <unistd.h>

static int duracao = 15;

static double now(void) {
	struct timespec ts;
	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec + ts.tv_nsec / 1e9;
}

static void *worker(void *arg) {
	long id = (long) arg;
	printf("[thread CPU %ld] TID=%ld\n", id, (long)syscall(SYS_gettid));
	fflush(stdout);
	volatile unsigned long x = 0;
	double fim = now() + duracao;
	while (now() < fim) x++;
	return NULL;
}

static void *sleeper(void *arg) {
	(void)arg;
	printf("[thread sleep] TID=%ld\n", (long)syscall(SYS_gettid));
	fflush(stdout);
	sleep(duracao);
	return NULL;
}

int main(int argc, char **argv) {
	if (argc > 1) duracao = atoi(argv[1]);
	printf("[main] PID=%d PPID=%d\n", getpid(), getppid());
	fflush(stdout);

	pthread_t t[4];
	for (long i = 0; i < 3; i++) pthread_create(&t[i], NULL, worker, (void *)i);

	pthread_create(&t[3], NULL, sleeper, NULL);
	for (int i = 0; i < 4; i++) pthread_join(t[i], NULL);

	printf("[main] fim\n");
	return 0;
}
