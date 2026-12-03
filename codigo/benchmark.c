/*
 * benchmark.c
 * -----------
 * Mede o desempenho (tempo e GFLOP/s) da funcao dgemm() declarada em
 * dgemm.h, para os tamanhos de matriz definidos em SIZES, repetindo cada
 * medicao REPS vezes.
 *
 * Pre-requisito: os arquivos matrizes/A_<n>.bin e matrizes/B_<n>.bin devem
 * existir para cada n em SIZES (gerados por gerar_matrizes.c).
 *
 * Este arquivo NAO contem a implementacao de dgemm() — ela vem de qualquer
 * dgemm_*.c que for compilado junto (ex: dgemm_naive.c). Assim da pra
 * comparar diferentes implementacoes so trocando qual .c e linkado, sem
 * mexer neste arquivo.
 *
 * PraticaDGEMM2 (diferencas em relacao a pasta original praticaDGEMM):
 *
 *   - SIZES = 64/320/960/1984/4032/8000. Os 4 maiores sao os multiplos de 64 mais
 *     proximos de 1000/2000/4000/8000 que NAO sao multiplos de 512. Isso
 *     permite que as implementacoes SIMD desta pasta sejam fieis ao livro
 *     do Patterson & Hennessy: como todo tamanho aqui e multiplo de 64
 *     (logo de 32, 16 e 4), os kernels NAO precisam de loop de sobra pra
 *     linhas que nao completam um bloco (o livro assume isso e nao trata;
 *     BLOCKSIZE=64 em dgemm_blocked.c e dgemm_multicore.c). Ser multiplo de
 *     512 e evitado de proposito: o passo entre colunas (n*8 bytes) viraria
 *     multiplo de 4096 bytes (periodo de mapeamento do L1 desta CPU: 64
 *     sets x 64 B) e as colunas disputariam o mesmo set (conflict misses).
 *     Ver README.md.
 *
 *   - A, B e C sao alocados com _mm_malloc(..., 32) em vez de malloc()
 *     simples, garantindo alinhamento de 32 bytes. Isso permite que as
 *     implementacoes SIMD usem loads/stores ALINHADOS (_mm256_load_pd/
 *     _mm256_store_pd), iguais ao livro, em vez das versoes desalinhadas
 *     (_mm256_loadu_pd/storeu_pd) usadas na pasta original. Liberado com
 *     _mm_free (nao free() comum - ver comentario no loop principal).
 *
 * Saida gerada (sobrescrita a cada execucao): resultados_<DGEMM_NOME>.csv
 *   uma linha por repeticao: n, rep, segundos, gflops, checksum (dado
 *   bruto, todas as REPS medicoes individuais - nenhuma agregacao e gravada
 *   em arquivo; min/max/media/mediana/desvio ficam por conta de quem for
 *   analisar os dados depois, ex: Google Sheets/Excel; a coluna rep permite
 *   descartar a 1a repeticao, que costuma ser mais lenta).
 *
 * checksum: soma ponderada de TODOS os elementos de C apos cada repeticao
 *   (soma de C[i]*(1 + i%1021), acumulada em long double), calculada FORA do
 *   trecho cronometrado. Serve pra conferir que cada versao calcula o mesmo
 *   resultado do naive - sem isso, um speedup poderia vir de um calculo
 *   errado. O pipeline compara o checksum de cada versao com o do naive.
 *
 * DGEMM_NOME identifica qual implementacao gerou o dado, e da nome ao CSV
 * (ex: resultados_naive.csv, resultados_avx.csv). Defina na compilacao com
 * -DDGEMM_NOME=naive (sem aspas - vira string via macro STR abaixo). Se nao
 * for definido, cai no padrao "dgemm".
 *
 * DGEMM_OTIMIZACAO identifica o nivel de otimizacao (-DDGEMM_OTIMIZACAO=O2),
 * so aparece nas mensagens de progresso do console - nao afeta o calculo
 * nem o nome do CSV. Se nao for definido, cai no padrao "na".
 *
 * DGEMM_MAX_N (opcional, -DDGEMM_MAX_N=4032): tamanhos maiores que isso sao
 * pulados. Usado so na rodada extra do naive com flags SIMD, pra nao gastar
 * mais um dia em n=8000. Se nao for definido, roda todos os tamanhos.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>
#include <immintrin.h>  /* _mm_malloc / _mm_free (memoria alinhada) */
#include "dgemm.h"

#ifdef _WIN32
#include <windows.h>
#endif

#ifndef DGEMM_NOME
#define DGEMM_NOME dgemm
#endif
/* identifica o nivel de otimizacao usado na compilacao (ex: O0, O2), so
   pra aparecer nas mensagens de progresso - nao afeta nada no calculo.
   Defina na compilacao com -DDGEMM_OTIMIZACAO=O2 (sem aspas). Se nao for
   definido, cai no padrao "na" (nao informado). */
