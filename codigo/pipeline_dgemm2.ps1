# pipeline_dgemm2.ps1
# Script UNICO: uma execucao faz a atividade inteira desta pasta.
#
#   0) GERAR MATRIZES   - compila e roda gerar_matrizes.c (matrizes/A_<n>.bin
#                         e B_<n>.bin para os tamanhos em $tamanhos), se
#                         ainda nao existirem.
#   1) MEDIR COMPILACAO - pra cada programa, compila so o .c (gcc -c, sem
#                         linkar) 10 vezes por otimizacao ->
#                         tempos_compilacao_<nome>.csv.
#   2) COMPILAR         - compila o executavel completo (dgemm_*.c +
#                         benchmark.c) de cada programa x otimizacao.
#   3) EXECUTAR         - roda cada executavel; o benchmark.c executa dgemm()
#                         10 vezes por tamanho e mede cada repeticao. O
#                         script junta tudo em resultados_<nome>.csv
#                         (1 linha por repeticao, gravado a cada executavel
#                         concluido - nada se perde se o script for parado).
#
# PROGRAMAS (ver $programas):
#   naive      dgemm_naive.c     -O0, -O1, -O2, -O3   (flags padrao, sem SIMD)
#   naive_isa  dgemm_naive.c     so -O3 com -mavx2 -mfma, todos os tamanhos (ate 8000)
#                                (quanto o compilador sozinho ganha com a ISA)
#   avx        dgemm_avx.c       so -O3, -mavx2 -mfma
#   unrolled   dgemm_unrolled.c  so -O3, -mavx2 -mfma
#   blocked    dgemm_blocked.c   so -O3, -mavx2 -mfma
# (dgemm_multicore.c existe na pasta, mas NAO entra neste script.)
#
# COMPARACAO JUSTA: avx/unrolled/blocked usam EXATAMENTE as mesmas flags
# (-mavx2 -mfma), entao a diferenca entre eles vem da tecnica, nao da ISA
# habilitada. -std=c11 desliga a fusao automatica mul+add em FMA, entao o
# codigo do avx nao ganha FMA so por causa da flag.
#
# ORDEM DE EXECUCAO (entrelacada, pra detectar deriva termica/ambiente):
#   rodada 1 dos programas rapidos (avx, unrolled, blocked) -> naive e
#   naive_isa (horas/dias) -> rodada 2 dos programas rapidos. Se os numeros
#   da rodada 1 e da 2 diferirem muito, o ambiente mudou durante a medicao.
#   A coluna "rodada" do CSV diz de qual rodada cada linha veio.
#
# VERIFICACAO: benchmark.c grava um checksum de C a cada repeticao. O script
# compara com o checksum do naive -O0 (mesmo n) e preenche a coluna
# "verificacao" (OK / DIVERGIU / SEM_REF).
#
# TEMPO TOTAL: dominado pelo naive com n=8000 (~16 a 20 h por otimizacao na
# pasta original; 4 otimizacoes ~ 3 dias) + naive_isa ate n=8000 (~16 a 20 h).
# Os programas rapidos levam minutos por rodada.
#
# Saida de cada executavel tambem vai para pipeline_log.txt.
# Rode de dentro desta pasta:  .\pipeline_dgemm2.ps1

# tamanhos das matrizes - devem bater com SIZES em benchmark.c e
# gerar_matrizes.c. Todos multiplos de 64 (BLOCKSIZE de dgemm_blocked.c) e
# nenhum multiplo de 512 (evita conflito de cache no L1). 64 e 320 sao
# pequenos (cabem no cache) e iguais aos da Figura 5.49 do livro.
$tamanhos = @(64, 320, 960, 1984, 4032, 8000)

$FLAGS_SIMD = @("-mavx2", "-mfma")

# Grupo "rapido" roda antes E depois do grupo "naive" (ver ORDEM acima).
# MaxN (opcional, nenhum programa usa hoje) vira -DDGEMM_MAX_N: o benchmark pula tamanhos maiores.
$programas = @(
    @{ Nome = "avx";       Arquivo = "dgemm_avx.c";      Otimizacoes = @("-O3"); Flags = $FLAGS_SIMD; Grupo = "rapido" },
    @{ Nome = "unrolled";  Arquivo = "dgemm_unrolled.c"; Otimizacoes = @("-O3"); Flags = $FLAGS_SIMD; Grupo = "rapido" },
    @{ Nome = "blocked";   Arquivo = "dgemm_blocked.c";  Otimizacoes = @("-O3"); Flags = $FLAGS_SIMD; Grupo = "rapido" },
    @{ Nome = "naive";     Arquivo = "dgemm_naive.c";    Otimizacoes = @("-O0", "-O1", "-O2", "-O3"); Flags = @(); Grupo = "naive" },
    @{ Nome = "naive_isa"; Arquivo = "dgemm_naive.c";    Otimizacoes = @("-O3"); Flags = $FLAGS_SIMD; Grupo = "naive" }
)

