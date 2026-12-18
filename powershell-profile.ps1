# powershell-profile.ps1 -> $PROFILE
# Profil pro Windows PowerShell 5.1 – obdoba zshrc z tohoto repozitáře:
# Starship, PSReadLine (vi mód, návrhy z historie), fzf, zoxide, eza, bat, Neovim.
# Vlastní nastavení počítače patří do profile.local.ps1 ve stejné složce jako $PROFILE.
#
# Kódování souboru: UTF-8 s BOM. Bez BOM čte PowerShell 5.1 soubor v kódování ANSI
# a rozbije diakritiku.


# ── 1) Kódování konzole (Starship a nástroje vypisují UTF-8) ──────────────────
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding           = [Text.UTF8Encoding]::new($false)


# ── 2) Proměnné prostředí ────────────────────────────────────────────────────
$env:EDITOR = 'nvim'
$env:VISUAL = 'nvim'


# ── 3) PSReadLine: vi mód, historie, návrhy ──────────────────────────────────
Import-Module PSReadLine -ErrorAction SilentlyContinue
$psrlVersion = (Get-Module PSReadLine).Version

Set-PSReadLineOption -EditMode Vi
Set-PSReadLineOption -ViModeIndicator Cursor        # blok v normal módu, čára v insert módu
Set-PSReadLineOption -HistoryNoDuplicates
Set-PSReadLineOption -MaximumHistoryCount 100000
Set-PSReadLineOption -HistorySearchCursorMovesToEnd
Set-PSReadLineOption -BellStyle None

# V insert módu nechat nejpoužívanější emacs zkratky (jako v zshrc)
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+a' -Function BeginningOfLine
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+e' -Function EndOfLine
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+w' -Function BackwardKillWord
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+u' -Function BackwardDeleteLine
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+k' -Function ForwardDeleteLine

# Historie podle už napsaného začátku: šipky, Ctrl+P/N a k/j v normal módu
Set-PSReadLineKeyHandler -ViMode Insert  -Chord 'UpArrow'   -Function HistorySearchBackward
Set-PSReadLineKeyHandler -ViMode Insert  -Chord 'DownArrow' -Function HistorySearchForward
Set-PSReadLineKeyHandler -ViMode Insert  -Chord 'Ctrl+p'    -Function HistorySearchBackward
Set-PSReadLineKeyHandler -ViMode Insert  -Chord 'Ctrl+n'    -Function HistorySearchForward
Set-PSReadLineKeyHandler -ViMode Command -Chord 'k'         -Function HistorySearchBackward
Set-PSReadLineKeyHandler -ViMode Command -Chord 'j'         -Function HistorySearchForward

# Tab: menu s možnostmi doplnění (jako v zsh)
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Tab' -Function MenuComplete

# Návrhy z historie (obdoba zsh-autosuggestions). Vyžaduje PSReadLine 2.1+,
# Windows PowerShell 5.1 má vestavěnou verzi 2.0 – novější instaluje install-windows.ps1.
if ($psrlVersion -ge [version]'2.1.0') {
    Set-PSReadLineOption -PredictionSource History
    Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+Spacebar' -Function AcceptSuggestion
    Set-PSReadLineKeyHandler -ViMode Insert -Chord 'RightArrow'    -Function ForwardChar
}
if ($psrlVersion -ge [version]'2.2.0') {
    Set-PSReadLineOption -PredictionViewStyle InlineView
}
# "v" v normal módu otevře příkaz v $env:VISUAL (výchozí chování PSReadLine)


# ── 4) fzf (modul PSFzf): Ctrl+T soubory, Ctrl+R historie ────────────────────
if ((Get-Command fzf -ErrorAction SilentlyContinue) -and (Get-Module -ListAvailable PSFzf)) {
    if (Get-Command fd -ErrorAction SilentlyContinue) {
        $env:FZF_DEFAULT_COMMAND = 'fd --type f --hidden --follow --exclude .git'
        $env:FZF_CTRL_T_COMMAND  = $env:FZF_DEFAULT_COMMAND
    }
    $env:FZF_DEFAULT_OPTS = '--height 40% --layout reverse --border --info inline'
    Import-Module PSFzf
    Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
}


# ── 5) Moderní CLI nástroje ──────────────────────────────────────────────────
# ls a cat zůstávají příkazy PowerShellu (vracejí objekty pro roury).
# Pro výpis přes eza použijte l / ll / la / lt, pro zvýraznění souborů bat.
if (Get-Command eza -ErrorAction SilentlyContinue) {
    function l  { eza -l  --icons=auto --group-directories-first --time-style=long-iso @args }
    function ll { eza -l  --icons=auto --git --group-directories-first --time-style=long-iso @args }
    function la { eza -la --icons=auto --git --group-directories-first --time-style=long-iso @args }
    function lt { eza --tree --icons=auto --level=2 --group-directories-first @args }
}

Set-Alias -Name vim -Value nvim
Set-Alias -Name vi  -Value nvim
Set-Alias -Name lg  -Value lazygit
Set-Alias -Name ld  -Value lazydocker
# btop4win: stejný příkaz btop jako na macOS a Linuxu
if (-not (Get-Command btop -ErrorAction SilentlyContinue) -and (Get-Command btop4win -ErrorAction SilentlyContinue)) {
    Set-Alias -Name btop -Value btop4win
}

