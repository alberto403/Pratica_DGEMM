/*
 * dgemm_naive.c
 * -------------
 * Implementacao "ingenua" (naive) de C = A * B: tres loops aninhados, sem
 * nenhuma otimizacao de cache (blocking/tiling), sem SIMD e sem paralelismo.
 * Serve como BASELINE pra comparar com as versoes otimizadas desta pasta.
 * Identica a versao do livro - nao usa SIMD nem depende de alinhamento ou
 * de n ser multiplo de nada, entao nao precisou de nenhuma adaptacao.
 *
 * Complexidade: O(n^3) multiplicacoes-e-somas, ou seja, 2*n^3 FLOPs no total
 * (1 multiplicacao + 1 soma por iteracao do loop mais interno).
 *
 * ATENCAO ao desempenho: o acesso a A[i+k*n] no loop mais interno (variando
 * k) pula de n*8 bytes a cada iteracao - stride grande, muito cache miss.
 * Os tamanhos desta pasta (960/1984/4032/8000) sao multiplos de 64 mas nao
 * de 512, para evitar o pior caso: com n multiplo de 512 o stride entre
 * colunas (n*8 bytes) vira multiplo do periodo de mapeamento do L1 (4096
 * bytes), e varias linhas de cache disputam o mesmo "set" (conflict misses)
 * - ver README.md.
 */
#include "dgemm.h"

void dgemm (int n, double* A, double* B, double* C)
{
    /* i percorre as linhas de C, j percorre as colunas de C */
    for (int i = 0; i < n; ++i)
        for (int j = 0; j < n; ++j)
        {
            /* acumula o produto interno da linha i de A com a coluna j de B
               num registrador local (cij) em vez de escrever em C a cada
               passo do loop k — evita reler/regravar C[i][j] da memoria
               n vezes */
            double cij = C[i+j*n]; /* cij = C[i][j] */
            for (int k = 0; k < n; k++)
                cij += A[i+k*n] * B[k+j*n]; /* cij += A[i][k]*B[k][j] */
            C[i+j*n] = cij; /* C[i][j] = cij */
        }
}
