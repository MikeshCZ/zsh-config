# install-windows.ps1
# Instalace prostředí pro Windows PowerShell 5.1 (winget).
#
# Spuštění ze složky repozitáře:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\install-windows.ps1
#
# Kódování souboru: UTF-8 s BOM (kvůli diakritice v PowerShellu 5.1).

#Requires -Version 5.1
$ErrorActionPreference = 'Stop'
$RepoDir = $PSScriptRoot

function Info([string]$Message) { Write-Host "==> $Message" -ForegroundColor Cyan }
function Warn([string]$Message) { Write-Host "!! $Message" -ForegroundColor Yellow }

if ($PSVersionTable.PSEdition -ne 'Desktop') {
    Warn 'Skript neběží ve Windows PowerShellu 5.1. Profil se nasadí do $PROFILE aktuálního shellu:'
    Warn "  $PROFILE"
}

# ── winget ───────────────────────────────────────────────────────────────────
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'winget není k dispozici. Nainstalujte aplikaci "App Installer" z Microsoft Store.'
}

$Packages = @(
    'Git.Git'
    'Starship.Starship'
    'junegunn.fzf'
    'ajeetdsouza.zoxide'
    'eza-community.eza'
    'sharkdp.bat'
    'sharkdp.fd'
    'BurntSushi.ripgrep.MSVC'
    'Neovim.Neovim'
)

foreach ($id in $Packages) {
    winget list --id $id --exact --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) {
        Info "$id už je nainstalovaný"
        continue
    }
    Info "Instaluji $id"
    winget install --id $id --exact --silent --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { Warn "Instalace $id selhala (kód $LASTEXITCODE)" }
}

# Nové programy jsou v PATH až v novém okně – obnovit PATH pro tento běh
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [Environment]::GetEnvironmentVariable('Path', 'User')

# ── Execution policy (bez ní PowerShell profil nenačte) ──────────────────────
$policy = Get-ExecutionPolicy
if ($policy -in 'Restricted', 'Undefined') {
    Info 'Nastavuji ExecutionPolicy RemoteSigned pro aktuálního uživatele'
    try {
        Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    } catch {
        Warn "ExecutionPolicy nejde změnit (pravděpodobně skupinová politika): $($_.Exception.Message)"
    }
}

# ── Moduly PowerShellu: PSReadLine 2.2+ a PSFzf ──────────────────────────────
# PowerShell Gallery vyžaduje TLS 1.2, Windows PowerShell 5.1 ho nemá zapnutý ve výchozím stavu
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$nuget = Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue |
         Where-Object { $_.Version -ge [version]'2.8.5.201' }
if (-not $nuget) {
    Info 'Instaluji poskytovatele balíčků NuGet'
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
}

$psrl = Get-Module -ListAvailable PSReadLine | Sort-Object Version -Descending | Select-Object -First 1
if (-not $psrl -or $psrl.Version -lt [version]'2.2.0') {
    Info 'Instaluji novější PSReadLine (vestavěná verze 2.0 neumí návrhy z historie)'
    Install-Module -Name PSReadLine -Repository PSGallery -Scope CurrentUser -Force -SkipPublisherCheck
} else {
    Info "PSReadLine $($psrl.Version) už je nainstalovaný"
}

if (-not (Get-Module -ListAvailable PSFzf)) {
    Info 'Instaluji PSFzf'
    Install-Module -Name PSFzf -Repository PSGallery -Scope CurrentUser -Force
} else {
    Info 'PSFzf už je nainstalovaný'
}

# ── Konfigurační soubory (jen se souhlasem, se zálohou) ──────────────────────
function Deploy-File([string]$Source, [string]$Destination) {
    if (-not (Test-Path $Source)) { return }
    $answer = Read-Host "Nasadit $(Split-Path $Source -Leaf) do $Destination? [y/N]"
    if ($answer -notmatch '^[yYaA]$') { return }
    New-Item -ItemType Directory -Force -Path (Split-Path $Destination) | Out-Null
    if (Test-Path $Destination) {
        $backup = "$Destination.bak.$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        Copy-Item $Destination $backup
        Info "Záloha: $backup"
    }
    Copy-Item $Source $Destination -Force
    Unblock-File $Destination          # soubor z internetu (ZIP) by RemoteSigned zablokoval
    Info "Nasazeno: $Destination"
}

Deploy-File (Join-Path $RepoDir 'powershell-profile.ps1') $PROFILE
Deploy-File (Join-Path $RepoDir 'starship.toml') (Join-Path $HOME '.config\starship.toml')

Info 'Hotovo. Zavřete okno a otevřete nové okno Windows PowerShellu.'
Warn 'Symboly větve a baterie v promptu vyžadují v terminálu písmo Nerd Font.'
