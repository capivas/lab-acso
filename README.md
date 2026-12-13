# Laboratório de Arquitetura de Computadores e Sistemas Operacionais

Trabalho de Complementação: laboratório prático em Linux, com experimentos reproduzíveis sobre arquitetura e Assembly, processos e escalonamento, memória e arquivos, concorrência e deadlocks, e virtualização.

Relatório técnico (ABNT): [`relatorio/relatorio.pdf`](relatorio/relatorio.pdf)

## Ambiente utilizado

| Item | Valor |
|---|---|
| Hospedeiro | Windows 11, AMD Ryzen 7 5800X, 32GB RAM |
| Hipervisor | QEMU 11.1.0 (emulação por software, TCG multi-thread), sem AMD-V |
| Configurações da VM | [`05-virtualizacao/iniciar-vm.ps1`](05-virtualizacao/iniciar-vm.ps1) |
| SO convidado | Ubuntu 26.04.1 LTS, kernel 7.0.0-48-generic |
| Recursos da VM | 2 vCPUs, 1GB RAM (2GB na instalação), disco virtual de 40GB, swap de 2GB |
| Compilador | GCC 15.2.0 (padrão C23), glibc 2.43, GNU Make 4.4.1 |
| Shell | GNU Bash 5.3.9 |
| Python | 3.14.4 + matplotlib 3.10.7 |
| Java | OpenJDK 25.0.5.1 |
| Simulador Assembly | RARS 1.6 (RISC-V), baixado automaticamente |

Versões completas registradas em [`resultados/00_versoes.txt`](resultados/00_versoes.txt).

## Linguagens e justificativa

| Linguagem | Onde | Por quê |
|---|---|---|
| C (C23, GCC 15.2) | `threads_demo.c`, `carga_memoria.c`, `contador.c`, `deadlock.c` | Acesso direto às APIs do sistema operacional (POSIX Threads, mutex, semáforos, `malloc`, `getrusage`, `syscall`), sem camadas que escondem o comportamento observado. Compilado com `-O0` para que o otimizador não mascare a condição de corrida. |
| Assembly RISC-V | `enderecamento.asm` | Exigido na etapa 1; ISA RISC aberta e simples, com simulador didático (RARS) que expõe registradores e memória. |
| Bash | scripts `*.sh` | Orquestra os experimentos e coleta as medições com as ferramentas nativas do Linux (`ps`, `top`, `free`, `vmstat`, `pmap`, `/proc`). |
| Python 3 | `escalonamento.py`, `grafico_memoria.py` | Simulação determinística dos algoritmos de escalonamento e geração de gráficos (matplotlib); a lógica é algorítmica e não depende de chamadas de sistema. |
| PowerShell | `iniciar-vm.ps1` | Configuração reproduzível da VM no hospedeiro Windows. |

## Dependências (Ubuntu)

```bash
sudo apt update
sudo apt install -y build-essential default-jre-headless python3-matplotlib htop git curl
```

## Reproduzir tudo

```bash
git clone https://github.com/capivas/lab-acso.git
cd lab-acso
bash executar_tudo.sh
```

O script pede a senha do `sudo` uma vez (necessária para o teste de memória sem swap, usuários de teste e DMI) e grava todos os resultados em `resultados/`,
sobrescrevendo os existentes. Duração aproximada: alguns minutos.

> O teste 3c desliga a swap temporariamente para provocar o OOM killer e a religa em seguida. Execute-o apenas em uma máquina de testes.

## Reproduzir por etapa

| Etapa | Comando | Saídas em `resultados/` |
|---|---|---|
| 0. Versões | `bash versoes.sh` | `00_versoes.txt` |
| 1. Assembly | `bash 01-arquitetura/executar.sh` | `01_rars_execucao.txt`, `01_codigo_maquina.txt` |
| 2. Processos e threads | `bash 02-processos/coleta_processos.sh` | `02_processos.txt` |
| 2. Escalonamento | `python3 02-processos/escalonamento.py 02-processos/processos.csv --quantum 3 --saida resultados` | `02_escalonamento.txt`, `02_escalonamento_metricas.csv`, `02_gantt.png`, `02_rr_quantum.txt` |
| 3. Memória (400MB) | `bash 03-memoria-arquivos/monitorar_memoria.sh 400` | `03a_*` (renomeados pelo `executar_tudo.sh`) |
| 3. Memória (900MB, swap) | `bash 03-memoria-arquivos/monitorar_memoria.sh 900` | `03b_*` (renomeados pelo `executar_tudo.sh`) |
| 3. Memória (OOM, sem swap) | ver etapa 3c do `executar_tudo.sh` | `03c_oom.txt` |
| 3. Permissões | `sudo bash 03-memoria-arquivos/permissoes.sh` (limpar: `--limpar`) | `03_permissoes.txt` |
| 4. Concorrência e deadlock | `bash 04-concorrencia/executar.sh` | `04_corrida.txt`, `04_deadlock.txt` |
| 5. Virtualização | `sudo bash 05-virtualizacao/info_vm.sh` | `05_vm.txt` |

Os programas em C são compilados com `make` (saída em `bin/`).

## Estrutura

```
01-arquitetura/      enderecamento.asm (RISC-V), executar.sh
02-processos/        threads_demo.c, coleta_processos.sh, processos.csv, escalonamento.py
03-memoria-arquivos/ carga_memoria.c, monitorar_memoria.sh, grafico_memoria.py, permissoes.sh
04-concorrencia/     contador.c, deadlock.c, executar.sh
05-virtualizacao/    info_vm.sh, iniciar-vm.ps1
resultados/          logs, CSVs e gráficos gerados
relatorio/           relatório em PDF e figuras
Makefile             compilação dos programas C
executar_tudo.sh     reprodução completa
versoes.sh           registro das versões do SO e ferramentas
```

## Ferramentas e bibliotecas

- RARS 1.6 - RISC-V Assembler and Runtime Simulator: https://github.com/TheThirdOne/rars
- QEMU 11.1.0: https://www.qemu.org
- GCC 15.2.0 e GNU C Library 2.43 (POSIX Threads: `pthread`, `semaphore.h`)
- procps-ng 4.0.4 (`ps`, `top`, `free`, `vmstat`, `pmap`), util-linux 2.41.3 (`lscpu`, `lsblk`, `swapon`)
- Python 3.14.4 e matplotlib 3.10.7 (gráficos)

## Limitações

- A VM usa emulação por software (TCG): os tempos absolutos (mutex, semáforo, execução) são maiores que em hardware real e variam entre execuções.
- O número de incrementos perdidos na condição de corrida varia a cada execução e depende do número de vCPUs; com 1 vCPU o efeito é bem menor.
- Os resultados de memória dependem da RAM livre no momento do teste.
- As métricas de escalonamento vêm de simulação; o escalonador real do Linux (EEVDF) não é FCFS, SJF nem Round Robin puro.
