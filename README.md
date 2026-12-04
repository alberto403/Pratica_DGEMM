# Pratica_DGEMM
Codigos usados para obter os resultados do trabalho

---

# PraticaDGEMM2

Segunda rodada da prática de DGEMM (Double-precision GEneral Matrix
Multiply) do Patterson & Hennessy, "Computer Organization and Design" —
capítulos 4 (SIMD, unrolling) e 5 (cache blocking). Continuação da pasta
`praticaDGEMM`, mas com as implementações **o mais fiéis possível ao código
do livro**: sem laço de tratamento de sobra, com loads/stores alinhados.

O objetivo é **analisar o desempenho de cada melhoria**
(`naive → avx → unrolled → blocked`), então o experimento foi desenhado
para que a diferença medida venha da técnica e não de outra coisa.

## Configuração atual

| | |
|---|---|
| Tamanhos (`n`) | **64, 320, 960, 1984, 4032, 8000** |
| `BLOCKSIZE` (`dgemm_blocked.c`) | **64** |
| Repetições por tamanho | **10** (`REPS` em `benchmark.c`) |
| `naive` | `dgemm_naive.c`, **-O0, -O1, -O2 e -O3**, flags padrão |
| `naive_isa` | `dgemm_naive.c`, só **-O3** com `-mavx2 -mfma`, **todos os tamanhos (até `n=8000`)** |
| `avx`, `unrolled`, `blocked` | só **-O3**, **todos com as mesmas flags `-mavx2 -mfma`** |
| `dgemm_multicore.c` | existe na pasta, mas **não entra no script**; a versão multicore medida no relatório (Seção 6) é `dgemm_multicore_bs.c`, rodada por `testes_extras.ps1 -Fase threads` |

## Como o experimento isola o efeito de cada melhoria

- **Mesmas flags nas três versões SIMD.** Antes o `avx` usava `-mavx` e as
  outras `-mavx2 -mfma`; a diferença entre `avx` e `unrolled` misturava
  "unrolling" com "o compilador ganhou FMA". Agora todas usam
  `-mavx2 -mfma`. Como `-std=c11` desliga a fusão automática de mul+add em
  FMA, o código do `avx` não muda por causa da flag (conferido no
  disassembly: 0 instruções `vfmadd`).
- **`naive_isa`.** O `naive` compilado com `-mavx2 -mfma` mostra quanto o
  compilador sozinho ganha com a ISA, e portanto quanto sobra para o código
  manual. Roda **todos os tamanhos, até `n=8000`**, como as outras versões
  (o script ainda aceita `MaxN` em `$programas` para limitar o tamanho).
- **Verificação de resultado.** `benchmark.c` grava um *checksum* de `C` em
  cada repetição (calculado fora do trecho cronometrado). O script compara
  com o do `naive -O0` (mesmo `n`) e preenche a coluna `verificacao`
  (`OK`, `DIVERGIU` ou `SEM_REF`). Sem isso, um speedup poderia vir de um
  cálculo errado. Testado: um kernel sabotado de propósito é detectado.
- **Rodadas entrelaçadas.** Os programas rápidos rodam **antes** e **depois**
  do `naive` (que leva dias). Se a rodada 1 e a rodada 2 divergirem muito, o
  ambiente mudou durante a medição (temperatura, energia, processos em
  segundo plano). A coluna `rodada` identifica cada uma.
- **Tamanhos pequenos (64 e 320).** São os mesmos da Figura 5.49 do livro:
  a matriz cabe no cache, onde o blocking não deve ajudar. Sem eles, o
  menor tamanho seria 960 e esse efeito não apareceria.

## Por que esses tamanhos

Os kernels fiéis ao livro assumem `n` múltiplo do bloco e não tratam
exceção; com `BLOCKSIZE=64`, `n` precisa ser **múltiplo de 64** (o que cobre
também 32, 16 e 4, exigidos por `blocked`, `unrolled` e `avx`). Com um `n`
que não seja, os kernels leem/escrevem fora dos limites e corrompem memória
**sem avisar**.