# 2 = programas rapidos rodam antes e depois do naive; 1 = so antes
$RODADAS_RAPIDOS = 2

# repeticoes da medicao de tempo de COMPILACAO (etapa 1). As 10 repeticoes
# de dgemm() por tamanho ficam em benchmark.c (#define REPS 10).
$REPS_COMPILACAO = 10

# tolerancia relativa da verificacao de checksum (diferenca de ordem de
# soma / FMA fica em ~1e-15; 1e-9 so pega erro de verdade)
$TOLERANCIA_CHECKSUM = 1e-9

$LOG = "pipeline_log.txt"
$inv = [System.Globalization.CultureInfo]::InvariantCulture

# --- funcoes auxiliares --------------------------------------------------

function Write-Log {
    param([string]$Mensagem, [string]$Cor = "")
    if ($Cor) { Write-Host $Mensagem -ForegroundColor $Cor } else { Write-Host $Mensagem }
    Add-Content -Path $LOG -Value $Mensagem -Encoding UTF8
}

function Get-Median {
    param([double[]]$Valores)
    $ordenados = $Valores | Sort-Object
    $n = $ordenados.Count
    if ($n % 2 -eq 0) {
        return ($ordenados[$n / 2 - 1] + $ordenados[$n / 2]) / 2.0
    } else {
        return $ordenados[[math]::Floor($n / 2)]
    }
}

function Show-Concluido {
    param([string]$Mensagem, [int]$Beeps = 1)
    Write-Log "`n>>> $Mensagem ($(Get-Date -Format 'HH:mm:ss')) <<<" "Green"
    for ($i = 0; $i -lt $Beeps; $i++) {
        [console]::beep(880, 250)
        Start-Sleep -Milliseconds 120
    }
}

# acumulador de linhas de resultado de cada programa (nome -> ArrayList)
$acum = @{}
foreach ($p in $programas) { $acum[$p.Nome] = New-Object System.Collections.ArrayList }

# Preenche "verificacao" em todas as linhas (referencia = checksum do naive
# -O0, repeticao 1, por n) e regrava todos os resultados_<nome>.csv.
function Save-Resultados {
    $ref = @{}
    foreach ($r in $acum["naive"]) {
        if ($r.otimizacao -eq "O0" -and $r.rep -eq "1") {
            $ref[[int]$r.n] = [double]::Parse($r.checksum, $inv)
        }
    }
    foreach ($nome in $acum.Keys) {
        if ($acum[$nome].Count -eq 0) { continue }
        foreach ($r in $acum[$nome]) {
            $n = [int]$r.n
            if (-not $ref.ContainsKey($n)) { $r.verificacao = "SEM_REF"; continue }
            $c = [double]::Parse($r.checksum, $inv)
            $dif = [math]::Abs($c - $ref[$n]) / [math]::Max([math]::Abs($ref[$n]), 1e-300)
            $r.verificacao = if ($dif -lt $TOLERANCIA_CHECKSUM) { "OK" } else { "DIVERGIU" }
        }
        $acum[$nome] | Export-Csv -Path "resultados_$nome.csv" -NoTypeInformation -Encoding UTF8
    }
}

$inicioPipeline = Get-Date
Add-Content -Path $LOG -Value "`n===== pipeline iniciado em $inicioPipeline =====" -Encoding UTF8

# =========================================================================
# ETAPA 0: gerar as matrizes de entrada
# =========================================================================
Write-Log "`n=== ETAPA 0: matrizes ($($tamanhos -join ', ')) ===" "Cyan"

if (-not (Test-Path "matrizes")) {
    New-Item -ItemType Directory -Path "matrizes" | Out-Null
}

$precisaGerar = $false
foreach ($n in $tamanhos) {
    if (-not (Test-Path "matrizes/A_$n.bin") -or -not (Test-Path "matrizes/B_$n.bin")) {
        $precisaGerar = $true
    }
}

if ($precisaGerar) {
    Remove-Item "gerar_matrizes.exe" -ErrorAction SilentlyContinue
    gcc -std=c11 -O2 -Wall -Wextra -o gerar_matrizes.exe gerar_matrizes.c
    if (-not (Test-Path "gerar_matrizes.exe")) {
        Write-Log "ERRO: falha ao compilar gerar_matrizes.c - abortando." "Red"
        exit 1
    }
    & ".\gerar_matrizes.exe"
    if ($LASTEXITCODE -ne 0) {
        Write-Log "ERRO: gerar_matrizes.exe falhou (codigo $LASTEXITCODE) - abortando." "Red"
        exit 1
    }
} else {
    Write-Log "Matrizes ja existem, pulando geracao."
}