#ifndef DGEMM_OTIMIZACAO
#define DGEMM_OTIMIZACAO na
#endif
#define STR_HELPER(x) #x
#define STR(x) STR_HELPER(x)

#ifndef DGEMM_MAX_N
#define DGEMM_MAX_N 2147483647
#endif

#define NUM_SIZES 6
#define REPS 10

/* tamanhos de matriz (n x n) que serao testados - todos multiplos de 64
   e nenhum multiplo de 512, ver comentario no topo do arquivo. 64 e 320 sao
   tamanhos pequenos (os mesmos da Figura 5.49 do livro): a matriz cabe no
   cache, onde o blocking nao deve ajudar. */
static const int SIZES[NUM_SIZES] = {64, 320, 960, 1984, 4032, 8000};

/* soma ponderada de todos os elementos de C (ver comentario no topo) */
static double checksum_matriz(const double *C, size_t total)
{
    long double soma = 0.0L;
    for (size_t i = 0; i < total; ++i)
        soma += (long double)C[i] * (long double)(1 + (i % 1021));
    return (double)soma;
}

/*
 * Relogio monotonico de alta resolucao (nao eh afetado por ajustes de hora
 * do sistema, diferente de time()). Usado para cronometrar cada chamada de
 * dgemm().
 */
static double now_seconds(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec + (double)t.tv_nsec / 1e9;
}

/* funcao de comparacao para qsort(), usada para ordenar os tempos e assim
   poder calcular min/max/mediana */
static int cmp_double(const void *a, const void *b)
{
    double da = *(const double *)a, db = *(const double *)b;
    return (da > db) - (da < db);
}

/*
 * Le uma matriz n x n de doubles do arquivo binario "caminho" (gerado por
 * gerar_matrizes.c) direto para o buffer M, ja alocado pelo chamador.
 * Encerra o programa se o arquivo nao existir ou estiver com tamanho
 * diferente do esperado (n*n doubles).
 */
static void carregar_matriz(const char *caminho, double *M, size_t n)
{
    FILE *f = fopen(caminho, "rb");
    if (!f) {
        fprintf(stderr, "nao consegui abrir %s (rode ./gerar_matrizes primeiro?)\n", caminho);
        exit(1);
    }
    size_t lidos = fread(M, sizeof(double), n * n, f);
    if (lidos != n * n) {
        fprintf(stderr, "arquivo %s incompleto/corrompido (lidos %zu, esperado %zu)\n",
                caminho, lidos, n * n);
        exit(1);
    }
    fclose(f);
}

