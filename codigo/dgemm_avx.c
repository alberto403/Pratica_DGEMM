/*
 * dgemm_avx.c
 * -----------
 * Implementacao de C = A * B vetorizada com AVX (256 bits, 4 doubles por
 * instrucao). Mesma ordem de loops do dgemm_naive.c (i, j, k) - a unica
 * diferenca e que o loop em i avanca de 4 em 4, processando 4 linhas de
 * uma vez com instrucoes SIMD, em vez de uma linha por vez.
 *
 * PraticaDGEMM2 - versao mais fiel ao livro que a da pasta original:
 *   - Loads/stores ALINHADOS (_mm256_load_pd/_mm256_store_pd), nao as
 *     versoes unaligned. So funciona porque benchmark.c desta pasta aloca
 *     A/B/C com _mm_malloc(...,32) (32 bytes = alinhamento exigido por
 *     __m256d). Na pasta original, A/B/C vinham de malloc() simples, sem
 *     essa garantia - por isso, la, foi preciso usar as versoes unaligned.
 *   - Sem tratamento de "sobra" pra n que nao seja multiplo de 4: como
 *     todo tamanho usado aqui (960/1984/4032/8000) e multiplo de 64, n e
 *     sempre multiplo de 4, entao essa sobra nunca aconteceria mesmo -
 *     manter o codigo exatamente igual ao livro (sem o `if` extra) fica
 *     seguro.
 *
 * Continua precisando de -mavx pra compilar (as intrinsecas usadas sao da
 * ISA AVX base). Este CPU (i5-8265U) nao tem AVX-512 (a versao do livro
 * usaria __m512d/8 doubles) - AVX2 e o mais proximo que da pra rodar aqui.
 *
 * Compilar (o codigo so usa intrinsecas AVX, entao -mavx basta; o pipeline
 * compila TODAS as versoes SIMD com -mavx2 -mfma, para a comparacao entre
 * versoes isolar a tecnica e nao a ISA habilitada - e como -std=c11 desliga
 * a fusao automatica mul+add em FMA, o codigo gerado aqui nao muda):
 *   gcc -std=c11 -mavx -O3 -DDGEMM_NOME=avx -o dgemm_avx.exe dgemm_avx.c benchmark.c
 */
#include <immintrin.h>
#include "dgemm.h"

void dgemm(int n, double *A, double *B, double *C)
{
    /* i percorre as linhas de C de 4 em 4 (um vetor AVX = 4 doubles),
       j percorre as colunas de C uma a uma */
    for (int i = 0; i < n; i += 4)
        for (int j = 0; j < n; j++)
        {
            /* carrega C[i..i+3][j] (4 doubles contiguos, coluna-maior) */
            __m256d c0 = _mm256_load_pd(C + i + j * n); /* c0 = C[i][j] */

            for (int k = 0; k < n; k++)
                /* c0 += A[i..i+3][k] * B[k][j]
                   A[i+k*n .. i+3+k*n] e contiguo -> load direto.
                   B[k][j] e um unico escalar -> broadcast pros 4 lanes. */
                c0 = _mm256_add_pd(c0,
                        _mm256_mul_pd(_mm256_load_pd(A + i + k * n),
                                      _mm256_broadcast_sd(B + k + j * n)));

            _mm256_store_pd(C + i + j * n, c0); /* C[i][j] = c0 */
        }
}
