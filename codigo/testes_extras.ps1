# testes_extras.ps1
# Testes ADICIONAIS (independentes do pipeline_dgemm2.ps1; nao mexem nos
# resultados_*.csv existentes). Tudo vai para UM CSV: resultados_extra.csv
# (anexa linhas) e o resumo (mediana por variante/threads/n) em resumo_extra.csv.
#
# FASES (-Fase):
#   bs         BLOCKSIZE 16, 32, 64, 128 e 256 (dgemm_blocked_bs.c, 1 thread)
#              em $tamBS                                   -> variantes blocked_bs<N>
#   n64        n = 896, 1024, 1088, 1152 (multiplos de 64 ao redor de 1024):
#              naive -O3, avx, unrolled, blocked (originais), blocked_bs64, final (1 e 8 threads), multicore_bs64 (8)
#   n1k2k      n = 1024, 1088, 2048, 2112 (pares multiplo de 512 x +64: conflito de cache no L1):
#              mesmas versoes da fase n64 (~40 min com 10 repeticoes; o naive -O3 em n=2048
#              leva 1-2 min por repeticao). Use -Reps 5 para ~20 min.
#   multicore  escalabilidade em 1, 2, 4 e 8 threads:
#              multicore_bs64 (dgemm_multicore_bs.c) e final (dgemm_final.c)
#   threads    escalabilidade COMPLETA so do multicore_bs64 (NAO roda o final): threads 1, 2, 4 e 8,
#              n = 960, 1984, 4032 e 8000 (-TamThreads). Grava em arquivos PROPRIOS
#              (resultados_threads.csv / resumo_threads.csv), sem misturar com os da fase
#              multicore. ~30 min com 10 repeticoes (o n = 8000 e ~90% disso); -Reps 5 ~15 min.
#              Os n vao em ordem crescente: se parar no meio, 960..4032 ja estao completos.
#   todos      as quatro fases (bs, n64, n1k2k, multicore), nessa ordem (padrao; ~1h10 no total;
#              NAO inclui a fase threads)
#
# Programas:
#   dgemm_blocked_bs.c    blocked com BLOCKSIZE configuravel e n qualquer
#   dgemm_multicore_bs.c  multicore (OpenMP) sobre o mesmo kernel
#   dgemm_final.c         micro-kernel 8x6 + blocking em niveis (L1/L2/L3) + FMA + multicore
#   benchmark_n.c         benchmark com n pela linha de comando; 10 repeticoes
#
# Uso (dentro desta pasta):
#   .\testes_extras.ps1                      # todas as fases
#   .\testes_extras.ps1 -Fase bs             # so o BLOCKSIZE
#   .\testes_extras.ps1 -Fase n64 -Reps 5
#   .\testes_extras.ps1 -Fase threads       # multicore_bs64 x 4 contagens de threads x 4 n
#   .\testes_extras.ps1 -Fase threads -TamThreads 8000 -Threads 4,8   # so 4 x 8 threads em n = 8000 (~9 min)
#   .\testes_extras.ps1 -TamBS 960,1984      # tamanhos da fase bs (padrao 960,1984,4032)
#   .\testes_extras.ps1 -Recomecar           # apaga resultados_extra.csv antes
#
# TEMPO (aprox., i5-8265U): fase bs ~ 20 min com 960/1984/4032 (n=8000 acrescenta
# ~10 min POR variante: use -TamBS 960,1984,4032,8000 so se quiser); n64 ~ 5 min;
# n1k2k ~ 40 min; multicore ~ 5-8 min. Rode como o pipeline: notebook na tomada, modo "Melhor
# desempenho", outros programas fechados (precheck_dgemm2.ps1 confere).
#
# VERIFICACAO: benchmark_n.exe compara o checksum de C com uma referencia naive
# (n <= 2048). Para n maiores com as matrizes dos arquivos (4032, 8000), este script
# usa o checksum do naive -O0 de resultados_naive.csv, como o pipeline.
param(
    [ValidateSet("bs", "n64", "n1k2k", "multicore", "threads", "todos")][string]$Fase = "todos",
    [int]$Reps = 10,
    [int[]]$TamN64 = @(896, 1024, 1088, 1152),
    [int[]]$TamN1k2k = @(1024, 1088, 2048, 2112),
    [int[]]$TamBS = @(960, 1984, 4032),
    [int[]]$TamMulti = @(1984, 4032),
    [int[]]$TamThreads = @(960, 1984, 4032, 8000),
    [int[]]$Threads = @(1, 2, 4, 8),
    [switch]$Recomecar
)

