/*
 * benchmark_n.c
 * -------------
 * Benchmark FLEXIVEL para os testes extras (testes_extras.ps1): igual em
 * espirito a benchmark.c (mesmo cronometro, mesmo checksum, mesmas 10
 * repeticoes), mas:
 *
 *   - os tamanhos n vem da LINHA DE COMANDO (qualquer inteiro, nao so os
 *     6 fixos de benchmark.c), ex: benchmark_n.exe 960 1000 1023 1024 1025
 *   - os dados de TODAS as variantes vao para UM unico CSV (anexa linhas),
 *     com as colunas variante e threads, para comparar blocksizes e
 *     numeros de threads no mesmo arquivo
 *   - verifica o resultado contra uma referencia naive (checksum) quando n
 *     for pequeno o bastante, e guarda o checksum de referencia em
 *     matrizes/ref_<n>_<a|g>.chk para nao recalcula-lo a cada execucao
 *
 * Uso:   benchmark_n.exe [-r REPS] [-o arquivo.csv] [-v MAXN_VERIF] n1 n2 ...
 *   -r  repeticoes por tamanho (padrao 10, igual a benchmark.c)
 *   -o  CSV de saida, aberto em modo ANEXAR (padrao resultados_extra.csv)
 *   -v  maior n cuja referencia naive e calculada se ainda nao estiver em
 *       cache (padrao 2048; o naive em n=4032 leva ~8 min, em 8000 horas)
 *
 * DADOS DE ENTRADA: se existirem matrizes/A_<n>.bin e B_<n>.bin (gerados por
 * gerar_matrizes.c: 64, 320, 960, 1984, 4032, 8000), sao usados - assim os
 * resultados sao comparaveis com os do relatorio (mesmas matrizes, mesmos
 * checksums). Para os demais n, as matrizes sao geradas na hora, de forma
 * deterministica (srand(42 + n), valores em [0,1]); coluna "origem" =
 * arquivo | gerada.
 *
 * Alocacao alinhada a 32 bytes (como benchmark.c), embora as variantes
 * novas usem loads nao alinhados nas matrizes de entrada.
 *
 * Variante: DGEMM_NOME (-DDGEMM_NOME=blocked_bs128, sem aspas). Threads:
 * omp_get_max_threads() se compilado com -fopenmp (controlado por
 * OMP_NUM_THREADS), senao 1 - e o processo e preso ao nucleo 0, como em
 * benchmark.c; com OpenMP NAO se prende (anularia o paralelismo).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>
#include <immintrin.h>
#include "dgemm.h"
#ifdef _OPENMP
#include <omp.h>
#endif
#ifdef _WIN32
#include <windows.h>
#endif

#ifndef DGEMM_NOME
#define DGEMM_NOME dgemm
#endif
#define STR_HELPER(x) #x
#define STR(x) STR_HELPER(x)

static double checksum_matriz(const double *C, size_t total)
{
    long double soma = 0.0L;
    for (size_t i = 0; i < total; ++i)
        soma += (long double)C[i] * (long double)(1 + (i % 1021));
    return (double)soma;
}

static double now_seconds(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec + (double)t.tv_nsec / 1e9;
}

static int cmp_double(const void *a, const void *b)
{
    double da = *(const double *)a, db = *(const double *)b;
    return (da > db) - (da < db);
}

/* le n*n doubles de um arquivo; devolve 1 se leu tudo, 0 se nao existe/incompleto */
static int ler_arquivo(const char *caminho, double *M, size_t n)
{
    FILE *f = fopen(caminho, "rb");
    if (!f) return 0;
    size_t lidos = fread(M, sizeof(double), n * n, f);
    fclose(f);
    return lidos == n * n;
}

/* referencia: naive de 3 lacos (C = A*B, coluna-maior); C ja zerada nao importa, e sobrescrita */
static void dgemm_ref(int n, const double *A, const double *B, double *C)
{
    for (int j = 0; j < n; ++j)
        for (int i = 0; i < n; ++i) {
            double cij = 0.0;
            for (int k = 0; k < n; ++k)
                cij += A[i + (size_t)k * n] * B[k + (size_t)j * n];
            C[i + (size_t)j * n] = cij;
        }
}

