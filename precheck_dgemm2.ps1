# precheck_dgemm2.ps1
# Pre-checagem ANTES de rodar o pipeline_dgemm2.ps1 (que leva varios dias).
# SOMENTE LEITURA: nao altera nenhuma configuracao do Windows, nao fecha
# programa nenhum, nao apaga nada. So le o estado da maquina e diz o que
# ainda falta fazer.
#
# Confere: terminal, gcc, arquivos da pasta, sintaxe do pipeline, RAM
# disponivel, disco, tomada, plano/modo de energia, suspensao, hibernacao,
# tampa, Windows Update (pausa e reinicio pendente), programas pesados
# abertos, SQL Server/McAfee, CPU ociosa e arquivos que seriam sobrescritos.
#
# Uso (de dentro da pasta, no PowerShell):   .\precheck_dgemm2.ps1
# Resultado final: PRONTO / RODE COM CUIDADO / NAO RODE AINDA.
# Codigo de saida: 1 se houver FALHA, 0 caso contrario.
#
# Limite: nao da pra saber por script se a varredura em tempo real do
# McAfee esta ligada, nem o estado exato de "tampa fechada"; esses itens
# aparecem como lembrete para conferir na mao.

param(
    [double]$RamMinGB = 3    # RAM disponivel minima (n=8000 usa ~1,5 GB so em A, B, C)
)

$ErrorActionPreference = "SilentlyContinue"
$pasta = $PSScriptRoot
if (-not $pasta) { $pasta = (Get-Location).Path }

$resultados = New-Object System.Collections.ArrayList

function Add-Res {
    param([string]$Status, [string]$Item, [string]$Detalhe, [string]$Acao = "")
    [void]$resultados.Add([PSCustomObject]@{ Status = $Status; Item = $Item; Detalhe = $Detalhe; Acao = $Acao })
}

# le o valor atual (CA) de uma configuracao de energia; os dois ultimos
# valores hex da saida do powercfg sao: indice CA atual, indice CC atual
function Get-PowerIndexCA {
    param([string]$Sub, [string]$Setting)
    $saida = (powercfg /query SCHEME_CURRENT $Sub $Setting 2>$null) -join "`n"
    $m = [regex]::Matches($saida, '0x[0-9a-fA-F]{8}')
    if ($m.Count -ge 2) {
        return [Convert]::ToInt64($m[$m.Count - 2].Value.Substring(2), 16)
    }
    return $null
}

# ---------------------------------------------------------------- terminal
if ($env:TERM_PROGRAM -eq "vscode") {
    Add-Res "ATENCAO" "Terminal" "Este PowerShell esta dentro do VS Code." "Abra um Windows PowerShell separado (Menu Iniciar) para rodar o pipeline e feche o VS Code."
} elseif ($psISE) {
    Add-Res "ATENCAO" "Terminal" "Este e o PowerShell ISE." "Use o Windows PowerShell normal (o ISE trata mal a saida dos .exe)."
} else {
    Add-Res "OK" "Terminal" "Windows PowerShell $($PSVersionTable.PSVersion) fora do VS Code/ISE."
}

# --------------------------------------------------------------------- gcc
$gcc = Get-Command gcc -ErrorAction SilentlyContinue
if ($gcc) {
    $v = (& gcc --version 2>$null | Select-Object -First 1)
    Add-Res "OK" "Compilador gcc" "$v"
} elseif (Test-Path "C:\msys64\ucrt64\bin\gcc.exe") {
    Add-Res "FALHA" "Compilador gcc" "gcc existe em C:\msys64\ucrt64\bin mas nao esta no PATH desta janela." '$env:PATH = "C:\msys64\ucrt64\bin;" + $env:PATH'
} else {
    Add-Res "FALHA" "Compilador gcc" "gcc nao encontrado." "Instale o MSYS2/MinGW-w64 (ucrt64) ou ajuste o PATH."
}

# ----------------------------------------------------------- pasta/arquivos
$necessarios = @("benchmark.c", "dgemm.h", "gerar_matrizes.c", "dgemm_naive.c", "dgemm_avx.c",
                 "dgemm_unrolled.c", "dgemm_blocked.c", "pipeline_dgemm2.ps1")