# yazi: y spustí správce souborů, po ukončení (q) PowerShell přejde do poslední složky.
# Ukončení bez změny složky: Q
function y {
    $tmp = (New-TemporaryFile).FullName
    yazi @args --cwd-file="$tmp"
    $cwd = Get-Content -LiteralPath $tmp -Encoding UTF8 -Raw
    if ($cwd -and $cwd -ne $PWD.Path) {
        Set-Location -LiteralPath (Resolve-Path -LiteralPath $cwd).Path
    }
    Remove-Item -LiteralPath $tmp
}
# yazi na Windows rozpoznává typ souborů programem file.exe z Gitu pro Windows
if (-not $env:YAZI_FILE_ONE) {
    $fileExe = Join-Path $env:ProgramFiles 'Git\usr\bin\file.exe'
    if (Test-Path $fileExe) { $env:YAZI_FILE_ONE = $fileExe }
}
function psconfig { nvim $PROFILE }

# gsudo: sudo <příkaz> spustí příkaz jako správce, sudo !! zopakuje poslední příkaz.
# Alias má přednost před vestavěným sudo.exe z Windows 11.
if (Get-Command gsudo -ErrorAction SilentlyContinue) {
    Set-Alias -Name sudo -Value gsudo
}

# Midnight Commander (mcwin32). Instalátor nemusí přidat mc do PATH, proto se hledá i ve složce programu.
$mcExe = @(
    (Get-Command mc -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
    foreach ($dir in ${env:ProgramFiles(x86)}, $env:ProgramFiles) {
        if ($dir) { Join-Path $dir 'Midnight Commander\mc.exe' }
    }
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if ($mcExe) {
    # mcwin32 kreslí výchozí pozadí a text (příkazový řádek, tipy) barvami 0 a 7 z palety konzole.
    # Funkce je po dobu běhu mc změní na pozadí a text varianty Catppuccin podle skinu, potom je vrátí.
    function mc {
        # varianta = pozadí, text (pro mc); barva 0, barva 7 (schéma terminálu)
        $palettes = @{
            latte     = 'ef/f1/f5', '4c/4f/69', '5c/5f/77', 'ac/b0/be'
            frappe    = '30/34/46', 'c6/d0/f5', '51/57/6d', 'b5/bf/e2'
            macchiato = '24/27/3a', 'ca/d3/f5', '49/4d/64', 'b8/c0/e0'
            mocha     = '1e/1e/2e', 'cd/d6/f4', '45/47/5a', 'ba/c2/de'
        }
        $ini     = Join-Path $env:APPDATA 'Midnight Commander\ini'
        $skin    = if (Test-Path $ini) { Select-String -Path $ini -Pattern '^skin=catppuccin-(\w+)' | Select-Object -First 1 }
        $palette = if ($skin) { $palettes[$skin.Matches[0].Groups[1].Value] }
        if (-not $palette -or [Console]::IsOutputRedirected) { & $mcExe @args; return }

        $osc = "$([char]27)]4;{0};rgb:{1}$([char]7)"
        try {
            [Console]::Write(($osc -f 0, $palette[0]) + ($osc -f 7, $palette[1]))
            & $mcExe @args
        } finally {
            [Console]::Write(($osc -f 0, $palette[2]) + ($osc -f 7, $palette[3]))
        }
    }
}


# ── 6) Tailscale ─────────────────────────────────────────────────────────────
$tailscaleExe = Join-Path $env:ProgramFiles 'Tailscale\tailscale.exe'
if (-not (Get-Command tailscale -ErrorAction SilentlyContinue) -and (Test-Path $tailscaleExe)) {
    Set-Alias -Name tailscale -Value $tailscaleExe
}
if (Get-Command tailscale -ErrorAction SilentlyContinue) {
    Set-Alias -Name ts -Value tailscale
    function tss    { tailscale status @args }
    function tsip   { tailscale ip -4 @args }
    function tsping { tailscale ping @args }
}


# ── 7) Přepínání palety Catppuccin ve Starshipu ──────────────────────────────
# theme            vypíše aktuální paletu
# theme <paleta>   přepne paletu (latte | frappe | macchiato | mocha), Tab doplní název
function theme {
    param(
        [ValidateSet('latte', 'frappe', 'macchiato', 'mocha')]
        [string]$Name
    )
    $cfg = if ($env:STARSHIP_CONFIG) { $env:STARSHIP_CONFIG } else { Join-Path $HOME '.config\starship.toml' }
    # Get-Content/Set-Content v PS 5.1 neumí UTF-8 bez BOM – číst a zapisovat přes .NET
    $utf8  = [Text.UTF8Encoding]::new($false)
    $lines = [IO.File]::ReadAllLines($cfg, $utf8)
    if (-not $Name) {
        $lines | Where-Object { $_ -match '^palette = ' }
        return
    }
    $lines = @($lines -replace '^palette = .*', "palette = `"catppuccin_$Name`"")
    [IO.File]::WriteAllLines($cfg, $lines, $utf8)
}


# ── 8) Lokální nastavení, prompt, zoxide (pořadí je důležité) ────────────────
$localProfile = Join-Path (Split-Path $PROFILE) 'profile.local.ps1'
if (Test-Path $localProfile) { . $localProfile }

if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (& starship init powershell)
}

# zoxide musí být na konci profilu: z <část názvu>, zi = interaktivně
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init powershell | Out-String) })
}