Show-Concluido -Mensagem "Matrizes prontas" -Beeps 1

# =========================================================================
# ETAPAS 1 e 2 (todos os programas, antes de qualquer execucao)
# =========================================================================
foreach ($prog in $programas) {
    $nome = $prog.Nome
    $arquivo = $prog.Arquivo
    $otimizacoes = @($prog.Otimizacoes)
    $extra = @($prog.Flags)
    $defMax = @()
    if ($prog.ContainsKey("MaxN")) { $defMax = @("-DDGEMM_MAX_N=$($prog.MaxN)") }

    if (-not (Test-Path $arquivo)) {
        Write-Log "AVISO: $arquivo nao encontrado, pulando '$nome'." "Yellow"
        $prog.Ok = $false
        continue
    }
    $prog.Ok = $true

    Write-Log "`n########## $nome  ($arquivo, otimizacoes: $($otimizacoes -join ' '), flags: $($extra -join ' ')) ##########" "Magenta"

    # ---------------- ETAPA 1: tempo de compilacao (so o .c, sem link) ----
    Write-Log "`n=== ETAPA 1/3: tempo de compilacao ($nome) ===" "Cyan"

    $objTemp = "_tmp_$nome.o"
    $bruto = @()

    foreach ($opt in $otimizacoes) {
        Write-Log "`n== $nome $opt (so compilacao, sem link) =="
        $tempos = @()

        for ($rep = 1; $rep -le $REPS_COMPILACAO; $rep++) {
            Remove-Item $objTemp -ErrorAction SilentlyContinue
            $tempo = Measure-Command {
                gcc -std=c11 $opt -Wall -Wextra @extra -c -o $objTemp $arquivo
            }

            $status = if (Test-Path $objTemp) { "OK" } else { "FALHOU" }
            $segundos = $tempo.TotalSeconds
            $tempos += $segundos

            $bruto += [PSCustomObject]@{
                Otimizacao    = $opt
                Rep           = $rep
                TempoSegundos = [math]::Round($segundos, 4)
                Status        = $status
            }

            Write-Log ("  rep {0,2}: {1,8:N4}s  {2}" -f $rep, $segundos, $status)
        }

        $min = ($tempos | Measure-Object -Minimum).Minimum
        $max = ($tempos | Measure-Object -Maximum).Maximum
        $media = ($tempos | Measure-Object -Average).Average
        $mediana = Get-Median -Valores $tempos
        Write-Log ("  min={0:N4}s max={1:N4}s media={2:N4}s mediana={3:N4}s" -f $min, $max, $media, $mediana)
    }

    Remove-Item $objTemp -ErrorAction SilentlyContinue
    $bruto | Export-Csv -Path "tempos_compilacao_$nome.csv" -NoTypeInformation -Encoding UTF8
    Write-Log "`nTempos de compilacao salvos em tempos_compilacao_$nome.csv"

    # ---------------- ETAPA 2: executaveis completos (1x por otimizacao) --
    Write-Log "`n=== ETAPA 2/3: compilando executaveis ($nome) ===" "Cyan"

    foreach ($opt in $otimizacoes) {
        $otim = $opt.Substring(1)
        $exe = "dgemm_$nome`_$otim.exe"
        Remove-Item $exe -ErrorAction SilentlyContinue

        # -DDGEMM_NOME=<nome>_tmp: o benchmark grava resultados_<nome>_tmp.csv
        # (arquivo temporario de cada execucao; o resultados_<nome>.csv
        # consolidado e gravado por este script).
        gcc -std=c11 $opt -Wall -Wextra "-DDGEMM_NOME=$nome`_tmp" "-DDGEMM_OTIMIZACAO=$otim" @defMax @extra -o $exe $arquivo benchmark.c

        $ok = Test-Path $exe
        $cor = if ($ok) { "Green" } else { "Red" }
        Write-Log ("{0,-12} {1,-6} -> {2,-26} {3}" -f $nome, $opt, $exe, $(if ($ok) { "OK" } else { "FALHOU" })) $cor
    }
}

