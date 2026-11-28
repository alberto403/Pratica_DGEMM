/*
 * dgemm_multicore.c
 * ------------------
 * DGEMM com cache blocking (dgemm_blocked.c) + paralelismo entre nucleos
 * via OpenMP. Continuacao da pratica do capitulo 6 (Patterson & Hennessy -
 * multiprocessadores).
 *
 * IDEIA CENTRAL (igual ao livro): distribuir os blocos de coluna (loop
 * `sj`) entre threads diferentes, uma por nucleo. Cada `sj` escreve numa
 * faixa de colunas de C que nao se sobrepoe com a de nenhum outro `sj` -
 * threads diferentes nunca escrevem no mesmo endereco de C ao mesmo tempo
 * (sem condicao de corrida). A e B sao so lidos, nunca escritos.
 *
 * Esta maquina tem 4 nucleos fisicos / 8 threads (Intel i5-8265U,
 * hyperthreading) e o gcc do MSYS2 ja vem com libgomp.
 *
 * PraticaDGEMM2 - versao mais fiel ao livro que a da pasta original:
 *   mesmas duas diferencas do dgemm_blocked.c (loads/stores alinhados,
 *   sem clipping/sobra pra blocos de borda) - ver comentario la pra
 *   detalhes. Funciona sem tratamento de excecao porque todo tamanho
 *   desta pasta (960/1984/4032/8000) e multiplo de BLOCKSIZE (64).
 *   Com BLOCKSIZE=64 o laço `sj` tem n/64 iteracoes (15, 31, 63 e 125),
 *   distribuidas entre as threads - em n pequeno sobra algum desbalanceamento
 *   (ex: 15 blocos em 8 threads = algumas threads fazem 2, outras 1).
 *
 * IMPORTANTE: benchmark.c NAO prende o processo no nucleo 0 quando compilado
 * com -fopenmp (SetProcessAffinityMask valeria tambem para as threads
 * OpenMP e anularia o paralelismo - ver comentario la).
 *
 * Compilar com -fopenmp (alem de -mavx2 -mfma):
 *   gcc -std=c11 -mavx2 -mfma -fopenmp -O2 -DDGEMM_NOME=multicore -o dgemm_multicore.exe dgemm_multicore.c benchmark.c
 *
 * Por padrao o OpenMP usa uma thread por nucleo logico disponivel (8
 * aqui). Pra fixar um numero especifico, defina antes de rodar o .exe:
 *   $env:OMP_NUM_THREADS = 4
 */
#include <immintrin.h>
#include "dgemm.h"

#define UNROLL 4
#define BLOCKSIZE 64

static void do_block(int n, int si, int sj, int sk, double *A, double *B, double *C)
{
    for (int i = si; i < si + BLOCKSIZE; i += UNROLL * 4)
        for (int j = sj; j < sj + BLOCKSIZE; j++)
        {
            __m256d c[UNROLL];
            for (int r = 0; r < UNROLL; r++)
                c[r] = _mm256_load_pd(C + i + r * 4 + j * n);

            for (int k = sk; k < sk + BLOCKSIZE; k++) {
                __m256d bb = _mm256_broadcast_sd(B + j * n + k);
                for (int r = 0; r < UNROLL; r++)
                    c[r] = _mm256_fmadd_pd(_mm256_load_pd(A + i + r * 4 + k * n),
                                           bb, c[r]);
            }

            for (int r = 0; r < UNROLL; r++)
                _mm256_store_pd(C + i + r * 4 + j * n, c[r]);
        }
}

void dgemm(int n, double *A, double *B, double *C)
{
    /* cada thread pega um subconjunto dos valores de sj (colunas
       disjuntas de C) - sem corrida, sem precisar de lock */
    #pragma omp parallel for
    for (int sj = 0; sj < n; sj += BLOCKSIZE)
        for (int si = 0; si < n; si += BLOCKSIZE)
            for (int sk = 0; sk < n; sk += BLOCKSIZE)
                do_block(n, si, sj, sk, A, B, C);
}