Além disso, `n` **não deve ser múltiplo de 512**: o passo entre colunas
(`n × 8` bytes) viraria múltiplo de 4096 bytes, o período de mapeamento do
L1 desta CPU (64 sets × 64 bytes). As colunas passariam a disputar o mesmo
set (conflict misses) — medido nesta máquina, `n=1024` ficou de 2,7× a 3,4×
mais lento que `n=1000`, e `n=992` (que evita o problema) ficou mais rápido
que os dois.

| Alvo | `n` | Múltiplo de 64 | Múltiplo de 512 |
|---|---|---|---|
| ~1000 | **960** (64×15) | sim | não |
| ~2000 | **1984** (64×31) | sim | não |
| ~4000 | **4032** (64×63) | sim | não |
| ~8000 | **8000** (64×125) | sim | não |
| pequeno | **64**, **320** | sim | não |

O efeito do cache é gradual: múltiplos de 64 concentram as colunas em
poucos sets do L1. Na prática o `blocked` quase não sente isso; o `naive` e
o `unrolled` sentem mais.

## Por que `BLOCKSIZE=64`

O livro usa 32 (bloco de 8 KB por matriz, ~24 KB no total, cabe no L1 de
32 KB). Com 64, cada bloco ocupa 32 KB por matriz (~96 KB no total): não
cabe no L1, mas cabe no L2 (256 KB). Medido nesta máquina com a versão
`praticaDGEMM` (qualquer `n`), `BLOCKSIZE=64` ficou ~5 a 10% mais rápido
que 32 em `n=2000` e `n=4000`.

## Diferenças em relação à `praticaDGEMM` original

| | `praticaDGEMM` | `PraticaDGEMM2` |
|---|---|---|
| Tamanhos | 1000/2000/4000/8000 | 64/320/960/1984/4032/8000 |
| Alocação de A/B/C | `malloc()` | `_mm_malloc(..., 32)` (alinhada) |
| Loads/stores SIMD | `_mm256_loadu_pd`/`storeu_pd` | `_mm256_load_pd`/`store_pd` (como o livro) |
| Sobra (`n` não múltiplo do bloco) | tratada (laço escalar) | **não existe** |
| Restrição de `n` | qualquer | múltiplo de 16 (unrolled) / 64 (blocked) |
| Verificação de resultado | não | checksum por repetição |

O AVX-512 do livro (6ª edição) continua **impossível**: o Intel i5-8265U só
tem AVX2+FMA. Todas as versões usam `__m256d` (4 doubles).

## Estrutura

```
Pratica_DGEMM/
├── codigo/                       # fontes em C e scripts (rodar os scripts de dentro desta pasta)
│   ├── dgemm.h                   # interface comum
│   ├── dgemm_naive.c             # baseline (idêntico ao livro)
│   ├── dgemm_avx.c               # AVX (256 bits), loads/stores alinhados
│   ├── dgemm_unrolled.c          # AVX2 + FMA + unrolling (UNROLL=4)
│   ├── dgemm_blocked.c           # + cache blocking (BLOCKSIZE=64)
│   ├── dgemm_multicore.c         # + OpenMP (fora do script)
│   ├── gerar_matrizes.c          # gera matrizes/A_<n>.bin e B_<n>.bin
│   ├── benchmark.c               # 10 repetições por tamanho, grava tempo + checksum
│   ├── benchmark_n.c, dgemm_bloco.h, dgemm_blocked_bs.c,
│   │   dgemm_multicore_bs.c, dgemm_final.c   # estudos complementares
│   ├── pipeline_dgemm2.ps1       # script único: faz tudo
│   ├── precheck_dgemm2.ps1       # pré-checagem (somente leitura) antes de rodar o pipeline
│   └── testes_extras.ps1         # estudos complementares
├── assembly/                     # assembly gerado pelo GCC (.s)
├── resultados/                   # CSV usados no relatório
│   ├── resultados_<nome>.csv         # tempos de execução (1 linha por repetição)
│   ├── tempos_compilacao_<nome>.csv  # tempos de compilação
│   ├── resultados_extra*.csv, resumo_extra*.csv   # estudos complementares
│   └── resultados_threads.csv, resumo_threads.csv # multicore: 1, 2, 4 e 8 threads (Seção 6 do relatório)
└── docs/
    └── README_EXTRAS.md          # roteiro dos estudos complementares
```

