/*
 * dgemm_bloco.h
 * -------------
 * Nucleo COMPARTILHADO de dgemm_blocked_bs.c (1 thread) e
 * dgemm_multicore_bs.c (OpenMP): o do_block() com cache blocking + AVX2/FMA
 * + unrolling (mesmo laco de dgemm_blocked.c), mas generalizado:
 *
 *   - BLOCKSIZE vem da linha de comando (-DBLOCKSIZE=16/32/64/128/256);
 *     o padrao e 64, igual a dgemm_blocked.c. Precisa ser multiplo de 16
 *     (= UNROLL*4 linhas por passo do kernel vetorial).
 *   - n pode ser QUALQUER inteiro (ex: 1000, 1023, 1024, 1025). Blocos de
 *     borda sao recortados (min) e as linhas que sobram depois dos passos
 *     de 16 e de 4 linhas sao calculadas por um laco escalar.
 *   - loads/stores NAO alinhados (_mm256_loadu_pd/_mm256_storeu_pd): com n
 *     qualquer, o endereco de cada coluna deixa de ser multiplo de 32 bytes.
 *     Em CPUs recentes (inclusive este i5-8265U) a penalidade e pequena
 *     quando o dado de fato esta alinhado, entao a comparacao com
 *     dgemm_blocked.c (alinhado) continua valida.
 *
 * Mesma convencao do resto da pasta: matrizes coluna-maior (M[i + j*n]) e
 * a funcao ACUMULA em C (C += A*B).
 */
#ifndef DGEMM_BLOCO_H
#define DGEMM_BLOCO_H

#include <immintrin.h>

#define UNROLL 4
#define VEC (UNROLL * 4)            /* linhas processadas por passo vetorial */

#ifndef BLOCKSIZE
#define BLOCKSIZE 64
#endif
#if (BLOCKSIZE % VEC) != 0
#error "BLOCKSIZE deve ser multiplo de 16"
#endif

static inline int min_int(int a, int b) { return a < b ? a : b; }

/*
 * Processa o bloco C[si..][sj..] += A[si..][sk..] * B[sk..][sj..], com no
 * maximo BLOCKSIZE linhas/colunas/passos em cada dimensao (recortado em n).
 */
static void do_block(int n, int si, int sj, int sk,
                     const double *A, const double *B, double *C)
{
    const int mi = min_int(si + BLOCKSIZE, n);
    const int mj = min_int(sj + BLOCKSIZE, n);
    const int mk = min_int(sk + BLOCKSIZE, n);
    int i = si;

    /* passos de 16 linhas: 4 acumuladores AVX (como no unrolled/blocked) */
    for (; i + VEC <= mi; i += VEC)
        for (int j = sj; j < mj; j++) {
            __m256d c[UNROLL];
            for (int r = 0; r < UNROLL; r++)
                c[r] = _mm256_loadu_pd(C + i + r * 4 + (size_t)j * n);

            for (int k = sk; k < mk; k++) {
                __m256d bb = _mm256_broadcast_sd(B + k + (size_t)j * n);
                for (int r = 0; r < UNROLL; r++)
                    c[r] = _mm256_fmadd_pd(_mm256_loadu_pd(A + i + r * 4 + (size_t)k * n),
                                           bb, c[r]);
            }

            for (int r = 0; r < UNROLL; r++)
                _mm256_storeu_pd(C + i + r * 4 + (size_t)j * n, c[r]);
        }

    /* sobra: passos de 4 linhas (1 acumulador) */
    for (; i + 4 <= mi; i += 4)
        for (int j = sj; j < mj; j++) {
            __m256d c0 = _mm256_loadu_pd(C + i + (size_t)j * n);
            for (int k = sk; k < mk; k++)
                c0 = _mm256_fmadd_pd(_mm256_loadu_pd(A + i + (size_t)k * n),
                                     _mm256_broadcast_sd(B + k + (size_t)j * n), c0);
            _mm256_storeu_pd(C + i + (size_t)j * n, c0);
        }

    /* sobra final (< 4 linhas): escalar */
    for (; i < mi; i++)
        for (int j = sj; j < mj; j++) {
            double cij = C[i + (size_t)j * n];
            for (int k = sk; k < mk; k++)
                cij += A[i + (size_t)k * n] * B[k + (size_t)j * n];
            C[i + (size_t)j * n] = cij;
        }
}

#endif
