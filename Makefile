CC = gcc
CFLAGS = -Wall -Wextra -O0 -g -pthread
BIN = bin

PROGS = $(BIN)/threads_demo $(BIN)/carga_memoria $(BIN)/contador $(BIN)/deadlock

all: $(PROGS)

$(BIN):
	mkdir -p $(BIN)

$(BIN)/threads_demo: 02-processos/threads_demo.c | $(BIN)
	$(CC) $(CFLAGS) -o $@ $<

$(BIN)/carga_memoria: 03-memoria-arquivos/carga_memoria.c | $(BIN)
	$(CC) $(CFLAGS) -o $@ $<

$(BIN)/contador: 04-concorrencia/contador.c | $(BIN)
	$(CC) $(CFLAGS) -o $@ $<

$(BIN)/deadlock: 04-concorrencia/deadlock.c | $(BIN)
	$(CC) $(CFLAGS) -o $@ $<

clean:
	rm -rf $(BIN)

.PHONY: all clean