# =========================================================================
# ETAPA 3: executar (10 repeticoes por tamanho) e consolidar
# =========================================================================
function Invoke-Execucao {
    param($prog, [int]$Rodada)

    $nome = $prog.Nome
    $tmpCsv = "resultados_$nome`_tmp.csv"

    foreach ($opt in @($prog.Otimizacoes)) {
        $otim = $opt.Substring(1)
        $exe = "dgemm_$nome`_$otim.exe"

        if (-not (Test-Path $exe)) {
            Write-Log "AVISO: $exe nao encontrado (a etapa 2 falhou?). Pulando." "Yellow"
            continue
        }

        # remove o CSV temporario anterior: se este .exe falhar antes de
        # gravar, nao se le por engano o resultado de outra execucao
        Remove-Item $tmpCsv -ErrorAction SilentlyContinue

        Write-Log "`n--- Rodando $exe, rodada $Rodada ($(Get-Date -Format 'HH:mm:ss')) ---" "Cyan"
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        # saida do .exe em tempo real na tela e no log. NAO usa
        # Measure-Command (ele descarta a saida do bloco).
        & ".\$exe" | ForEach-Object { Write-Host $_; Add-Content -Path $LOG -Value $_ -Encoding UTF8 }
        $codigo = $LASTEXITCODE
        $sw.Stop()
        Write-Log "Tempo total de execucao ($nome $otim, rodada $Rodada): $([math]::Round($sw.Elapsed.TotalSeconds, 2)) s"

        if ($codigo -ne 0) {
            Write-Log "ERRO: $exe terminou com codigo $codigo - resultados descartados." "Red"
            continue
        }
        if (-not (Test-Path $tmpCsv)) {
            Write-Log "AVISO: $tmpCsv nao foi gerado por $exe" "Yellow"
            continue
        }

        foreach ($linha in (Import-Csv $tmpCsv)) {
            $linha | Add-Member -NotePropertyName "otimizacao"  -NotePropertyValue $otim
            $linha | Add-Member -NotePropertyName "rodada"      -NotePropertyValue $Rodada
            $linha | Add-Member -NotePropertyName "verificacao" -NotePropertyValue ""
            [void]$acum[$nome].Add($linha)
        }
        Remove-Item $tmpCsv -ErrorAction SilentlyContinue

        # grava tudo ja (e refaz a verificacao): se o script for parado
        # depois de horas, o que ja terminou esta salvo
        Save-Resultados
        Show-Concluido -Mensagem "Terminou: $exe (rodada $Rodada) - dados salvos" -Beeps 1
    }
}

Write-Log "`n=== ETAPA 3/3: executando ===" "Cyan"
Write-Log "Ordem: programas rapidos (rodada 1) -> naive/naive_isa -> programas rapidos (rodada 2)" "Yellow"

$ativos = $programas | Where-Object { $_.Ok }
$rapidos = @($ativos | Where-Object { $_.Grupo -eq "rapido" })
$naives  = @($ativos | Where-Object { $_.Grupo -eq "naive" })

foreach ($p in $rapidos) { Invoke-Execucao -prog $p -Rodada 1 }
foreach ($p in $naives)  { Invoke-Execucao -prog $p -Rodada 1 }
if ($RODADAS_RAPIDOS -ge 2) {
    foreach ($p in $rapidos) { Invoke-Execucao -prog $p -Rodada 2 }
}

# =========================================================================
# Resumo da verificacao
# =========================================================================
Write-Log "`n=== VERIFICACAO DOS RESULTADOS (checksum vs naive -O0) ===" "Cyan"
$haDivergencia = $false
foreach ($p in $ativos) {
    $linhas = $acum[$p.Nome]
    if ($linhas.Count -eq 0) { Write-Log ("{0,-10} sem dados" -f $p.Nome) "Yellow"; continue }
    $ok  = @($linhas | Where-Object { $_.verificacao -eq "OK" }).Count
    $div = @($linhas | Where-Object { $_.verificacao -eq "DIVERGIU" }).Count
    $sr  = @($linhas | Where-Object { $_.verificacao -eq "SEM_REF" }).Count
    $cor = if ($div -gt 0) { "Red" } elseif ($sr -gt 0) { "Yellow" } else { "Green" }
    if ($div -gt 0) { $haDivergencia = $true }
    Write-Log ("{0,-10} {1,4} linhas: {2} OK, {3} DIVERGIU, {4} sem referencia" -f $p.Nome, $linhas.Count, $ok, $div, $sr) $cor
}
if ($haDivergencia) {
    Write-Log "ATENCAO: ha versoes que NAO bateram com o naive - nao use esses tempos sem investigar." "Red"
}

$duracao = (Get-Date) - $inicioPipeline
Show-Concluido -Mensagem ("PIPELINE CONCLUIDO em {0:N0} min" -f $duracao.TotalMinutes) -Beeps 5
