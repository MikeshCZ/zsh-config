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
    'GNU.MidnightCommander'
    'JesseDuffield.lazygit'
    'JesseDuffield.Lazydocker'
    'sxyazi.yazi'
    'aristocratos.btop4win'   # btop++ pro Windows, v profilu alias btop
    'charmbracelet.glow'
    'domcyrus.RustNet'        # zachytávání paketů vyžaduje Npcap, viz níže
    'gerardog.gsudo'          # sudo pro PowerShell, v profilu alias sudo
)

function Install-WingetPackage([string]$Id) {
    winget list --id $Id --exact --accept-source-agreements *> $null
    if ($LASTEXITCODE -eq 0) {
        Info "$Id už je nainstalovaný"
        return
    }
    Info "Instaluji $Id"
    winget install --id $Id --exact --silent --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { Warn "Instalace $Id selhala (kód $LASTEXITCODE)" }
}

# Nové programy jsou v PATH až v novém okně – obnovit PATH pro tento běh
function Update-SessionPath {
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                [Environment]::GetEnvironmentVariable('Path', 'User')
}

foreach ($id in $Packages) { Install-WingetPackage $id }
Update-SessionPath

# Přidá složku do PATH uživatele (trvale) i do PATH tohoto běhu.
# Zápis přímo do registru zachová typ REG_EXPAND_SZ a proměnné jako %USERPROFILE%.
# [Environment]::SetEnvironmentVariable by PATH uložil rozbalený jako REG_SZ.
function Add-UserPath([string]$Dir) {
    $envKey  = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
    $rawPath = $envKey.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
    if (($rawPath -split ';') -notcontains $Dir) {
        $newPath = if ($rawPath) { "$($rawPath.TrimEnd(';'));$Dir" } else { $Dir }
        $envKey.SetValue('Path', $newPath, [Microsoft.Win32.RegistryValueKind]::ExpandString)
        # Oznámit změnu prostředí ostatním programům (nová okna uvidí nový PATH)
        [Environment]::SetEnvironmentVariable('ZSH_CONFIG_PATH_REFRESH', '1', 'User')
        [Environment]::SetEnvironmentVariable('ZSH_CONFIG_PATH_REFRESH', $null, 'User')
        Info "Složka přidána do PATH uživatele – $Dir"
    }
    $envKey.Close()
    if (($env:Path -split ';') -notcontains $Dir) { $env:Path += ";$Dir" }
}

