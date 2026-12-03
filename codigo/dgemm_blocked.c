/*
 * dgemm_blocked.c
 * ---------------
 * DGEMM com "cache blocking" em cima da versao vetorizada + unrolled.
 * Continuacao da pratica do capitulo 5 (Patterson & Hennessy).
 *
 * IDEIA CENTRAL (igual ao livro): quebrar as matrizes em sub-blocos
 * BLOCKSIZE x BLOCKSIZE que cabem no cache, e reordenar os tres loops
 * externos (sj, si, sk) pra processar bloco por bloco, reaproveitando os
 * dados que ja estao no cache antes de trazer o proximo bloco da memoria.
 * BLOCKSIZE=64: um bloco de doubles 64x64 ocupa 32 KB; com A, B e C ativos
 * (~96 KB) ele NAO cabe no L1 (32 KB por nucleo nesta CPU), e sim no L2
 * (256 KB). O livro usa 32 (8 KB por bloco, ~24 KB no total, cabe no L1);
 * aqui foi usado 64 porque, medido nesta maquina (versao praticaDGEMM,
 * n=2000 e 4000), 64 ficou ~5 a 10% mais rapido que 32.
 *
 * PraticaDGEMM2 - versao mais fiel ao livro que a da pasta original:
 *   - Loads/stores ALINHADOS (_mm256_load_pd/_mm256_store_pd) - exige
 *     A/B/C alocados com _mm_malloc(...,32), feito em benchmark.c.
 *   - SEM clipping de bloco na borda (bi/bj/bk sao sempre exatamente
 *     si+BLOCKSIZE/sj+BLOCKSIZE/sk+BLOCKSIZE, como no livro) e SEM loop de
 *     sobra escalar dentro de do_block(). O livro assume n multiplo de
 *     BLOCKSIZE (64) e nao trata excecao. Isso funciona sem crashar aqui
 *     PORQUE todos os tamanhos desta pasta sao multiplos de 64
 *     (960/1984/4032/8000). Com um n que nao seja multiplo de 64 o kernel
 *     le/escreve fora dos limites e corrompe memoria silenciosamente (na
 *     pasta original, com n=1000/2000, foi por isso que a versao de la
 *     ganhou o clipping + sobra escalar).
 *
 * O livro usa AVX-512 (__m512d, 8 doubles, bloco vetorizado de 32 linhas).
 * Este CPU nao tem AVX-512 - usa AVX2 (__m256d, 4 doubles, bloco
 * vetorizado de UNROLL*4=16 linhas; cada bloco de cache de 64 linhas e
 * percorrido em 4 passos de 16).
 *
 * Compilar com -mavx2 -mfma:
 *   gcc -std=c11 -mavx2 -mfma -O2 -DDGEMM_NOME=blocked -o dgemm_blocked.exe dgemm_blocked.c benchmark.c
 */
#include <immintrin.h>
#include "dgemm.h"

#define UNROLL 4
#define BLOCKSIZE 64

/*
 * Processa o bloco C[si..si+BLOCKSIZE-1][sj..sj+BLOCKSIZE-1] usando
 * A[..][sk..sk+BLOCKSIZE-1] e B[sk..sk+BLOCKSIZE-1][sj..sj+BLOCKSIZE-1].
 * Assume que si+BLOCKSIZE, sj+BLOCKSIZE e sk+BLOCKSIZE nunca passam de n
 * (garantido pelo chamador, ja que n e sempre multiplo de BLOCKSIZE nesta
 * pasta).
 */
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
    for (int sj = 0; sj < n; sj += BLOCKSIZE)
        for (int si = 0; si < n; si += BLOCKSIZE)
            for (int sk = 0; sk < n; sk += BLOCKSIZE)
                do_block(n, si, sj, sk, A, B, C);
}