# a fase threads tem arquivos proprios (nao mistura com os da fase multicore)
$CSV = if ($Fase -eq "threads") { "resultados_threads.csv" } else { "resultados_extra.csv" }
$ArqResumo = if ($Fase -eq "threads") { "resumo_threads.csv" } else { "resumo_extra.csv" }
$LOG = "pipeline_log.txt"
$inv = [System.Globalization.CultureInfo]::InvariantCulture
$SIMD = @("-mavx2", "-mfma")

function Write-Log {
    param([string]$Msg, [string]$Cor = "")
    if ($Cor) { Write-Host $Msg -ForegroundColor $Cor } else { Write-Host $Msg }
    Add-Content -Path $LOG -Value $Msg -Encoding UTF8
}

# compila uma variante: Fonte, Nome (vira DGEMM_NOME e dgemm_<Nome>.exe), defines e flags extras
function Build-Variante {
    param([string]$Fonte, [string]$Nome, [string[]]$Extra, [switch]$SemSIMD)
    $exe = "dgemm_$Nome.exe"
    Remove-Item $exe -ErrorAction SilentlyContinue
    $flagsIsa = if ($SemSIMD) { @() } else { $SIMD }
    gcc -std=c11 -O3 -Wall -Wextra @flagsIsa @Extra "-DDGEMM_NOME=$Nome" -o $exe $Fonte benchmark_n.c
    if (-not (Test-Path $exe)) { Write-Log "ERRO: falha ao compilar $Nome" "Red"; return $null }
    return $exe
}

# roda uma variante com um numero de threads (so tem efeito nas versoes OpenMP)
function Invoke-Variante {
    param([string]$Exe, [int]$NThreads, [int[]]$Tamanhos)
    $env:OMP_NUM_THREADS = "$NThreads"
    Write-Log "`n--- $Exe | threads=$NThreads | n = $($Tamanhos -join ', ') ($(Get-Date -Format 'HH:mm:ss')) ---" "Cyan"
    & ".\$Exe" -r $Reps -o $CSV -v 2200 @($Tamanhos | ForEach-Object { "$_" }) | ForEach-Object { Write-Host $_; Add-Content -Path $LOG -Value $_ -Encoding UTF8 }
    if ($LASTEXITCODE -ne 0) { Write-Log "ERRO: $Exe terminou com codigo $LASTEXITCODE" "Red" }
    Remove-Item Env:OMP_NUM_THREADS -ErrorAction SilentlyContinue
}

if ($Recomecar) { Remove-Item $CSV -ErrorAction SilentlyContinue }
Add-Content -Path $LOG -Value "`n===== testes_extras iniciado em $(Get-Date) (fase $Fase) =====" -Encoding UTF8

# matrizes dos arquivos (para n = 960, 1984, 4032, 8000): gera se faltarem
if (-not (Test-Path "matrizes/A_960.bin")) {
    New-Item -ItemType Directory -Force -Path "matrizes" | Out-Null
    gcc -std=c11 -O2 -o gerar_matrizes.exe gerar_matrizes.c
    & ".\gerar_matrizes.exe"
}

# ---------------- fase bs
if ($Fase -in "bs", "todos") {
    Write-Log "`n=== FASE bs: BLOCKSIZE 16, 32, 64, 128, 256 ===" "Magenta"
    foreach ($bs in 16, 32, 64, 128, 256) {
        $exe = Build-Variante "dgemm_blocked_bs.c" "blocked_bs$bs" @("-DBLOCKSIZE=$bs")
        if ($exe) { Invoke-Variante $exe 1 $TamBS }
    }
}

