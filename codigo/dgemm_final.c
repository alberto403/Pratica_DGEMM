/*
 * dgemm_final.c
 * -------------
 * Versao "com todas as melhorias" desta pasta: micro-kernel em registradores
 * + cache blocking em VARIOS NIVEIS (L1/L2/L3) + FMA/AVX2 + multicore
 * (OpenMP). Sem empacotamento (packing): o micro-kernel le A, B e C
 * diretamente das matrizes originais em coluna-maior, como o livro.
 *
 * ESTRUTURA (lacos de fora para dentro), A, B, C n x n coluna-maior:
 *
 *   jc : fatias de NC colunas de B e C        (nivel L3)  \  tiles (jc, ic):
 *    ic : fatias de MC linhas de A e C        (nivel L2)  /  1 por thread
 *     pc : fatias de KC passos do produto interno (nivel L1)
 *      jr : grupos de NR colunas de B/C
 *       ir : grupos de MR linhas de A/C
 *         micro-kernel MR x NR:  C[ir..,jr..] += A[ir.., pc..] * B[pc.., jr..]
 *
 * MICRO-KERNEL (MR x NR = 8 x 6): 12 acumuladores ymm (8 linhas = 2 ymm, x 6
 * colunas de C) + 2 registradores de A + 1 de broadcast de B = 15 dos 16 ymm
 * do AVX2. Para cada k: 2 loads de A (8 linhas contiguas de uma coluna de
 * A), 6 broadcasts de B e 12 FMAs (96 FLOP). Os 12 acumuladores ficam em
 * registrador durante todo o laco em k (KC passos); C so e lido e gravado
 * uma vez por micro-bloco. Isto e o "unrolled" do livro (4 acumuladores)
 * estendido a 12 acumuladores e a 2 dimensoes (linhas e colunas de C), o que
 * reaproveita cada valor de A em 6 colunas e cada broadcast de B em 8 linhas:
 * 14 cargas/broadcasts para 12 FMAs, contra 5 para 4 no unrolled.
 *
 * BLOCKING EM NIVEIS (extensao do blocking do livro, secao 5.15, a cada nivel
 * da hierarquia de memoria; valores iniciais para o i5-8265U, L1d 32 KiB,
 * L2 256 KiB, L3 6 MiB; ajuste com -DMC=.. -DKC=.. -DNC=..):
 *   KC = 256 : por micro-bloco, 8x256 doubles de A (16 KiB) + 6x256 de B
 *              (12 KiB) = 28 KiB, cabem no L1
 *   MC =  72 : bloco de A de 72x256 doubles = 144 KiB, cabe no L2
 *   NC = 1536: faixa de B de 256x1536 doubles = 3 MiB, cabe no L3
 * Bordas (n nao multiplo de MR/NR): os micro-blocos incompletos sao
 * calculados por um laco escalar.
 *
 * MULTICORE: os tiles de C (jc, ic) sao distribuidos entre as threads
 * (schedule dynamic); cada tile pertence a UMA thread, que faz todo o laco
 * pc dentro dele -> duas threads nunca escrevem na mesma posicao de C (sem
 * corrida, sem lock, sem barreira). A e B so sao lidos. Se houver menos de 2
 * tiles por thread, MC e reduzido (multiplo de MR) para repartir melhor.
 *
 * Compilar:
 *   gcc -std=c11 -O3 -mavx2 -mfma -fopenmp -DDGEMM_NOME=final \
 *       -o dgemm_final.exe dgemm_final.c benchmark_n.c
 * Sem -fopenmp o mesmo codigo roda com 1 thread. Threads: OMP_NUM_THREADS.
 */
#include <immintrin.h>
#ifdef _OPENMP
#include <omp.h>
#endif
#include "dgemm.h"

#define MR 8
#define NR 6
#ifndef MC
#define MC 72
#endif
#ifndef KC
#define KC 256
#endif
#ifndef NC
#define NC 1536
#endif
#if (MC % MR) != 0
#error "MC deve ser multiplo de MR (8)"
#endif

static inline int min_int(int a, int b) { return a < b ? a : b; }

/* ---------------------------------------------------------------- micro-kernel */

/*
 * C[0..7][0..5] += A[0..7][0..kc-1] * B[0..kc-1][0..5]
 * A aponta para A[ir + pc*lda], B para B[pc + jr*ldb], C para C[ir + jr*ldc].
 */
