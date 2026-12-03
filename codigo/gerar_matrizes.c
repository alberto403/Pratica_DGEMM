/*
 * gerar_matrizes.c
 * ----------------
 * Gera as matrizes de entrada (A e B) usadas pelo benchmark.c e salva cada
 * uma em disco num arquivo binario "cru": n*n valores double em sequencia,
 * sem cabecalho e sem metadados (o benchmark.c ja sabe o n de cada arquivo
 * pelo nome do arquivo). Como os valores sao aleatorios uniformes, a ordem
 * de armazenamento (linha-maior ou coluna-maior) nao importa aqui — o que
 * importa e que benchmark.c leia os mesmos n*n valores na mesma ordem em
 * que foram escritos, e trate isso como coluna-maior (ver dgemm.h).
 *
 * Roda uma vez antes do benchmark: gera A_<n>.bin e B_<n>.bin dentro da
 * pasta matrizes/, para cada tamanho em SIZES.
 *
 * PraticaDGEMM2: tamanhos 64/320/960/1984/4032/8000 (os 4 maiores sao os multiplos de 64 mais
 * proximos de 1000/2000/4000/8000 que nao sao multiplos de 512 (ver
 * README.md). Como todos sao multiplos de 64 (BLOCKSIZE das versoes
 * blocked/multicore), as implementacoes SIMD podem seguir o livro do
 * Patterson & Hennessy sem loop de sobra.
 *
 * Seed fixa (srand(42)): garante que os mesmos numeros "aleatorios" sejam
 * gerados toda vez que este programa rodar, pra tornar o benchmark
 * reprodutivel (mesmos dados de entrada em toda comparacao entre versoes
 * do dgemm).
 */
#include <stdio.h>
#include <stdlib.h>

/* tamanhos de matriz (n x n) para os quais serao geradas A e B */
static const int SIZES[] = {64, 320, 960, 1984, 4032, 8000};
#define NUM_SIZES 6

/*
 * Aloca uma matriz n x n, preenche com numeros aleatorios em [0, 1) e
 * grava tudo em "caminho" como double binario bruto (n*n * 8 bytes).
 */
static void gerar_e_salvar(const char *caminho, size_t n)
{
    double *M = malloc(n * n * sizeof(double));
    if (!M) { fprintf(stderr, "falha ao alocar\n"); exit(1); }

    for (size_t i = 0; i < n * n; ++i)
        M[i] = (double)rand() / RAND_MAX;

    FILE *f = fopen(caminho, "wb");
    if (!f) { perror("fopen"); exit(1); }
    fwrite(M, sizeof(double), n * n, f);
    fclose(f);

    free(M);
}

int main(void)
{
    srand(42); /* seed fixa: mesma sequencia de numeros sempre que voce rodar isto */

    /* para cada tamanho, gera um par de arquivos matrizes/A_<n>.bin e
       matrizes/B_<n>.bin (a pasta matrizes/ precisa existir antes de
       rodar este programa) */
    for (int s = 0; s < NUM_SIZES; ++s) {
        int n = SIZES[s];
        char caminhoA[64], caminhoB[64];
        snprintf(caminhoA, sizeof(caminhoA), "matrizes/A_%d.bin", n);
        snprintf(caminhoB, sizeof(caminhoB), "matrizes/B_%d.bin", n);

        printf("gerando n=%d...\n", n);
        gerar_e_salvar(caminhoA, n);
        gerar_e_salvar(caminhoB, n);
    }

    printf("pronto.\n");
    return 0;
}