# ---------------- fase n64: multiplos de 64 ao redor de 1024 (896, 1024, 1088, 1152)
# Versoes ORIGINAIS (naive -O3 sem flags de ISA, avx, unrolled, blocked: loads alinhados,
# exigem n multiplo de 64) + novas (blocked_bs64, final 1 thread, multicore 8 threads).
if ($Fase -in "n64", "todos") {
    Write-Log "`n=== FASE n64: n = $($TamN64 -join ', ') (multiplos de 64 ao redor de 1024) ===" "Magenta"
    $exe = Build-Variante "dgemm_naive.c" "naive_O3" @() -SemSIMD
    if ($exe) { Invoke-Variante $exe 1 $TamN64 }
    foreach ($v in @(@("dgemm_avx.c", "avx"), @("dgemm_unrolled.c", "unrolled"), @("dgemm_blocked.c", "blocked"))) {
        $exe = Build-Variante $v[0] $v[1] @()
        if ($exe) { Invoke-Variante $exe 1 $TamN64 }
    }
    $exe = Build-Variante "dgemm_blocked_bs.c" "blocked_bs64" @("-DBLOCKSIZE=64")
    if ($exe) { Invoke-Variante $exe 1 $TamN64 }
    $exe = Build-Variante "dgemm_final.c" "final" @("-fopenmp")
    if ($exe) { Invoke-Variante $exe 1 $TamN64; Invoke-Variante $exe 8 $TamN64 }
    $exe = Build-Variante "dgemm_multicore_bs.c" "multicore_bs64" @("-fopenmp", "-DBLOCKSIZE=64")
    if ($exe) { Invoke-Variante $exe 8 $TamN64 }
}

# ---------------- fase n1k2k: pares "potencia de 2" x "+64" (1024/1088 e 2048/2112)
# Mesmas versoes da fase n64. Mostra o conflito de cache em n multiplo de 512 (1024, 2048)
# contra o vizinho n+64, que nao e multiplo de 512. Naive -O3 em n=2048 leva ~1-2 min por repeticao.
if ($Fase -in "n1k2k", "todos") {
    Write-Log "`n=== FASE n1k2k: n = $($TamN1k2k -join ', ') ===" "Magenta"
    $exe = Build-Variante "dgemm_naive.c" "naive_O3" @() -SemSIMD
    if ($exe) { Invoke-Variante $exe 1 $TamN1k2k }
    foreach ($v in @(@("dgemm_avx.c", "avx"), @("dgemm_unrolled.c", "unrolled"), @("dgemm_blocked.c", "blocked"))) {
        $exe = Build-Variante $v[0] $v[1] @()
        if ($exe) { Invoke-Variante $exe 1 $TamN1k2k }
    }
    $exe = Build-Variante "dgemm_blocked_bs.c" "blocked_bs64" @("-DBLOCKSIZE=64")
    if ($exe) { Invoke-Variante $exe 1 $TamN1k2k }
    $exe = Build-Variante "dgemm_final.c" "final" @("-fopenmp")
    if ($exe) { Invoke-Variante $exe 1 $TamN1k2k; Invoke-Variante $exe 8 $TamN1k2k }
    $exe = Build-Variante "dgemm_multicore_bs.c" "multicore_bs64" @("-fopenmp", "-DBLOCKSIZE=64")
    if ($exe) { Invoke-Variante $exe 8 $TamN1k2k }
}

# ---------------- fase multicore
if ($Fase -in "multicore", "todos") {
    Write-Log "`n=== FASE multicore: threads $($Threads -join ', ') ===" "Magenta"
    $exeMC = Build-Variante "dgemm_multicore_bs.c" "multicore_bs64" @("-fopenmp", "-DBLOCKSIZE=64")
    $exeFin = Build-Variante "dgemm_final.c" "final" @("-fopenmp")
    foreach ($t in $Threads) {
        if ($exeMC) { Invoke-Variante $exeMC $t $TamMulti }
        if ($exeFin) { Invoke-Variante $exeFin $t $TamMulti }
    }
}

# ---------------- fase threads: todas as combinacoes threads x n (so multicore_bs64)
# n e o laco externo (crescente): o n = 8000, o mais demorado, vai por ultimo.
if ($Fase -eq "threads") {
    Write-Log "`n=== FASE threads: n = $($TamThreads -join ', ') | threads $($Threads -join ', ') | $Reps repeticoes ===" "Magenta"
    $exeMC = Build-Variante "dgemm_multicore_bs.c" "multicore_bs64" @("-fopenmp", "-DBLOCKSIZE=64")
    foreach ($n in ($TamThreads | Sort-Object)) {
        foreach ($t in $Threads) {
            if ($exeMC) { Invoke-Variante $exeMC $t @($n) }
        }
    }
}