int main(int argc, char **argv)
{
    setvbuf(stdout, NULL, _IOLBF, 0);

    int reps = 10, max_verif = 2048;
    const char *saida = "resultados_extra.csv";
    int tamanhos[64], nt_tam = 0;
    for (int a = 1; a < argc; ++a) {
        if (!strcmp(argv[a], "-r") && a + 1 < argc) reps = atoi(argv[++a]);
        else if (!strcmp(argv[a], "-o") && a + 1 < argc) saida = argv[++a];
        else if (!strcmp(argv[a], "-v") && a + 1 < argc) max_verif = atoi(argv[++a]);
        else if (atoi(argv[a]) > 0 && nt_tam < 64) tamanhos[nt_tam++] = atoi(argv[a]);
        else { fprintf(stderr, "argumento invalido: %s\n", argv[a]); return 1; }
    }
    if (nt_tam == 0 || reps < 1 || reps > 1000) {
        fprintf(stderr, "uso: %s [-r REPS] [-o arquivo.csv] [-v MAXN_VERIF] n1 n2 ...\n", argv[0]);
        return 1;
    }

#ifdef _WIN32
    SetPriorityClass(GetCurrentProcess(), HIGH_PRIORITY_CLASS);
#ifndef _OPENMP
    SetProcessAffinityMask(GetCurrentProcess(), 1);
#endif
#endif

    int threads = 1;
#ifdef _OPENMP
    threads = omp_get_max_threads();
#endif

    /* CSV em modo anexar; cabecalho so se o arquivo ainda nao existe/esta vazio */
    FILE *csv = fopen(saida, "a+");
    if (!csv) { perror("fopen"); return 1; }
    fseek(csv, 0, SEEK_END);
    if (ftell(csv) == 0)
        fprintf(csv, "variante,threads,n,rep,segundos,gflops,checksum,origem,verificacao\n");

    double *tempos = malloc(sizeof(double) * reps), *ord = malloc(sizeof(double) * reps);
    for (int s = 0; s < nt_tam; ++s) {
        const int n = tamanhos[s];
        const size_t total = (size_t)n * (size_t)n;
        double *A = _mm_malloc(total * sizeof(double), 32);
        double *B = _mm_malloc(total * sizeof(double), 32);
        double *C = _mm_malloc(total * sizeof(double), 32);
        if (!A || !B || !C) { fprintf(stderr, "falha ao alocar n=%d\n", n); return 1; }

        char pa[64], pb[64];
        snprintf(pa, sizeof pa, "matrizes/A_%d.bin", n);
        snprintf(pb, sizeof pb, "matrizes/B_%d.bin", n);
        const int de_arquivo = ler_arquivo(pa, A, n) && ler_arquivo(pb, B, n);
        if (!de_arquivo) {
            srand(42u + (unsigned)n);
            for (size_t i = 0; i < total; ++i) A[i] = (double)rand() / RAND_MAX;
            for (size_t i = 0; i < total; ++i) B[i] = (double)rand() / RAND_MAX;
        }
        const char *origem = de_arquivo ? "arquivo" : "gerada";

        /* checksum de referencia (cache em disco; recalcula so se n <= max_verif) */
        char pref[96];
        snprintf(pref, sizeof pref, "matrizes/ref_%d_%c.chk", n, de_arquivo ? 'a' : 'g');
        double ref = NAN;
        FILE *fr = fopen(pref, "r");
        if (fr) { if (fscanf(fr, "%lf", &ref) != 1) ref = NAN; fclose(fr); }
        if (isnan(ref) && n <= max_verif) {
            printf("n=%d: calculando referencia naive (uma vez)...\n", n);
            fflush(stdout);
            dgemm_ref(n, A, B, C);
            ref = checksum_matriz(C, total);
            fr = fopen(pref, "w");
            if (fr) { fprintf(fr, "%.17g\n", ref); fclose(fr); }
        }

        printf("== %s, threads=%d, n=%d (%s) ==\n", STR(DGEMM_NOME), threads, n, origem);
        fflush(stdout);   /* fflush explicito: com stdout num pipe (script PowerShell) o runtime do Windows nao faz line-buffering */
        for (int r = 0; r < reps; ++r) {
            memset(C, 0, total * sizeof(double));
            double t0 = now_seconds();
            dgemm(n, A, B, C);
            double t1 = now_seconds();
            double seg = t1 - t0;
            double gf = 2.0 * n * n * n / seg / 1e9;
            tempos[r] = seg;
            double chk = checksum_matriz(C, total);
            const char *ver = "SEM_REF";
            if (!isnan(ref)) {
                double dif = fabs(chk - ref) / fmax(fabs(ref), 1e-300);
                ver = dif < 1e-9 ? "OK" : "DIVERGIU";
            }
            printf("%d, %s, rep%d/%d: %9.4f s  %7.3f GFLOP/s  %s\n", n, STR(DGEMM_NOME), r + 1, reps, seg, gf, ver);
            fflush(stdout);
            fprintf(csv, "%s,%d,%d,%d,%.9f,%.6f,%.17g,%s,%s\n", STR(DGEMM_NOME), threads, n, r + 1, seg, gf, chk, origem, ver);
            fflush(csv);
        }
        memcpy(ord, tempos, sizeof(double) * reps);
        qsort(ord, reps, sizeof(double), cmp_double);
        double soma = 0;
        for (int r = 0; r < reps; ++r) soma += tempos[r];
        double media = soma / reps;
        double med = (reps % 2 == 0) ? (ord[reps / 2 - 1] + ord[reps / 2]) / 2.0 : ord[reps / 2];
        printf("  min=%.4fs max=%.4fs media=%.4fs mediana=%.4fs | GFLOP/s (mediana)=%.3f\n\n",
               ord[0], ord[reps - 1], media, med, 2.0 * n * n * n / med / 1e9);
        fflush(stdout);

        _mm_free(A); _mm_free(B); _mm_free(C);
    }
    fclose(csv);
    free(tempos); free(ord);
    printf("Resultados anexados em %s\n", saida);
    return 0;
}
