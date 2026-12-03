/*
 * dgemm_blocked_bs.c
 * ------------------
 * dgemm_blocked.c com BLOCKSIZE CONFIGURAVEL e n QUALQUER, para estudar
 *   (1) o efeito do BLOCKSIZE (16, 32, 64, 128, 256) e
 *   (2) o efeito de n proximos de 1000 (incluindo 1024, multiplo de 512).
 * O kernel esta em dgemm_bloco.h (compartilhado com dgemm_multicore_bs.c).
 *
 * Conta teorica (livro, secao 5.15): 3 blocos de BLOCKSIZE x BLOCKSIZE
 * doubles ocupam 3*BS^2*8 bytes:
 *   BS= 16 ->   6 KiB   (cabe no L1 de 32 KiB)
 *   BS= 32 ->  24 KiB   (cabe no L1; e o valor do livro)
 *   BS= 64 ->  96 KiB   (nao cabe no L1; cabe no L2 de 256 KiB)
 *   BS=128 -> 384 KiB   (nao cabe nem no L2; cabe no L3 de 6 MiB)
 *   BS=256 -> 1,5 MiB   (so cabe no L3)
 * Blocos pequenos demais repetem o carregamento/gravacao de C e as
 * instrucoes de controle muitas vezes; blocos grandes demais perdem o
 * reaproveitamento no cache. O ponto otimo deve ser medido.
 *
 * Compilar (exemplo BLOCKSIZE=128):
 *   gcc -std=c11 -O3 -mavx2 -mfma -DBLOCKSIZE=128 -DDGEMM_NOME=blocked_bs128 \
 *       -o dgemm_blocked_bs128.exe dgemm_blocked_bs.c benchmark_n.c
 * (testes_extras.ps1 faz isso para todos os tamanhos de bloco.)
 */
#include "dgemm.h"
#include "dgemm_bloco.h"

void dgemm(int n, double *A, double *B, double *C)
{
    for (int sj = 0; sj < n; sj += BLOCKSIZE)
        for (int si = 0; si < n; si += BLOCKSIZE)
            for (int sk = 0; sk < n; sk += BLOCKSIZE)
                do_block(n, si, sj, sk, A, B, C);
}
