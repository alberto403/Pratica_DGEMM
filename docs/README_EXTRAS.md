# Testes extras (PraticaDGEMM2)

Arquivos novos; **nao alteram** os programas nem os CSVs do pipeline original.

| Arquivo | O que e |
|---|---|
| `dgemm_bloco.h` | kernel compartilhado: blocking + AVX2/FMA + unrolling (como `dgemm_blocked.c`), com `BLOCKSIZE` por `-D` e **n qualquer** (bordas recortadas, loads nao alinhados) |
| `dgemm_blocked_bs.c` | blocked de 1 thread usando o kernel acima (BLOCKSIZE 16, 32, 64, 128, 256) |
| `dgemm_multicore_bs.c` | multicore (OpenMP): os blocos de C `(sj, si)` viram `collapse(2)` + `schedule(dynamic)`; cada bloco pertence a uma thread, sem corrida |
| `dgemm_final.c` | **todas as melhorias**: micro-kernel 8x6 em registradores (12 acumuladores, FMA) + blocking em niveis (`NC` no L3, `MC` no L2, `KC` no L1) + multicore. Sem empacotamento |
| `benchmark_n.c` | benchmark com `n` na linha de comando, 10 repeticoes, CSV unico (anexa), verificacao por checksum |
| `testes_extras.ps1` | compila e roda tudo, gera `resultados_extra.csv` e `resumo_extra.csv` |

## Uso

```powershell
.\testes_extras.ps1                  # TUDO: fases bs + n64 + n1k2k + multicore (~1h10)
.\testes_extras.ps1 -Fase bs         # so BLOCKSIZE
.\testes_extras.ps1 -Fase n64        # so n = 896, 1024, 1088, 1152
.\testes_extras.ps1 -Fase multicore  # so 1, 2, 4 e 8 threads
.\testes_extras.ps1 -Fase n1k2k      # so n = 1024, 1088, 2048, 2112 (~40 min; -Reps 5 ~20 min)
.\testes_extras.ps1 -Fase threads    # multicore_bs64: 1, 2, 4 e 8 threads x n = 960, 1984, 4032, 8000 (~30 min; -Reps 5 ~15 min)
                                     # grava resultados_threads.csv e resumo_threads.csv (nao entra em 'todos')
```

Compilacao manual de uma variante:

```powershell
gcc -std=c11 -O3 -mavx2 -mfma -DBLOCKSIZE=128 -DDGEMM_NOME=blocked_bs128 -o dgemm_blocked_bs128.exe dgemm_blocked_bs.c benchmark_n.c
gcc -std=c11 -O3 -mavx2 -mfma -fopenmp -DDGEMM_NOME=final -o dgemm_final.exe dgemm_final.c benchmark_n.c
$env:OMP_NUM_THREADS = 4; .\dgemm_final.exe -r 10 -o resultados_extra.csv 896 1024 1088 1152
```

## Parametros do `dgemm_final.c`

`-DMC=72 -DKC=256 -DNC=1536` (valores iniciais para L1d 32 KiB / L2 256 KiB / L3 6 MiB; MC multiplo de 8).
Para estudar a sensibilidade, recompile mudando um parametro por vez.

## Conta teorica (livro, secao 5.15): `3 * BLOCKSIZE^2 * 8` bytes

| BLOCKSIZE | 3 blocos | cabe em |
|---|---|---|
| 16 | 6 KiB | L1 |
| 32 | 24 KiB | L1 (valor do livro) |
| 64 | 96 KiB | L2 |
| 128 | 384 KiB | L3 |
| 256 | 1,5 MiB | L3 |
