/*
 * dgemm_multicore_bs.c
 * --------------------
 * Versao MULTICORE (OpenMP) do dgemm_blocked_bs.c: mesmo kernel
 * (dgemm_bloco.h), BLOCKSIZE configuravel, n qualquer.
 *
 * Diferenca para dgemm_multicore.c (original): aquele paraleliza so o laco
 * sj (n/64 blocos de coluna: 15 em n=960, mal distribuidos entre 8 threads).
 * Aqui os DOIS lacos externos (sj, si) viram uma unica lista de blocos de C
 * (collapse(2)) distribuida dinamicamente (schedule(dynamic)): n=960 passa a
 * ter 15*15 = 225 tarefas. Cada bloco C[si..][sj..] pertence a UMA thread, que
 * faz todo o laco sk dentro dele; logo duas threads nunca escrevem na mesma
 * posicao de C (sem corrida, sem lock). A e B so sao lidos.
 *
 * Numero de threads: padrao = 1 por nucleo logico (8 neste i5-8265U); para
 * fixar, defina OMP_NUM_THREADS antes de rodar ($env:OMP_NUM_THREADS = 4).
 * (benchmark_n.c nao prende o processo no nucleo 0 quando compilado com
 * -fopenmp.)
 *
 * Compilar:
 *   gcc -std=c11 -O3 -mavx2 -mfma -fopenmp -DBLOCKSIZE=64 -DDGEMM_NOME=multicore_bs64 \
 *       -o dgemm_multicore_bs64.exe dgemm_multicore_bs.c benchmark_n.c
 */
#include "dgemm.h"
#include "dgemm_bloco.h"

void dgemm(int n, double *A, double *B, double *C)
{
    const int nb = (n + BLOCKSIZE - 1) / BLOCKSIZE;   /* blocos por dimensao */

    #pragma omp parallel for collapse(2) schedule(dynamic)
    for (int jb = 0; jb < nb; jb++)
        for (int ib = 0; ib < nb; ib++) {
            const int sj = jb * BLOCKSIZE, si = ib * BLOCKSIZE;
            for (int sk = 0; sk < n; sk += BLOCKSIZE)
                do_block(n, si, sj, sk, A, B, C);
        }
}