$faltando = @($necessarios | Where-Object { -not (Test-Path (Join-Path $pasta $_)) })
if ($faltando.Count -gt 0) {
    Add-Res "FALHA" "Arquivos da pasta" "Faltando: $($faltando -join ', ')" "Restaure os arquivos na pasta $pasta."
} else {
    Add-Res "OK" "Arquivos da pasta" "Todos os $($necessarios.Count) arquivos necessarios presentes."
}

if ((Get-Location).Path -ne $pasta) {
    Add-Res "ATENCAO" "Pasta atual" "O terminal esta em $((Get-Location).Path)." "cd `"$pasta`"  (o pipeline usa caminhos relativos e precisa ser rodado de dentro da pasta)"
} else {
    Add-Res "OK" "Pasta atual" "Terminal dentro da pasta do projeto."
}

$pipeline = Join-Path $pasta "pipeline_dgemm2.ps1"
if (Test-Path $pipeline) {
    $erros = $null; $tokens = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($pipeline, [ref]$tokens, [ref]$erros)
    if ($erros.Count -eq 0) {
        Add-Res "OK" "Sintaxe do pipeline" "pipeline_dgemm2.ps1 sem erros de sintaxe."
    } else {
        Add-Res "FALHA" "Sintaxe do pipeline" "$($erros.Count) erro(s) de sintaxe em pipeline_dgemm2.ps1." "Corrija o script antes de rodar."
    }
}

# --------------------------------------------------------------------- RAM
$mem = Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory
$total = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB
$disp = $mem.AvailableMBytes / 1024
$detRam = ("{0:N1} GB disponiveis de {1:N1} GB (minimo: {2:N1} GB; n=8000 usa ~1,5 GB so em A, B e C)" -f $disp, $total, $RamMinGB)
if ($disp -ge $RamMinGB) {
    Add-Res "OK" "RAM disponivel" $detRam
} elseif ($disp -ge 2) {
    Add-Res "ATENCAO" "RAM disponivel" $detRam "Feche navegadores, VS Code, Discord, Steam, WhatsApp para liberar memoria."
} else {
    Add-Res "FALHA" "RAM disponivel" $detRam "Pouca memoria: o Windows vai paginar e voce mediria o disco, nao o algoritmo. Feche navegadores, VS Code, Discord, Steam, WhatsApp."
}

# ------------------------------------------------------------------- disco
$letra = (Split-Path $pasta -Qualifier)
$livre = (Get-PSDrive ($letra.TrimEnd(':'))).Free / 1GB
$detDisco = ("{0:N1} GB livres em {1} (as matrizes ocupam ~1,4 GB)" -f $livre, $letra)
if ($livre -ge 5) { Add-Res "OK" "Disco" $detDisco }
elseif ($livre -ge 2) { Add-Res "ATENCAO" "Disco" $detDisco "Libere espaco: o recomendado sao >= 5 GB livres." }
else { Add-Res "FALHA" "Disco" $detDisco "Espaco insuficiente para as matrizes (~1,4 GB)." }

# ------------------------------------------------------------------ tomada
$bat = Get-CimInstance Win32_Battery
if (-not $bat) {
    Add-Res "OK" "Alimentacao" "Sem bateria detectada (desktop)."
} else {
    $st = [int]($bat | Select-Object -First 1).BatteryStatus
    $pct = ($bat | Select-Object -First 1).EstimatedChargeRemaining
    if (@(2, 3, 6, 7, 8, 9, 11) -contains $st) {
        Add-Res "OK" "Alimentacao" "Na tomada (bateria em $pct%)."
    } else {
        Add-Res "FALHA" "Alimentacao" "Rodando na BATERIA ($pct%)." "Ligue o notebook na tomada e deixe assim durante toda a execucao."
    }
}

# ------------------------------------------------------- plano/modo energia
$esquema = (powercfg /getactivescheme 2>$null) -join " "
$nomeEsquema = if ($esquema -match '\(([^)]+)\)') { $Matches[1] } else { "desconhecido" }
$guidEsquema = if ($esquema -match '([0-9a-fA-F]{8}-[0-9a-fA-F-]{27})') { $Matches[1].ToLower() } else { "" }
$overlay = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes").ActiveOverlayAcPowerScheme
$guidAlto = @("8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c", "e9a42b02-d5df-448d-aa00-03f14749eb61")   # Alto desempenho / Desempenho maximo
$guidOverlayMelhor = "ded574b5-45a0-4f42-8737-46345c09c238"                                       # "Melhor desempenho" (Windows 11)
if ($guidAlto -contains $guidEsquema) {
    Add-Res "OK" "Plano de energia" "Esquema '$nomeEsquema'."
} elseif ($overlay -eq $guidOverlayMelhor) {
    Add-Res "OK" "Plano de energia" "Modo de energia 'Melhor desempenho' ativo (esquema-base: $nomeEsquema)."
} else {
    Add-Res "ATENCAO" "Plano de energia" "Esquema '$nomeEsquema', sem 'Melhor desempenho'." "Configuracoes > Sistema > Energia > Modo de energia > Melhor desempenho (ou plano Alto desempenho)."
}

# ----------------------------------------------------------- suspensao etc.
$susp = Get-PowerIndexCA "SUB_SLEEP" "STANDBYIDLE"
if ($null -eq $susp) {
    Add-Res "ATENCAO" "Suspensao (tomada)" "Nao consegui ler a configuracao." "Confira: Configuracoes > Sistema > Energia > Suspensao = Nunca (na tomada)."
} elseif ($susp -eq 0) {
    Add-Res "OK" "Suspensao (tomada)" "Nunca."
} else {
    Add-Res "FALHA" "Suspensao (tomada)" ("Suspende apos {0:N0} min sem uso." -f ($susp / 60)) "Configure a suspensao como 'Nunca' na tomada; suspender congela o programa e corrompe a medicao."
}

$hib = Get-PowerIndexCA "SUB_SLEEP" "HIBERNATEIDLE"
if ($null -ne $hib) {
    if ($hib -eq 0) { Add-Res "OK" "Hibernacao (tomada)" "Nunca." }
    else { Add-Res "ATENCAO" "Hibernacao (tomada)" ("Hiberna apos {0:N0} min sem uso." -f ($hib / 60)) "Configure a hibernacao como 'Nunca' na tomada (Opcoes de Energia > Alterar configuracoes do plano)." }
}

$tampa = Get-PowerIndexCA "SUB_BUTTONS" "LIDACTION"
if ($null -eq $tampa) {
    Add-Res "INFO" "Tampa fechada" "Nao consegui ler a configuracao." "Confira em Painel de Controle > Opcoes de Energia > 'Escolher a funcao do fechamento da tampa' = Nao fazer nada. Nao feche a tampa durante a execucao."
} elseif ($tampa -eq 0) {
    Add-Res "OK" "Tampa fechada" "Configurada como 'Nao fazer nada' (tomada)."
} else {
    Add-Res "ATENCAO" "Tampa fechada" "Fechar a tampa suspende/desliga o notebook." "Configure 'Nao fazer nada' para a tampa na tomada, ou simplesmente nao feche a tampa."
}

# ---------------------------------------------------------- Windows Update
$ux = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings"
$fimPausa = $null
if ($ux.PauseUpdatesExpiryTime) {
    $fimPausa = [datetime]::Parse($ux.PauseUpdatesExpiryTime, [System.Globalization.CultureInfo]::InvariantCulture, [System.Globalization.DateTimeStyles]::RoundtripKind).ToLocalTime()
}
if ($fimPausa -and $fimPausa -gt (Get-Date)) {
    $dias = ($fimPausa - (Get-Date)).TotalDays
    if ($dias -ge 6) {
        Add-Res "OK" "Windows Update" ("Pausado ate {0:dd/MM/yyyy} ({1:N0} dias; a execucao leva ~4-5 dias)." -f $fimPausa, $dias)
    } else {
        Add-Res "ATENCAO" "Windows Update" ("Pausa termina em {0:N1} dia(s) ({1:dd/MM/yyyy}); a execucao leva ~4-5 dias." -f $dias, $fimPausa) "Estenda a pausa em Configuracoes > Windows Update."
    }
} else {
    Add-Res "ATENCAO" "Windows Update" "Nao detectei pausa ativa." "Configuracoes > Windows Update > Pausar atualizacoes (um reinicio automatico perde o programa em andamento)."
}

$rebootPend = (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired") -or
              (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending")
if ($rebootPend) {
    Add-Res "ATENCAO" "Reinicio pendente" "O Windows tem um reinicio pendente." "Reinicie o computador ANTES de comecar (depois rode este teste de novo), para ele nao reiniciar no meio da execucao."
} else {
    Add-Res "OK" "Reinicio pendente" "Nenhum reinicio pendente."
}

# ------------------------------------------------------- programas pesados
$grupos = [ordered]@{
    "Chrome"   = "^chrome$"
    "Edge"     = "^msedge$"   # so o navegador; msedgewebview2 e um componente embutido (ex: busca do Windows) e nao conta
    "VS Code"  = "^Code$"
    "Discord"  = "^(Discord|DiscordSystemHelper)$"
    "Steam"    = "^(steam|steamwebhelper|SteamService)$"
    "WhatsApp" = "^WhatsApp"
    "OneDrive" = "^OneDrive"
    "Teams"    = "^(ms-teams|Teams)$"
    "Outros"   = "^(Spotify|Slack|Zoom|Skype|Razer.*)$"
}
$todos = Get-Process
$abertos = @()
foreach ($g in $grupos.Keys) {
    $ps = @($todos | Where-Object { $_.ProcessName -match $grupos[$g] })
    if ($ps.Count -gt 0) {
        $mb = ($ps | Measure-Object WorkingSet64 -Sum).Sum / 1MB
        $abertos += ("{0} ({1} proc., {2:N0} MB)" -f $g, $ps.Count, $mb)
    }
}
if ($abertos.Count -eq 0) {
    Add-Res "OK" "Programas pesados" "Nenhum aberto (navegadores, VS Code, Discord, Steam, WhatsApp, OneDrive...)."
} else {
    Add-Res "ATENCAO" "Programas pesados" ("Abertos: " + ($abertos -join "; ")) "Feche-os (Steam/Discord pela bandeja do sistema; OneDrive: Pausar sincronizacao). Edite o que precisar no VS Code ANTES."
}

# ---------------------------------------------------------------- servicos
$sql = @(Get-Service | Where-Object { $_.Status -eq "Running" -and ($_.Name -match '^MSSQL' -or $_.Name -match '^SQLSERVERAGENT|^SQLAgent') })
if ($sql.Count -gt 0) {
    Add-Res "ATENCAO" "SQL Server" ("Em execucao: " + (($sql | ForEach-Object { $_.DisplayName }) -join ", ")) "services.msc > $($sql[0].DisplayName) > Parar (se nao for usar durante a execucao)."
} else {
    Add-Res "OK" "SQL Server" "Nenhum servico do SQL Server em execucao."
}

$mcafee = @(Get-Process | Where-Object { $_.ProcessName -match 'mcafee|^mc-|^mfe|mcshield|mcuicnt|mcapexe|mcinfo' } | Select-Object -ExpandProperty ProcessName -Unique)
if ($mcafee.Count -gt 0) {
    Add-Res "INFO" "McAfee" "McAfee em execucao ($($mcafee -join ', '))." "Nao da pra saber por script se a varredura em tempo real esta ligada: abra o McAfee e pause 'Varredura em tempo real' (ou exclua a pasta PraticaDGEMM2 do escaneamento), inclusive as varreduras agendadas."
} else {
    Add-Res "OK" "McAfee" "Nenhum processo do McAfee detectado."
}

# ---------------------------------------------------------------- CPU livre
$amostras = @()
for ($i = 0; $i -lt 3; $i++) {
    $amostras += (Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'").PercentProcessorTime
    if ($i -lt 2) { Start-Sleep -Seconds 1 }
}
$cpu = ($amostras | Measure-Object -Average).Average
$detCpu = ("Uso medio da CPU nos ultimos 3 s: {0:N0}%" -f $cpu)
if ($cpu -lt 15) { Add-Res "OK" "CPU ociosa" $detCpu }
elseif ($cpu -lt 35) { Add-Res "ATENCAO" "CPU ociosa" $detCpu "Algo esta consumindo CPU: feche programas e rode o teste de novo. (A propria checagem usa um pouco.)" }
else { Add-Res "FALHA" "CPU ociosa" $detCpu "A CPU esta ocupada: feche os programas que estao consumindo CPU antes de medir desempenho." }

# ------------------------------------------------- arquivos que serao refeitos
$existentes = @(Get-ChildItem -Path $pasta -File | Where-Object { $_.Name -match '^(resultados_.*|tempos_compilacao_.*)\.csv$|^pipeline_log\.txt$' } | Select-Object -ExpandProperty Name)
if ($existentes.Count -gt 0) {
    Add-Res "INFO" "Resultados anteriores" "$($existentes.Count) arquivo(s) serao SOBRESCRITOS: $($existentes -join ', ')" "Se quiser guardar, copie para outra pasta antes de rodar."
} else {
    Add-Res "OK" "Resultados anteriores" "Nenhum CSV/log anterior (nada sera sobrescrito)."
}

$mats = @(Get-ChildItem -Path (Join-Path $pasta "matrizes") -Filter "*.bin" -ErrorAction SilentlyContinue)
if ($mats.Count -ge 12) {
    Add-Res "OK" "Matrizes" "$($mats.Count) arquivos .bin ja existem (o pipeline confere e reaproveita)."
} else {
    Add-Res "INFO" "Matrizes" "Faltam matrizes ($($mats.Count) arquivos); o pipeline vai gera-las (~1,4 GB, alguns minutos)."
}

# ==================================================================== saida
Write-Host ""
Write-Host "=== PRE-CHECAGEM  PraticaDGEMM2  ($(Get-Date -Format 'dd/MM/yyyy HH:mm')) ===" -ForegroundColor Cyan
Write-Host ""
foreach ($r in $resultados) {
    switch ($r.Status) {
        "OK"      { $cor = "Green";  $tag = "[  OK   ]" }
        "ATENCAO" { $cor = "Yellow"; $tag = "[ATENCAO]" }
        "FALHA"   { $cor = "Red";    $tag = "[ FALHA ]" }
        default   { $cor = "Gray";   $tag = "[ INFO  ]" }
    }
    Write-Host ("{0} {1,-22} {2}" -f $tag, $r.Item, $r.Detalhe) -ForegroundColor $cor
}

$nFalha = @($resultados | Where-Object { $_.Status -eq "FALHA" }).Count
$nAtencao = @($resultados | Where-Object { $_.Status -eq "ATENCAO" }).Count
$nInfo = @($resultados | Where-Object { $_.Status -eq "INFO" -and $_.Acao }).Count

$pendentes = @($resultados | Where-Object { ($_.Status -in @("FALHA", "ATENCAO", "INFO")) -and $_.Acao })
if ($pendentes.Count -gt 0) {
    Write-Host ""
    Write-Host "--- O QUE AINDA FALTA FAZER ---" -ForegroundColor Cyan
    foreach ($ordem in @("FALHA", "ATENCAO", "INFO")) {
        foreach ($r in ($pendentes | Where-Object { $_.Status -eq $ordem })) {
            $cor = switch ($ordem) { "FALHA" { "Red" } "ATENCAO" { "Yellow" } default { "Gray" } }
            Write-Host ("* {0}: {1}" -f $r.Item, $r.Acao) -ForegroundColor $cor
        }
    }
}

Write-Host ""
if ($nFalha -gt 0) {
    Write-Host "RESULTADO: NAO RODE AINDA - $nFalha item(ns) com FALHA, $nAtencao com ATENCAO." -ForegroundColor Red
    Write-Host "Resolva os itens acima e rode este teste de novo." -ForegroundColor Red
} elseif ($nAtencao -gt 0) {
    Write-Host "RESULTADO: RODE COM CUIDADO - $nAtencao item(ns) com ATENCAO (podem distorcer ou interromper a medicao)." -ForegroundColor Yellow
} else {
    Write-Host "RESULTADO: PRONTO PARA RODAR." -ForegroundColor Green
    if ($nInfo -gt 0) { Write-Host "(Confira os lembretes INFO acima, que o script nao consegue verificar.)" -ForegroundColor Gray }
    Write-Host "Para iniciar:  .\pipeline_dgemm2.ps1" -ForegroundColor Green
}
Write-Host ""

if ($nFalha -gt 0) { exit 1 } else { exit 0 }
