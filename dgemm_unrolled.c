/*
 * dgemm_unrolled.c
 * ----------------
 * DGEMM vetorizado com AVX2 + FMA e "register blocking" (loop unrolling do
 * acumulador). Continuacao da pratica do capitulo 4 (Patterson & Hennessy).
 *
 * IDEIA CENTRAL (igual ao livro): alem de vetorizar, manter UNROLL copias
 * do acumulador em registradores diferentes (c[0..UNROLL-1]) e disparar
 * UNROLL instrucoes FMA independentes por iteracao de k. Como uma FMA nao
 * depende do resultado da outra, o pipeline da CPU fica cheio.
 *
 * PraticaDGEMM2 - versao mais fiel ao livro que a da pasta original:
 *   - Loads/stores ALINHADOS (_mm256_load_pd/_mm256_store_pd) - exige
 *     A/B/C alocados com _mm_malloc(...,32), que e o que benchmark.c desta
 *     pasta faz (ver comentario la).
 *   - SEM loop de sobra escalar no final. O livro assume n multiplo do
 *     bloco vetorizado (aqui, UNROLL*4=16) e nao trata excecao nenhuma.
 *     Isso funciona sem crashar/corromper memoria PORQUE todos os tamanhos
 *     usados nesta pasta (960/1984/4032/8000) sao multiplos de 64, logo
 *     de 16 - a condicao que o livro assume ser verdade, aqui realmente
 *     e. (Na pasta original, com n=1000, essa
 *     mesma versao sem sobra corrompia memoria silenciosamente - foi por
 *     isso que a versao de la ganhou o loop de sobra escalar.)
 *
 * O livro (6a edicao) usa AVX-512 (__m512d, 8 doubles por registrador,
 * bloco de UNROLL*8=32 linhas). Este CPU (Intel i5-8265U) NAO tem AVX-512
 * - so AVX2 + FMA - entao esta versao usa __m256d (4 doubles), bloco de
 * UNROLL*4=16 linhas. Um binario AVX-512 aqui daria "illegal instruction".
 *
 * Compilar com -mavx2 -mfma:
 *   gcc -std=c11 -mavx2 -mfma -O2 -DDGEMM_NOME=unrolled -o dgemm_unrolled.exe dgemm_unrolled.c benchmark.c
 */
#include <immintrin.h>
#include "dgemm.h"

#define UNROLL 4

void dgemm(int n, double *A, double *B, double *C)
{
    for (int i = 0; i < n; i += UNROLL * 4)
        for (int j = 0; j < n; ++j)
        {
            /* UNROLL acumuladores independentes: c[r] cobre
               C[i+r*4 .. i+r*4+3][j] (16 doubles contiguos na coluna j) */
            __m256d c[UNROLL];
            for (int r = 0; r < UNROLL; ++r)
                c[r] = _mm256_load_pd(C + i + r * 4 + j * n);

            for (int k = 0; k < n; ++k) {
                /* B[k][j] (um escalar) replicado nos 4 lanes */
                __m256d bb = _mm256_broadcast_sd(B + j * n + k);

                /* c[r] += A[i+r*4 .. i+r*4+3][k] * B[k][j], uma FMA por r.
                   as UNROLL FMAs sao independentes entre si */
                for (int r = 0; r < UNROLL; ++r)
                    c[r] = _mm256_fmadd_pd(_mm256_load_pd(A + i + r * 4 + k * n),
                                           bb, c[r]);
            }

            /* escreve os UNROLL acumuladores de volta em C, uma vez por (i,j) */
            for (int r = 0; r < UNROLL; ++r)
                _mm256_store_pd(C + i + r * 4 + j * n, c[r]);
        }
}
