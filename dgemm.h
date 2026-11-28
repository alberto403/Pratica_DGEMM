/*
 * dgemm.h
 * -------
 * Interface comum para as implementacoes de DGEMM (Double-precision GEneral
 * Matrix Multiply): C = A * B, onde A, B e C sao matrizes quadradas n x n
 * de double.
 *
 * Convencao de armazenamento: as matrizes sao vetores 1D em ORDEM
 * COLUNA-MAIOR (column-major, como no Fortran/BLAS), ou seja, o elemento
 * (linha i, coluna j) fica na posicao M[i + j*n], NAO em M[i*n + j] (que
 * seria a ordem linha-maior usada por padrao em C/C++).
 *
 * Qualquer arquivo dgemm_*.c que implementar essa funcao (naive, com
 * blocking, com SIMD, etc.) deve seguir essa mesma convencao, para poder
 * ser trocado no lugar do outro sem mudar benchmark.c nem gerar_matrizes.c.
 *
 * IMPORTANTE nesta pasta (PraticaDGEMM2): as implementacoes SIMD aqui usam
 * loads/stores ALINHADOS (_mm256_load_pd/_mm256_store_pd), diferente da
 * pasta original (praticaDGEMM), que usava as versoes desalinhadas. Por
 * isso benchmark.c aloca A/B/C com _mm_malloc(..., 32) em vez de malloc()
 * simples - ver comentario no topo de benchmark.c.
 */
#ifndef DGEMM_H
#define DGEMM_H

/*
 * Calcula C = A * B para matrizes quadradas n x n em double.
 *
 * Parametros:
 *   n - dimensao das matrizes (todas sao n x n)
 *   A - matriz de entrada, n*n doubles, coluna-maior, ALINHADA a 32 bytes
 *   B - matriz de entrada, n*n doubles, coluna-maior, ALINHADA a 32 bytes
 *   C - matriz de saida, n*n doubles, coluna-maior, ALINHADA a 32 bytes. O
 *       chamador deve garantir que C esteja zerada antes da chamada (ou ja
 *       contenha o valor inicial desejado), pois a funcao ACUMULA em cima
 *       do que ja estiver em C (C[i][j] += ...), nao sobrescreve do zero.
 */
void dgemm(int n, double *A, double *B, double *C);

#endif