Ao rodar os scripts, os arquivos gerados (`matrizes/`, `.exe`, `pipeline_log.txt` e os CSV)
ficam em `codigo/` e não são versionados; os CSV da execução original estão em `resultados/`.
Para rodar `testes_extras.ps1` sem refazer o pipeline, copie antes
`resultados/resultados_naive.csv` para `codigo/` (o script lê o checksum de referência dele).

`<nome>` = `naive`, `naive_isa`, `avx`, `unrolled` ou `blocked`.

## Como rodar — uma única execução faz tudo

```powershell
$env:PATH = "C:\msys64\ucrt64\bin;" + $env:PATH   # se gcc não estiver no PATH
cd codigo
.\pipeline_dgemm2.ps1
```

O script, em ordem:

0. **Matrizes** — compila e roda `gerar_matrizes.c` (se faltar algum
   `matrizes/A_<n>.bin` ou `B_<n>.bin`).
1. **Tempo de compilação** — para cada programa e cada otimização dele,
   compila só o `.c` (`gcc -c`, sem linkar) 10 vezes →
   `tempos_compilacao_<nome>.csv`.
2. **Executáveis** — compila `dgemm_<nome>.c` + `benchmark.c` →
   `dgemm_naive_O0..O3.exe`, `dgemm_naive_isa_O3.exe`, `dgemm_avx_O3.exe`,
   `dgemm_unrolled_O3.exe`, `dgemm_blocked_O3.exe`.
3. **Execução**, nesta ordem: `avx`, `unrolled`, `blocked` (rodada 1) →
   `naive` e `naive_isa` → `avx`, `unrolled`, `blocked` de novo (rodada 2).
   Cada executável faz `dgemm()` **10 vezes por tamanho** e o script grava
   `resultados_<nome>.csv` **a cada executável concluído** (se o script for
   parado depois de horas, o que já terminou está salvo).
4. **Verificação** — resumo de `OK`/`DIVERGIU` por programa.

Para mudar programas, otimizações, flags ou o limite de tamanho, edite
`$programas` no topo do script.

> ⚠️ **Tempo total: pode passar de 4 dias**, quase tudo no `naive` com
> `n=8000` (na pasta original levou ~16–20 h por otimização nesse tamanho;
> são 4 otimizações), mais ~16–20 h do `naive_isa` (mesmo tamanho, 1 otimização). Os programas rápidos levam
> minutos por rodada. O script toca um beep a cada executável concluído (5
> ao fim). Mantenha o computador ligado e **sem suspensão**.

## Formato dos CSVs

Só dado bruto, 1 linha por medição — min/média/mediana/desvio ficam para a
planilha de análise (o `rep` permite descartar a 1ª repetição, que costuma
ser mais lenta).

**`resultados_<nome>.csv`**:
`n, rep, segundos, gflops, checksum, otimizacao, rodada, verificacao`

**`tempos_compilacao_<nome>.csv`**: `Otimizacao, Rep, TempoSegundos, Status`

## Sugestões para a análise (planilha)

- **Mínimo** e **mediana** das 10 repetições por (`n`, versão); o mínimo é o
  melhor estimador do desempenho sem interferência. Calcule também o
  desvio-padrão (ou CV) para mostrar a confiabilidade.