int main(void)
{
    /* forca o stdout a ser "line buffered" (libera a cada \n), ao inves do
       "fully buffered" que o C usa por padrao quando nao detecta um
       terminal interativo "de verdade" ligado ao processo (acontece as
       vezes quando o .exe e lancado a partir de um script PowerShell).
       Sem isso, os printf() de progresso (rep concluida, etc) ficam
       represados num buffer interno e so aparecem na tela quando o
       programa termina - mesmo o CSV, que e outro stream, ja tendo sido
       escrito por completo antes disso. */
    setvbuf(stdout, NULL, _IOLBF, 0);

#ifdef _WIN32
    /* prioridade alta, pra reduzir interferencia de outros processos */
    SetPriorityClass(GetCurrentProcess(), HIGH_PRIORITY_CLASS);
#ifndef _OPENMP
    /* preso no nucleo 0, pra evitar que o SO migre a thread entre nucleos
       (o que atrapalha a localidade de cache). NAO fazer isso quando o
       programa usa OpenMP (dgemm_multicore.c, compilado com -fopenmp, que
       define _OPENMP): SetProcessAffinityMask vale para o processo INTEIRO,
       inclusive as threads OpenMP, e prenderia todas no mesmo nucleo -
       medido: o mesmo laco paralelo ficou ~5x mais lento (0,09s -> 0,45s). */
    SetProcessAffinityMask(GetCurrentProcess(), 1);
#endif
#endif

    /* CSV com o dado bruto: uma linha por repeticao de cada tamanho.
       Nome inclui DGEMM_NOME pra identificar qual implementacao gerou o
       arquivo (ex: resultados_naive.csv) sem precisar renomear na mao. */
    char nome_csv[64];
    snprintf(nome_csv, sizeof(nome_csv), "resultados_%s.csv", STR(DGEMM_NOME));
    FILE *csv = fopen(nome_csv, "w");
    if (!csv) {
        perror("fopen");
        return 1;
    }
    fprintf(csv, "n,rep,segundos,gflops,checksum\n");

    for (int s = 0; s < NUM_SIZES; ++s) {
        int n = SIZES[s];
        if (n > DGEMM_MAX_N) {
            printf("== n = %d pulado (DGEMM_MAX_N=%d) ==\n\n", n, DGEMM_MAX_N);
            fflush(stdout);
            continue;
        }
        size_t total = (size_t)n * (size_t)n;

        /* aloca A, B e C do tamanho atual, ALINHADOS a 32 bytes
           (_mm_malloc, nao malloc()) - as implementacoes SIMD desta pasta
           usam loads/stores alinhados, que exigem isso (endereco nao
           alinhado causa falha de protecao / crash). Realocadas a cada
           tamanho pra nao manter memoria de todos os tamanhos ao mesmo
           tempo. */
        double *A = _mm_malloc(total * sizeof(double), 32);
        double *B = _mm_malloc(total * sizeof(double), 32);
        double *C = _mm_malloc(total * sizeof(double), 32);
        if (!A || !B || !C) {
            fprintf(stderr, "falha ao alocar memoria para n=%d\n", n);
            return 1;
        }

        char caminhoA[64], caminhoB[64];
        snprintf(caminhoA, sizeof(caminhoA), "matrizes/A_%d.bin", n);
        snprintf(caminhoB, sizeof(caminhoB), "matrizes/B_%d.bin", n);

        printf("== n = %d ==\n", n);
        fflush(stdout);

        carregar_matriz(caminhoA, A, n);
        carregar_matriz(caminhoB, B, n);

        double tempos[REPS];

        for (int r = 0; r < REPS; ++r) {
            /* zera C antes de cada repeticao, ja que dgemm() ACUMULA em
               cima do que ja estiver em C (ver comentario em dgemm.h) */
            memset(C, 0, total * sizeof(double));

            double t0 = now_seconds();
            dgemm(n, A, B, C);
            double t1 = now_seconds();

            double segundos = t1 - t0;
            /* DGEMM faz 2*n^3 FLOPs no total (1 mult + 1 soma por
               elemento do produto interno, n^3 vezes) */
            double gflops = (2.0 * n * n * n) / segundos / 1e9;
            tempos[r] = segundos;

            /* avisa a cada execucao (chamada) de dgemm() que termina:
               <n>, <otimizacao>, rep<N> concluida, com tempo e GFLOP/s.
               fflush explicito: o setvbuf(_IOLBF) la no inicio do main()
               nem sempre e respeitado pelo runtime C do Windows quando o
               stdout nao esta ligado a um console de verdade - garante
               que a linha aparece na tela na hora, nao so no final. */
            printf("%d, %s, rep%d concluida: %8.4f s   %6.3f GFLOP/s\n",
                   n, STR(DGEMM_OTIMIZACAO), r + 1, segundos, gflops);
            fflush(stdout);
            /* checksum calculado DEPOIS do cronometro parar (nao entra no
               tempo medido) */
            double check = checksum_matriz(C, total);
            fprintf(csv, "%d,%d,%.9f,%.6f,%.17g\n", n, r + 1, segundos, gflops, check);
        }

        /* copia os tempos pra um array separado antes de ordenar, pra nao
           perder a ordem original (tempos[] fica intacto) */
        double ordenado[REPS];
        memcpy(ordenado, tempos, sizeof(tempos));
        qsort(ordenado, REPS, sizeof(double), cmp_double);

        double soma = 0;
        for (int r = 0; r < REPS; ++r) soma += tempos[r];
        double media = soma / REPS;
        /* REPS e par (10), entao a mediana e a media dos dois valores do
           meio do array ordenado */
        double mediana = (REPS % 2 == 0)
                              ? (ordenado[REPS/2 - 1] + ordenado[REPS/2]) / 2.0
                              : ordenado[REPS/2];

        double flops = 2.0 * n * n * n;
        /* GFLOP/s "representativo" do tamanho n: calculado a partir da
           MEDIANA DO TEMPO (nao da mediana dos GFLOP/s individuais - as
           duas contas nao dao exatamente o mesmo numero, por GFLOP/s ser
           uma funcao nao-linear do tempo). So exibido no console - nao e
           gravado em arquivo, ja que o CSV so guarda dado bruto; qualquer
           agregacao/comparacao fica por conta da planilha usada depois. */
        double gflops_mediana = flops / mediana / 1e9;
        /* desvio-padrao amostral e coeficiente de variacao (desvio/media):
           mostram se a medida e confiavel (CV de poucos % = estavel) */
        double var = 0;
        for (int r = 0; r < REPS; ++r) var += (tempos[r] - media) * (tempos[r] - media);
        double desvio = sqrt(var / (REPS - 1));
        printf("  min=%.4fs max=%.4fs media=%.4fs mediana=%.4fs desvio=%.4fs (CV=%.1f%%) | GFLOP/s (mediana)=%.3f\n\n",
               ordenado[0], ordenado[REPS-1], media, mediana, desvio,
               100.0 * desvio / media, gflops_mediana);
        fflush(stdout);

        _mm_free(A);
        _mm_free(B);
        _mm_free(C);
    }

    fclose(csv);
    printf("Resultados salvos em %s\n", nome_csv);
    return 0;
}