static inline void ukr_8x6(int kc, const double *restrict A, int lda,
                           const double *restrict B, int ldb,
                           double *restrict C, int ldc)
{
    __m256d c00 = _mm256_setzero_pd(), c01 = _mm256_setzero_pd();
    __m256d c10 = _mm256_setzero_pd(), c11 = _mm256_setzero_pd();
    __m256d c20 = _mm256_setzero_pd(), c21 = _mm256_setzero_pd();
    __m256d c30 = _mm256_setzero_pd(), c31 = _mm256_setzero_pd();
    __m256d c40 = _mm256_setzero_pd(), c41 = _mm256_setzero_pd();
    __m256d c50 = _mm256_setzero_pd(), c51 = _mm256_setzero_pd();

    const double *b0 = B,                 *b1 = B + (size_t)ldb,
                 *b2 = B + 2 * (size_t)ldb, *b3 = B + 3 * (size_t)ldb,
                 *b4 = B + 4 * (size_t)ldb, *b5 = B + 5 * (size_t)ldb;

#define FMA_COL(j)                                                   \
    b = _mm256_broadcast_sd(b##j + k);                               \
    c##j##0 = _mm256_fmadd_pd(a0, b, c##j##0);                       \
    c##j##1 = _mm256_fmadd_pd(a1, b, c##j##1);

    #pragma GCC unroll 4
    for (int k = 0; k < kc; k++) {
        const double *ak = A + (size_t)k * lda;
        __m256d a0 = _mm256_loadu_pd(ak);        /* linhas 0..3 da coluna k de A */
        __m256d a1 = _mm256_loadu_pd(ak + 4);    /* linhas 4..7 */
        __m256d b;
        FMA_COL(0) FMA_COL(1) FMA_COL(2) FMA_COL(3) FMA_COL(4) FMA_COL(5)
    }
#undef FMA_COL

#define ACUM_COL(j)                                                                   \
    _mm256_storeu_pd(C + (size_t)(j) * ldc,                                           \
                     _mm256_add_pd(_mm256_loadu_pd(C + (size_t)(j) * ldc), c##j##0)); \
    _mm256_storeu_pd(C + (size_t)(j) * ldc + 4,                                       \
                     _mm256_add_pd(_mm256_loadu_pd(C + (size_t)(j) * ldc + 4), c##j##1));
    ACUM_COL(0) ACUM_COL(1) ACUM_COL(2) ACUM_COL(3) ACUM_COL(4) ACUM_COL(5)
#undef ACUM_COL
}

/* ---------------------------------------------------------------- macro-kernel */

/*
 * Um bloco mc x nc de C com kc passos: A aponta para A[ic + pc*lda], B para
 * B[pc + jc*lda], C para C[ic + jc*lda] (todas n x n, passo lda = n).
 * jr externo / ir interno: as 6 colunas de B (kc x 6, 12 KiB) ficam no L1
 * enquanto o bloco de A (no L2) passa por elas.
 */
static void macro_kernel(int mc, int nc, int kc, const double *A, const double *B,
                         double *C, int lda)
{
    for (int jr = 0; jr < nc; jr += NR) {
        const int nr = min_int(NR, nc - jr);
        const double *b = B + (size_t)jr * lda;
        for (int ir = 0; ir < mc; ir += MR) {
            const int mr = min_int(MR, mc - ir);
            const double *a = A + ir;
            double *c = C + ir + (size_t)jr * lda;
            if (mr == MR && nr == NR) {
                ukr_8x6(kc, a, lda, b, lda, c, lda);
            } else {                                  /* borda: laco escalar */
                for (int j = 0; j < nr; j++)
                    for (int i = 0; i < mr; i++) {
                        double cij = c[i + (size_t)j * lda];
                        for (int k = 0; k < kc; k++)
                            cij += a[i + (size_t)k * lda] * b[k + (size_t)j * lda];
                        c[i + (size_t)j * lda] = cij;
                    }
            }
        }
    }
}

/* ---------------------------------------------------------------- dgemm */

void dgemm(int n, double *A, double *B, double *C)
{
    int nt = 1;
#ifdef _OPENMP
    nt = omp_get_max_threads();
#endif
    const int njc = (n + NC - 1) / NC;
    /* MC efetivo: pelo menos ~2 tiles por thread */
    int mc_max = MC;
    if (nt > 1 && njc * ((n + MC - 1) / MC) < 2 * nt) {
        int m = (n * njc + 2 * nt - 1) / (2 * nt);
        m = ((m + MR - 1) / MR) * MR;
        mc_max = m < MC ? m : MC;
    }
    const int nic = (n + mc_max - 1) / mc_max;

    /* tiles de C (jc, ic): 1 thread por tile, sem corrida */
    #pragma omp parallel for collapse(2) schedule(dynamic, 1)
    for (int tj = 0; tj < njc; tj++)
        for (int ti = 0; ti < nic; ti++) {
            const int jc = tj * NC, ic = ti * mc_max;
            const int nc = min_int(NC, n - jc), mc = min_int(mc_max, n - ic);
            for (int pc = 0; pc < n; pc += KC) {
                const int kc = min_int(KC, n - pc);
                macro_kernel(mc, nc, kc, A + ic + (size_t)pc * n, B + pc + (size_t)jc * n,
                             C + ic + (size_t)jc * n, n);
            }
        }
}