# ── Midnight Commander do PATH ───────────────────────────────────────────────
# Instalátor mcwin32 nepřidává mc.exe do PATH. Skript najde složku s mc.exe
# a přidá ji do PATH uživatele.
if (-not (Get-Command mc -ErrorAction SilentlyContinue)) {
    $mcDirs = @()
    foreach ($base in ${env:ProgramFiles(x86)}, $env:ProgramFiles, (Join-Path $env:LOCALAPPDATA 'Programs')) {
        if ($base) { $mcDirs += Join-Path $base 'Midnight Commander' }
    }
    # Složka z registru odinstalace (pokud instalátor zvolil jiné umístění)
    $uninstallKeys = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $mcDirs += Get-ItemProperty $uninstallKeys -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like '*Midnight Commander*' -and $_.InstallLocation } |
        ForEach-Object { $_.InstallLocation.TrimEnd('\') }

    $mcDir = $mcDirs | Where-Object { Test-Path (Join-Path $_ 'mc.exe') } | Select-Object -First 1
    if ($mcDir) {
        Add-UserPath $mcDir
    } else {
        Warn 'mc.exe se nepodařilo najít – Midnight Commander se do PATH nepřidal'
    }
}

# ── termscp (není ve wingetu) ────────────────────────────────────────────────
# Skript stáhne poslední vydání z GitHubu do %LOCALAPPDATA%\Programs\termscp a přidá složku do PATH.
# Při dalším běhu termscp aktualizuje. Nainstalovanou verzi si pamatuje v souboru version.txt.
# GitHub vyžaduje TLS 1.2, Windows PowerShell 5.1 ho nemá zapnutý ve výchozím stavu.
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$termscpDir = Join-Path $env:LOCALAPPDATA 'Programs\termscp'
$termscpVer = Join-Path $termscpDir 'version.txt'
$termscpArch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'aarch64' } else { 'x86_64' }
try {
    $release = Invoke-RestMethod 'https://api.github.com/repos/veeso/termscp/releases/latest' -UseBasicParsing
    $asset   = $release.assets | Where-Object { $_.name -like "*-$termscpArch-pc-windows-msvc.zip" } | Select-Object -First 1
    if (-not $asset) { throw "vydání $($release.tag_name) nemá balíček pro $termscpArch" }
    $installedVer = if ((Test-Path $termscpVer) -and (Test-Path (Join-Path $termscpDir 'termscp.exe'))) { (Get-Content $termscpVer -Raw).Trim() }
    if ($installedVer -eq $release.tag_name) {
        Info "termscp $installedVer už je nainstalovaný"
    } else {
        Info "Instaluji termscp $($release.tag_name)"
        $tmp = Join-Path ([IO.Path]::GetTempPath()) "termscp-$([IO.Path]::GetRandomFileName())"
        New-Item -ItemType Directory -Force -Path $tmp | Out-Null
        try {
            $zip = Join-Path $tmp $asset.name
            Invoke-WebRequest $asset.browser_download_url -OutFile $zip -UseBasicParsing
            Expand-Archive $zip -DestinationPath $tmp -Force
            $exe = Get-ChildItem $tmp -Recurse -Filter 'termscp.exe' | Select-Object -First 1
            if (-not $exe) { throw 'v archivu chybí termscp.exe' }
            New-Item -ItemType Directory -Force -Path $termscpDir | Out-Null
            Copy-Item $exe.FullName (Join-Path $termscpDir 'termscp.exe') -Force
            Set-Content $termscpVer $release.tag_name
        } finally {
            Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    Add-UserPath $termscpDir
} catch {
    Warn "Instalace termscp selhala: $($_.Exception.Message)"
}

# ── Npcap pro rustnet ────────────────────────────────────────────────────────
# rustnet zachytává pakety přes Npcap. Npcap není ve wingetu a bezplatná verze neumí tichou
# instalaci. Skript stáhne aktuální instalátor z npcap.com a spustí ho. Výchozí volby v dialogu stačí.
$npcapDll = Join-Path $env:SystemRoot 'System32\Npcap\wpcap.dll'
if (Test-Path $npcapDll) {
    Info 'Npcap už je nainstalovaný'
} else {
    try {
        $page = Invoke-WebRequest 'https://npcap.com/' -UseBasicParsing
        if ($page.Content -notmatch 'dist/(npcap-[\d.]+\.exe)') { throw 'na npcap.com chybí odkaz na instalátor' }
        $npcapName = $Matches[1]
        $npcapExe  = Join-Path ([IO.Path]::GetTempPath()) $npcapName
        Info "Stahuji $npcapName (potřebuje ho rustnet)"
        Invoke-WebRequest "https://npcap.com/dist/$npcapName" -OutFile $npcapExe -UseBasicParsing
        Info 'Spouštím instalátor Npcap: potvrďte oprávnění správce a nechte výchozí volby'
        try {
            Start-Process $npcapExe -Verb RunAs -Wait
        } finally {
            Remove-Item $npcapExe -ErrorAction SilentlyContinue
        }
        if (Test-Path $npcapDll) { Info 'Npcap je nainstalovaný' } else { throw 'instalátor skončil bez instalace' }
    } catch {
        Warn "Npcap se nenainstaloval: $($_.Exception.Message)"
        Warn '  rustnet bez Npcap nezachytává pakety. Ručně: https://npcap.com/#download (výchozí nastavení)'
    }
}

# ── Execution policy (bez ní PowerShell profil nenačte) ──────────────────────
# Skript běží s -ExecutionPolicy Bypass, takže Get-ExecutionPolicy vrátí Bypass
# (rozsah Process). Pro nová okna rozhoduje první definovaný rozsah kromě Process.
$policy = Get-ExecutionPolicy -List |
    Where-Object { $_.Scope -ne 'Process' -and $_.ExecutionPolicy -ne 'Undefined' } |
    Select-Object -First 1 -ExpandProperty ExecutionPolicy
if (-not $policy -or $policy -in 'Restricted', 'AllSigned') {
    Info 'Nastavuji ExecutionPolicy RemoteSigned pro aktuálního uživatele'
    try {
        Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    } catch {
        Warn "ExecutionPolicy nejde změnit (pravděpodobně skupinová politika): $($_.Exception.Message)"
        Warn '  Ručně: Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned'
    }
}

# ── Moduly PowerShellu: PSReadLine 2.2+ a PSFzf ──────────────────────────────
# PowerShell Gallery vyžaduje TLS 1.2 – je zapnutý už v kroku termscp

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

# ── Midnight Commander: skin Catppuccin ──────────────────────────────────────
# mcwin32: skiny v %LOCALAPPDATA%\Midnight Commander\skins, konfigurace v %APPDATA%\Midnight Commander.
# Repozitář skinu je mimo složku skins, jinak by ho mc nabízel jako další skin.
# mcwin32 nepoužívá schéma Windows Terminalu: názvy barev (blue, magenta, ...) převádí na výchozí
# paletu konzole Windows. Skript proto vytvoří skiny catppuccin-<varianta> s pevnými barvami #rrggbb.
# Hodnoty barev bere ze souboru windows-terminal-catppuccin.json.
if (Get-Command git -ErrorAction SilentlyContinue) {
    $mcData   = Join-Path $env:LOCALAPPDATA 'Midnight Commander'
    $mcConfig = Join-Path $env:APPDATA 'Midnight Commander'
    $mcRepo   = Join-Path $mcData 'catppuccin-repo'
    $mcSkins  = Join-Path $mcData 'skins'
    New-Item -ItemType Directory -Force -Path $mcSkins, $mcConfig | Out-Null

    if (Test-Path (Join-Path $mcRepo '.git')) {
        Info 'Aktualizace skinu Catppuccin pro mc'
        git -C $mcRepo pull --ff-only --quiet
    } else {
        Info 'Klonuji skin Catppuccin pro mc'
        git clone -c core.autocrlf=false -c core.eol=lf --depth 1 --quiet https://github.com/catppuccin/mc $mcRepo
    }

    $skinSource = Join-Path $mcRepo 'catppuccin.ini'
    if (Test-Path $skinSource) {
        $utf8 = [Text.UTF8Encoding]::new($false)

        # Název barvy v mc -> klíč ve schématu Windows Terminalu
        $mcColors = @{
            black = 'black'; red = 'red'; green = 'green'; brown = 'yellow'
            blue = 'blue'; magenta = 'purple'; cyan = 'cyan'; lightgray = 'white'
            gray = 'brightBlack'; brightred = 'brightRed'; brightgreen = 'brightGreen'; yellow = 'brightYellow'
            brightblue = 'brightBlue'; brightmagenta = 'brightPurple'; brightcyan = 'brightCyan'; white = 'brightWhite'
            default = 'background'
        }
        $schemes   = ([IO.File]::ReadAllText((Join-Path $RepoDir 'windows-terminal-catppuccin.json'), $utf8) | ConvertFrom-Json).schemes
        $skinLines = [IO.File]::ReadAllLines($skinSource, $utf8)
        foreach ($scheme in $schemes) {
            $skinLinesOut = foreach ($line in $skinLines) {
                if ($line -match '^\s*description\s*=') {
                    "    description = $($scheme.name)"
                    '    truecolors = true'
                } elseif ($line -match '^(\s*[\w-]+\s*=\s*)([^;]*;.*)$') {
                    # Řádek s barvami: <klíč> = <popředí>;<pozadí>;<atributy>
                    $key = $Matches[1]
                    $values = foreach ($value in $Matches[2].Split(';')) {
                        $name = $value.Trim()
                        if ($name -and $mcColors.ContainsKey($name)) { $scheme.($mcColors[$name]).ToLower() } else { $name }
                    }
                    $key + ($values -join ';')
                } else { $line }
            }
            $skinFile = ($scheme.name -replace ' ', '-').ToLower() + '.ini'
            [IO.File]::WriteAllLines((Join-Path $mcSkins $skinFile), [string[]]$skinLinesOut, $utf8)
        }

        # Varianta podle schématu ve Windows Terminalu, jinak Macchiato
        $mcSkin = 'catppuccin-macchiato'
        $wtSettings = Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'
        if ((Test-Path $wtSettings) -and
            [IO.File]::ReadAllText($wtSettings, $utf8) -match '"colorScheme"\s*:\s*"Catppuccin (Latte|Frappe|Macchiato|Mocha)"') {
            $mcSkin = 'catppuccin-' + $Matches[1].ToLower()
        }

        # Nastavení skinu v souboru ini (sekce [Midnight-Commander])
        $mcIni = Join-Path $mcConfig 'ini'
        $list  = New-Object 'System.Collections.Generic.List[string]'
        if (Test-Path $mcIni) { $list.AddRange([string[]][IO.File]::ReadAllLines($mcIni, $utf8)) }

        $skinIndex = -1
        for ($i = 0; $i -lt $list.Count; $i++) { if ($list[$i] -match '^skin=') { $skinIndex = $i; break } }
        if ($skinIndex -ge 0) {
            # Ručně vybranou variantu catppuccin-<varianta> skript nemění
            if ($list[$skinIndex] -match '^skin=(catppuccin-(latte|frappe|macchiato|mocha))\s*$') { $mcSkin = $Matches[1] }
            $list[$skinIndex] = "skin=$mcSkin"
        } else {
            $section = $list.IndexOf('[Midnight-Commander]')
            if ($section -ge 0) {
                $list.Insert($section + 1, "skin=$mcSkin")
            } else {
                if ($list.Count -gt 0) { $list.Add('') }
                $list.Add('[Midnight-Commander]')
                $list.Add("skin=$mcSkin")
            }
        }
        [IO.File]::WriteAllLines($mcIni, $list.ToArray(), $utf8)
        Info "mc: skin $mcSkin nastaven"
    } else {
        Warn 'Skin Catppuccin pro mc se nepodařilo stáhnout'
    }
} else {
    Warn 'git není v PATH – skin pro mc se nenainstaloval. Spusťte skript znovu v novém okně.'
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

# ── Konfigurace Neovimu (volitelně) ──────────────────────────────────────────
# Skript nabídne Omarchy LazyVim. Pokud ho odmítnete (nebo se nestáhne), nabídne NvChad.
# Neovim na Windows čte konfiguraci z %LOCALAPPDATA%\nvim a data ukládá do %LOCALAPPDATA%\nvim-data.
# Stávající složky se přesunou do záloh *.bak.<datum>, aby se staré pluginy nemíchaly s novými.
$nvimConfig = Join-Path $env:LOCALAPPDATA 'nvim'

function Backup-Nvim {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    foreach ($dir in $nvimConfig, (Join-Path $env:LOCALAPPDATA 'nvim-data')) {
        if (Test-Path $dir) {
            Move-Item $dir "$dir.bak.$stamp"
            Info "Záloha: $dir.bak.$stamp"
        }
    }
}

function Start-Nvim {
    if (Get-Command nvim -ErrorAction SilentlyContinue) {
        Info 'Spouštím nvim – první start stáhne pluginy. Ukončení: :q'
        nvim
    } else {
        Warn 'nvim není v PATH – spusťte ho ručně v novém okně.'
    }
}

# LazyVim starter + úpravy z balíčku omarchy-nvim (https://github.com/omacom/omarchy-pkgs).
# Vynechává omarchy-theme-hotreload.lua: závisí na systému motivů Omarchy.
function Get-OmarchyLazyVim([string]$Destination) {
    $base = 'https://raw.githubusercontent.com/omacom/omarchy-pkgs/master/pkgbuilds/omarchy-nvim'
    git clone -c core.autocrlf=false -c core.eol=lf --depth 1 --quiet https://github.com/LazyVim/starter $Destination
    if ($LASTEXITCODE -ne 0) { throw "git clone skončil s kódem $LASTEXITCODE" }
    # Starter je základ vlastní konfigurace – historie repozitáře není potřeba
    Remove-Item (Join-Path $Destination '.git') -Recurse -Force

    $files = @(
        'lazyvim.json'
        'lua\config\options.lua'
        'lua\config\remote_clipboard.lua'
        'lua\plugins\all-themes.lua'
        'lua\plugins\disable-news-alert.lua'
        'lua\plugins\lualine-transparent.lua'
        'lua\plugins\snacks-animated-scrolling-off.lua'
        'plugin\after\transparency.lua'
    )
    foreach ($file in $files) {
        $target = Join-Path $Destination $file
        New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
        Invoke-WebRequest "$base/$(Split-Path $file -Leaf)" -OutFile $target -UseBasicParsing
    }

    # V Omarchy je theme.lua odkaz na aktuální motiv systému, tady pevné schéma
    $theme = @(
        '-- Barevné schéma. Náhled ostatních: Space U C'
        'return {'
        '  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin-macchiato" } },'
        '}'
    ) -join "`n"
    [IO.File]::WriteAllText((Join-Path $Destination 'lua\plugins\theme.lua'), "$theme`n", [Text.UTF8Encoding]::new($false))
}

$omarchyInstalled = $false
$answer = Read-Host 'Nainstalovat Omarchy LazyVim (konfigurace pro Neovim)? [y/N]'
if ($answer -match '^[yYaA]$') {
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Warn 'git není v PATH – Omarchy LazyVim se nenainstaloval. Spusťte skript znovu v novém okně.'
    } else {
        # nvim-treesitter překládá parsery: potřebuje kompilátor C a tree-sitter CLI
        if (-not (Get-Command tree-sitter -ErrorAction SilentlyContinue)) {
            Install-WingetPackage 'tree-sitter.tree-sitter-cli'
        }
        if (-not (Get-Command gcc, cl -ErrorAction SilentlyContinue)) {
            Install-WingetPackage 'BrechtSanders.WinLibs.POSIX.UCRT'
        }
        Update-SessionPath

        # Nejdřív stáhnout vedle, aby při chybě zůstala stávající konfigurace na místě
        $staging = "$nvimConfig.new"
        if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
        Info 'Stahuji LazyVim starter a úpravy z Omarchy'
        try {
            Get-OmarchyLazyVim $staging
            Backup-Nvim
            Move-Item $staging $nvimConfig
            $omarchyInstalled = $true
        } catch {
            Warn "Instalace Omarchy LazyVim selhala: $($_.Exception.Message)"
            if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
        }
        if ($omarchyInstalled) { Start-Nvim }
    }
}

# Starter konfigurace z https://github.com/NvChad/starter
if (-not $omarchyInstalled) {
    $answer = Read-Host 'Nainstalovat NvChad (konfigurace pro Neovim)? [y/N]'
    if ($answer -match '^[yYaA]$') {
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
            Warn 'git není v PATH – NvChad se nenainstaloval. Spusťte skript znovu v novém okně.'
        } else {
            Backup-Nvim
            Info "Klonuji NvChad starter do $nvimConfig"
            git clone --depth 1 --quiet https://github.com/NvChad/starter $nvimConfig
            if ($LASTEXITCODE -ne 0) {
                Warn "Klonování NvChad selhalo (kód $LASTEXITCODE)"
            } else {
                # Starter je základ vlastní konfigurace – historie repozitáře není potřeba
                Remove-Item (Join-Path $nvimConfig '.git') -Recurse -Force
                Start-Nvim
            }
        }
    }
}

Info 'Hotovo. Zavřete okno a otevřete nové okno Windows PowerShellu.'
Warn 'Symboly větve a baterie v promptu vyžadují v terminálu písmo Nerd Font.'
