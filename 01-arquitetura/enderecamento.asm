# enderecamento.asm - soma de vetor em RISC-V (RARS)
# Modos: IMEDIATO (li/addi) e BASE+DESLOCAMENTO (lw/sw)

.data
vetor: .word 10, 20, 30, 40, 50
soma: .word 0

.text
.globl main
main:
	la t0, vetor
	li t1, 5	# IMEDIATO
	li t2, 0

loop:
	lw t3, 0(t0)	# BASE+DESLOCAMENTO: Mem[t0 + 0]
	add t2, t2, t3
	addi t0, t0, 4	# IMEDIATO
	addi t1, t1, -1
	bnez t1, loop

	la t4, vetor
	lw t5, 8(t4)	# BASE+DESLOCAMENTO: Mem[t4 + 8] = vetor[2]

	la t6, soma
	sw t2, 0(t6)	# BASE+DESLOCAMENTO

	mv a0, t2
	li a7, 1
	ecall
	li a0, 10
	li a7, 11
	ecall
	li a7, 10
	ecall