- Compare as **rodadas 1 e 2** das versões rápidas: se diferirem, houve
  deriva do ambiente.
- Ganho **incremental** (`naive_isa → avx → unrolled → blocked`) e
  **acumulado** sobre o `naive` -O3.
- GFLOP/s × `n` por versão (a curva da Figura 5.49) e % do pico teórico
  (~16 FLOPs/ciclo/núcleo com AVX2+FMA; medir o clock sustentado para
  fechar a conta).
- Só use linhas com `verificacao = OK`.

## Antes de rodar (checklist)

A execução leva **vários dias**. Qualquer coisa que a interrompa ou
perturbe (suspensão, reinício do Windows Update, pouca RAM, outro programa
disputando a CPU) estraga dias de medição, então vale gastar 15 minutos
nisso antes de começar.

### 1. Terminal e compilador

- Abra um **Windows PowerShell** fora do VS Code (não use o ISE, nem
  duplo-clique no `.ps1`, que fecha a janela ao terminar). Esse terminal
  precisa ficar **aberto durante toda a execução**.
- Prepare o ambiente e confira o compilador:
  ```powershell
  $env:PATH = "C:\msys64\ucrt64\bin;" + $env:PATH
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass   # só se der erro de política
  gcc --version
  cd codigo
  ```

### 2. Energia — o ponto mais crítico

- **Notebook na tomada** durante todo o tempo.
- **Plano de energia em Alto desempenho** (o padrão é "Equilibrado", que
  reduz o clock e distorce a medição). Configurações → Sistema → Energia.
- **Suspensão em "Nunca"** (na tomada); a tela pode apagar. Suspender
  congela o processo e corrompe a medição de tempo em andamento.
- **Tampa fechada = "Não fazer nada"** (Painel de Controle → Opções de
  Energia → Escolher a função do fechamento da tampa).
- **Windows Update: pause** (Configurações → Windows Update → Pausar). Um
  reinício automático no meio da execução perde o programa em andamento.
- **Ventilação:** use o notebook sobre superfície dura e sem tapar as
  saídas de ar. Uma execução de dias esquenta a CPU, e o superaquecimento
  derruba o clock (*throttling*) e altera os resultados.

### 3. Memória e processos

- Esta máquina tem **7,9 GB de RAM**, e `n=8000` usa **~1,5 GB** só para
  A, B e C. Se faltar RAM livre, o Windows passa a paginar e você mede o
  disco, não o algoritmo. Antes de começar, tenha **pelo menos 3 GB
  livres** (confira com o comando da seção 4).
- **Feche:** navegadores (Chrome, Edge), **VS Code** (edite o que precisar
  *antes*; o script roda no PowerShell externo), Discord, Steam, WhatsApp.
  Para Steam/Discord, saia pelo ícone da bandeja (fechar a janela só
  minimiza).
- **Pause o OneDrive** (ícone da bandeja → Pausar sincronização).
- **Pare o serviço do SQL Server** (`services.msc` → *SQL Server
  (MSSQLSERVER)* → Parar), se não for usar.
- **McAfee:** pause a varredura em tempo real, ou exclua a pasta
  `codigo` do escaneamento (o script cria `.exe` o tempo todo, e o
  antivírus escaneia cada um). Desative também varreduras agendadas para os
  dias da execução.
- Opcional, mais radical: **Inicialização Limpa** (`msconfig` → Serviços →
  ocultar os da Microsoft → desabilitar tudo; Gerenciador de Tarefas →
  Inicialização → desabilitar os de terceiros; reiniciar).

### 4. Conferir antes de dar o start — `precheck_dgemm2.ps1`

Rode a pré-checagem (somente leitura: **não altera nada** no Windows e não
fecha programas):

```powershell
.\precheck_dgemm2.ps1
```

