#Requires -Version 7
<#
.SYNOPSIS
    Liga as configs dos apps do Windows aos arquivos do dotfiles (links simbólicos).

.DESCRIPTION
    A lista de links fica em $Links, abaixo. Documentação: .config/Windows/README.md.
    Pode rodar quantas vezes quiser: link já certo é pulado; arquivo comum no lugar do
    link vira <nome>.antes-do-link (backup) antes de ser trocado.

    Criar link simbólico precisa do Modo Desenvolvedor ativado ou de administrador. Sem
    nenhum dos dois, o script se reabre como admin (um UAC).

.PARAMETER Verificar
    Só mostra o estado de cada link, sem mudar nada.

.EXAMPLE
    pwsh -File symlinks.ps1              # cria/corrige os links
    pwsh -File symlinks.ps1 -Verificar   # só confere
#>
param([switch]$Verificar)

$repo = "$HOME\dotfiles\.config\Windows"

# O Windows Terminal guarda a config dentro da pasta do pacote da Store.
$wt = Get-AppxPackage -Name 'Microsoft.WindowsTerminal' -ErrorAction SilentlyContinue | Select-Object -First 1
$wtSettings = if ($wt) { "$env:LOCALAPPDATA\Packages\$($wt.PackageFamilyName)\LocalState\settings.json" }

# Arquivo usado pelo app = arquivo no dotfiles. Links por arquivo: os logs ficam fora do repo.
$Links = [ordered]@{
    "$HOME\.glzr\glazewm\config.yaml" = "$repo\glazewm\config.yaml"
    "$HOME\.config\yasb\config.yaml"  = "$repo\yasb\config.yaml"
    "$HOME\.config\yasb\styles.css"   = "$repo\yasb\styles.css"
}
if ($wtSettings) { $Links[$wtSettings] = "$repo\windowsTerminal\settings.json" }
else { Write-Warning 'Windows Terminal não instalado: link dele pulado.' }

function Get-Estado([string]$Dest, [string]$Source) {
    $item = Get-Item -LiteralPath $Dest -Force -ErrorAction SilentlyContinue
    if (-not $item) { return 'faltando' }
    if ($item.LinkType -ne 'SymbolicLink') { return 'arquivo comum' }
    if ($item.Target -ne $Source) { return "aponta para $($item.Target)" }
    'ok'
}

if ($Verificar) {
    foreach ($dest in $Links.Keys) {
        $estado = Get-Estado $dest $Links[$dest]
        $cor = if ($estado -eq 'ok') { 'Green' } else { 'Yellow' }
        Write-Host ("{0,-16} {1}" -f $estado, $dest) -ForegroundColor $cor
    }
    return
}

# Sem Modo Desenvolvedor nem admin, New-Item -ItemType SymbolicLink falha: reabre elevado.
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$devMode = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -ErrorAction SilentlyContinue).AllowDevelopmentWithoutDevLicense -eq 1
if (-not $isAdmin -and -not $devMode) {
    Write-Host 'Sem Modo Desenvolvedor: abrindo como administrador (aceite o UAC)...' -ForegroundColor Cyan
    Start-Process pwsh -Verb RunAs -Wait -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-NoExit', '-File', "`"$PSCommandPath`""
    return
}

foreach ($dest in $Links.Keys) {
    $source = $Links[$dest]
    if (-not (Test-Path -LiteralPath $source)) { Write-Warning "Não existe no dotfiles, pulado: $source"; continue }

    $estado = Get-Estado $dest $source
    if ($estado -eq 'ok') { Write-Host "já ligado:   $dest" -ForegroundColor DarkGray; continue }

    if ($estado -eq 'arquivo comum') {
        Move-Item -LiteralPath $dest "$dest.antes-do-link" -Force
        Write-Host "backup:      $dest.antes-do-link" -ForegroundColor Yellow
    }
    $destDir = Split-Path $dest
    if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }

    New-Item -ItemType SymbolicLink -Path $dest -Target $source -Force | Out-Null
    Write-Host "link criado: $dest -> $source" -ForegroundColor Green
}

# O GlazeWM não percebe a troca do arquivo sozinho.
if (Get-Process glazewm -ErrorAction SilentlyContinue) { glazewm command wm-reload-config | Out-Null }