# ---------------- verificacao de SEM_REF com o naive -O0 do pipeline (n de arquivo)
if (Test-Path $CSV) {
    $linhas = @(Import-Csv $CSV)
    if (Test-Path "resultados_naive.csv") {
        $ref = @{}
        foreach ($r in (Import-Csv "resultados_naive.csv")) {
            if ($r.otimizacao -eq "O0" -and $r.rep -eq "1") { $ref[[int]$r.n] = [double]::Parse($r.checksum, $inv) }
        }
        foreach ($l in $linhas) {
            if ($l.verificacao -eq "SEM_REF" -and $l.origem -eq "arquivo" -and $ref.ContainsKey([int]$l.n)) {
                $rf = $ref[[int]$l.n]
                $dif = [math]::Abs([double]::Parse($l.checksum, $inv) - $rf) / [math]::Max([math]::Abs($rf), 1e-300)
                $l.verificacao = if ($dif -lt 1e-9) { "OK" } else { "DIVERGIU" }
            }
        }
        $linhas | Export-Csv -Path $CSV -NoTypeInformation -Encoding UTF8
    }


    # n sem referencia naive (ex: 4096, 8192): confere as variantes entre si
    foreach ($g in ($linhas | Where-Object { $_.verificacao -eq "SEM_REF" } | Group-Object n)) {
        $v = @($g.Group | ForEach-Object { [double]::Parse($_.checksum, $inv) })
        $mx = ($v | Measure-Object -Maximum).Maximum; $mn = ($v | Measure-Object -Minimum).Minimum
        $dif = ($mx - $mn) / [math]::Max([math]::Abs($mx), 1e-300)
        $novo = if ($dif -lt 1e-9) { "CONSISTENTE" } else { "DIVERGIU" }
        foreach ($l in $g.Group) { $l.verificacao = $novo }
    }
    $linhas | Export-Csv -Path $CSV -NoTypeInformation -Encoding UTF8

    # ---------------- resumo: mediana por variante / threads / n
    $resumo = $linhas | Group-Object variante, threads, n | ForEach-Object {
        $t = @($_.Group | ForEach-Object { [double]::Parse($_.segundos, $inv) } | Sort-Object)
        $m = if ($t.Count % 2 -eq 0) { ($t[$t.Count / 2 - 1] + $t[$t.Count / 2]) / 2 } else { $t[[math]::Floor($t.Count / 2)] }
        $media = ($t | Measure-Object -Average).Average
        $dp = if ($t.Count -gt 1) { [math]::Sqrt((($t | ForEach-Object { ($_ - $media) * ($_ - $media) } | Measure-Object -Sum).Sum) / ($t.Count - 1)) } else { 0 }
        $n = [int]$_.Group[0].n
        [PSCustomObject]@{
            variante = $_.Group[0].variante; threads = [int]$_.Group[0].threads; n = $n
            reps = $t.Count; mediana_s = [math]::Round($m, 4); min_s = [math]::Round($t[0], 4); max_s = [math]::Round($t[-1], 4)
            cv_pct = [math]::Round(100 * $dp / $media, 2); gflops = [math]::Round(2.0 * $n * $n * $n / $m / 1e9, 2)
            verificacao = if (@($_.Group | Where-Object { $_.verificacao -eq "DIVERGIU" }).Count) { "DIVERGIU" } elseif (@($_.Group | Where-Object { $_.verificacao -eq "SEM_REF" }).Count) { "SEM_REF" } elseif (@($_.Group | Where-Object { $_.verificacao -eq "CONSISTENTE" }).Count) { "CONSISTENTE" } else { "OK" }
        }
    } | Sort-Object n, variante, threads
    $resumo | Export-Csv -Path $ArqResumo -NoTypeInformation -Encoding UTF8
    Write-Log "`n=== RESUMO (mediana de $Reps repeticoes) ===" "Green"
    $resumo | Format-Table -AutoSize | Out-String | ForEach-Object { Write-Host $_; Add-Content -Path $LOG -Value $_ -Encoding UTF8 }
    if (@($resumo | Where-Object { $_.verificacao -eq "DIVERGIU" }).Count) { Write-Log "ATENCAO: ha variantes que DIVERGIRAM da referencia." "Red" }
}
[console]::beep(880, 250)
Write-Log "Concluido. Dados brutos: $CSV | resumo: $ArqResumo" "Green"