Ela confere terminal, `gcc`, arquivos da pasta, sintaxe do pipeline, RAM
disponível (mínimo 3 GB), disco, tomada, modo de energia, suspensão,
hibernação, tampa, Windows Update (pausa e reinício pendente), programas
pesados abertos, SQL Server, McAfee, CPU ociosa e quais CSVs seriam
sobrescritos. No fim mostra o que ainda falta fazer e um veredito: **PRONTO
PARA RODAR**, **RODE COM CUIDADO** (só atenções) ou **NÃO RODE AINDA** (há
falhas). Corrija o que apontar e rode de novo até ficar pronto.

Limites: por script não dá para saber se a varredura em tempo real do
McAfee está ligada, nem o estado de "tampa fechada" em todos os planos;
esses itens aparecem como lembrete (`INFO`) para conferir na mão. A RAM
usada é a **disponível** (inclui cache liberável); o `n=8000` usa ~1,5 GB só
em A, B e C.

O disco precisa de ~1,4 GB para as matrizes (`matrizes/`, geradas
automaticamente na primeira execução).
automaticamente na primeira execução).

### 5. Pasta

- Rode sempre de dentro de `codigo/`.
- Os `resultados_*.csv` e `tempos_compilacao_*.csv` de uma execução
  anterior **são sobrescritos**. Se quiser guardá-los, copie para outra
  pasta antes.

### 6. Durante a execução

- Não use o computador para nada pesado e não deixe ele suspender.
- O script toca um beep ao fim de cada executável e grava os CSVs a cada
  um; se for interrompido (Ctrl+C, queda de energia), o que já terminou
  está salvo.
- Para acompanhar sem atrapalhar, em **outra** janela do PowerShell:
  ```powershell
  Get-Content "pipeline_log.txt" -Tail 20 -Wait
  ```
- A coluna `verificacao` dos programas rápidos fica `SEM_REF` até o
  `naive -O0` terminar (horas), porque o checksum de referência vem dele;
  depois é preenchida sozinha.

### 7. Depois de terminar

Desfaça o que mudou: plano de energia, suspensão, tampa, Windows Update,
serviço do SQL Server, McAfee e OneDrive.

## Redução de interferência no código

`benchmark.c` já eleva a prioridade do processo e prende a execução ao
núcleo 0 (exceto quando compilado com `-fopenmp`: a afinidade valeria também
para as threads OpenMP e anularia o paralelismo — medido, ~5× mais lento).

---

## Resultados (CSV) e estudos complementares

Os arquivos CSV usados no relatório estão versionados em `resultados/`:

| Arquivo | Conteúdo |
|---|---|
| `resultados_naive.csv`, `resultados_avx.csv`, `resultados_unrolled.csv`, `resultados_blocked.csv`, `resultados_naive_isa.csv` | uma linha por repetição (n, rep, segundos, gflops, checksum, otimização, rodada, verificação) |
| `tempos_compilacao_<nome>.csv` | tempos de compilação (`gcc -c`) por nível de otimização |
| `resultados_extra.csv`, `resultados_extra_n64.csv` | estudos complementares: BLOCKSIZE de 16 a 256 e tamanhos próximos de 1024 e 2048 |
| `resumo_extra.csv`, `resumo_extra_n64.csv` | resumo estatístico dos estudos complementares |
| `resultados_threads.csv`, `resumo_threads.csv` | multicore (OpenMP, `dgemm_multicore_bs.c`, BLOCKSIZE 64): 1, 2, 4 e 8 threads em n = 960, 1984, 4032 e 8000, 10 repetições (Seção 6 do relatório); gerados por `.\testes_extras.ps1 -Fase threads` |

Os estudos complementares usam `codigo/testes_extras.ps1` (descrito em `docs/README_EXTRAS.md`),
o programa de medição `benchmark_n.c` e as variantes `dgemm_bloco.h`, `dgemm_blocked_bs.c`,
`dgemm_multicore_bs.c` e `dgemm_final.c`. O assembly gerado está em `assembly/`.
Rodar os scripts de novo sobrescreve esses CSV.
