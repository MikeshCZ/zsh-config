# Konfigurace shellu pro macOS, Arch Linux (WSL) a Windows

Tento repozitář obsahuje konfiguraci shellu zsh pro macOS a Arch Linux (WSL), profil pro Windows PowerShell 5.1 a tři instalační skripty. Skripty nainstalují všechny potřebné nástroje. Skripty také nasadí konfigurační soubory.

## Obsah repozitáře

| Soubor | Popis |
|---|---|
| `zshrc` | Konfigurace zsh. Cílové umístění je `~/.zshrc`. |
| `starship.toml` | Konfigurace promptu Starship. Cílové umístění je `~/.config/starship.toml`. |
| `install-macos.sh` | Instalační skript pro macOS. Skript používá Homebrew. |
| `install-arch-wsl.sh` | Instalační skript pro Arch Linux ve WSL. Skript používá pacman. |
| `install-windows.ps1` | Instalační skript pro Windows PowerShell 5.1. Skript používá winget. |
| `powershell-profile.ps1` | Profil Windows PowerShellu. Cílové umístění je `$PROFILE`. |
| `windows-terminal-catppuccin.json` | Barevná schémata a motivy Catppuccin pro Windows Terminal. Instalační skripty z nich berou barvy skinů pro `mc`. |
| `mc-skins.awk` | Skript, který na macOS a Arch Linuxu vytvoří skiny Catppuccin pro `mc`. |
| `colorscripts/` | Skripty s barevnými obrázky a soubor `colorscript.zsh` s funkcí `colorscript`. Cílové umístění je `~/.config/colorscripts`. |
| `.gitattributes` | Nastavení Gitu. Soubory mají v každém klonu konce řádků LF. |
| `LICENSE` | Licence tohoto projektu (MIT). |
| `LICENSE-catppuccin` | Licence barevných schémat a palet Catppuccin (MIT). |
| `LICENSE-shell-color-scripts` | Licence skriptů z projektu Shell Color Scripts (MIT). |

## Co instalace nastaví

- Shell zsh s frameworkem Oh My Zsh.
- Prompt Starship.
- Pluginy `zsh-autosuggestions` a `zsh-syntax-highlighting`.
- Nástroje `fzf`, `zoxide`, `eza`, `bat`, `fd`, `ripgrep`, `neovim`, `lazygit` a `lazydocker` (alias `lg` a `ld`).
- Správce souborů [yazi](https://yazi-rs.github.io/) (funkce `y`). Po ukončení klávesou `q` shell přejde do poslední složky v yazi. Klávesa `Q` ukončí yazi bez změny složky.
- Monitor systémových prostředků [btop++](https://github.com/aristocratos/btop) (příkaz `btop`). Na Windows se instaluje [btop4win](https://github.com/aristocratos/btop4win), profil PowerShellu pro něj nastaví alias `btop`.
- Správce souborů pro přenos přes SFTP, SCP, FTP, S3, SMB a WebDAV [termscp](https://termscp.rs/). Na Windows ho skript stáhne z GitHubu do složky `%LOCALAPPDATA%\Programs\termscp` a přidá ji do PATH. Při dalším běhu skript termscp aktualizuje.
- Prohlížeč Markdownu v terminálu [glow](https://github.com/charmbracelet/glow). `glow soubor.md` zobrazí soubor, `glow` bez argumentu otevře procházení souborů `.md` v aktuální složce.
- Monitor síťových spojení po procesech [RustNet](https://github.com/domcyrus/rustnet) (příkaz `rustnet`). Zachytávání paketů vyžaduje vyšší oprávnění:
  - macOS: spusťte `sudo rustnet`. Bez `sudo` funguje po instalaci `brew install --cask wireshark-chmodbpf`.
  - Arch Linux: spusťte `sudo rustnet`. Bez `sudo` funguje po příkazu `sudo setcap 'cap_net_raw,cap_bpf,cap_perfmon+eip' /usr/bin/rustnet`.
  - Windows: rustnet potřebuje [Npcap](https://npcap.com/). Npcap není ve wingetu. Když chybí, skript stáhne aktuální instalátor z npcap.com a spustí ho. Potvrďte oprávnění správce a nechte výchozí volby. Bez práv správce nemusí rustnet zobrazit všechny údaje, spusťte ho jako `sudo rustnet`.
- Správce souborů Midnight Commander (`mc`) se skinem Catppuccin. Skin používá barvy schématu terminálu. Na Windows má skin pevné barvy.
- Náhodný barevný obrázek při startu shellu (funkce `colorscript`).
- Režim vi pro příkazový řádek.
- Neovim jako výchozí editor.
- Volitelně konfiguraci pro Neovim. Skript se na ni zeptá na konci instalace:
  1. `Nainstalovat Omarchy LazyVim (konfigurace pro Neovim)? [y/N]` – [LazyVim](https://www.lazyvim.org/) s úpravami z distribuce [Omarchy](https://github.com/omacom/omarchy-pkgs/tree/master/pkgbuilds/omarchy-nvim) a schématem Catppuccin Macchiato. Schéma změníte v souboru `lua/plugins/theme.lua`. Skript také nainstaluje `tree-sitter` CLI a kompilátor C, pokud chybí.
  2. `Nainstalovat NvChad (konfigurace pro Neovim)? [y/N]` – [NvChad](https://github.com/NvChad/starter). Tato otázka se zobrazí jen tehdy, když se Omarchy LazyVim nenainstaloval.

  Pokud zadáte `y`, skript přesune stávající konfiguraci a data Neovimu do zálohy `*.bak.<datum>`, stáhne vybranou konfiguraci a spustí `nvim`. První start stáhne pluginy. Konfigurace je na macOS a Linuxu ve složce `~/.config/nvim`, na Windows ve složce `%LOCALAPPDATA%\nvim`.
- Zsh jako výchozí shell.

## Požadavky

### macOS

- Připojení k internetu.
- Uživatelský účet s právy administrátora. Homebrew potřebuje heslo k účtu.

### Arch Linux (WSL)

- Windows s nainstalovaným WSL 2.
- Distribuce Arch Linux ve WSL.
- Připojení k internetu.
- Uživatel s právy `sudo`. Pokud tohoto uživatele nemáte, proveďte postup v části „Vytvořte uživatele“.

### Windows (PowerShell)

- Windows 10 nebo Windows 11.
- Aplikace App Installer (příkaz `winget`).
- Připojení k internetu.
- Písmo Nerd Font v terminálu. Prompt používá symboly z tohoto písma pro větev Gitu a pro baterii.

## Instalace na macOS

1. Otevřete aplikaci Terminál.
2. Naklonujte repozitář:
   ```bash
   git clone https://github.com/MikeshCZ/zsh-config.git ~/zsh-config
   ```
   Pokud macOS zobrazí dialog pro instalaci nástrojů pro vývojáře, klikněte na „Instalovat“. Potom příkaz spusťte znovu.
3. Přejděte do složky repozitáře:
   ```bash
   cd ~/zsh-config
   ```
4. Spusťte instalační skript:
   ```bash
   bash install-macos.sh
   ```
5. Pokud se zobrazí dialog pro instalaci Xcode Command Line Tools, klikněte na „Instalovat“.
6. Počkejte, až instalace Xcode Command Line Tools skončí. Potom spusťte skript znovu (krok 4).
7. Pokud skript požádá o heslo, zadejte heslo k účtu na Macu.
8. Skript zobrazí otázku `Nasadit zshrc do ~/.zshrc? [y/N]`. Zadejte `y` a stiskněte Enter.
9. Skript zobrazí otázku pro `starship.toml`. Zadejte `y` a stiskněte Enter.
10. Zavřete okno terminálu.
11. Otevřete nové okno terminálu.
12. Nastavte klávesu Option jako klávesu Meta. Zkratka Alt-C pro `fzf` bez tohoto nastavení nefunguje.
    - Terminál: Nastavení > Profily > Klávesnice > zapněte volbu „Use Option as Meta key“.
    - iTerm2: Settings > Profiles > Keys > nastavte „Left Option key“ na „Esc+“.

Poznámka: Pokud soubor `~/.zshrc` nebo `~/.config/starship.toml` už existuje, skript nejdříve vytvoří zálohu. Záloha má název `<soubor>.bak.<datum-čas>`.

## Instalace na Arch Linux (WSL)

### Spusťte Arch Linux

1. Otevřete Windows Terminal nebo PowerShell.
2. Zobrazte seznam distribucí:
   ```powershell
   wsl -l -v
   ```
3. Spusťte distribuci Arch Linux. Použijte název ze seznamu. Příklad:
   ```powershell
   wsl -d archlinux
   ```

### Vytvořte uživatele

Tento postup proveďte jen tehdy, když jste přihlášeni jako `root` a nemáte běžného uživatele. Místo `<uzivatel>` zadejte své uživatelské jméno.

1. Nainstalujte balíček `sudo`:
   ```bash
   pacman -Syu --needed sudo
   ```
2. Vytvořte uživatele a přidejte ho do skupiny `wheel`:
   ```bash
   useradd -m -G wheel <uzivatel>
   ```
3. Nastavte heslo uživatele:
   ```bash
   passwd <uzivatel>
   ```
4. Povolte skupině `wheel` použití `sudo`:
   ```bash
   echo '%wheel ALL=(ALL:ALL) ALL' > /etc/sudoers.d/wheel
   chmod 440 /etc/sudoers.d/wheel
   ```
5. Nastavte uživatele jako výchozího uživatele WSL:
   ```bash
   printf '[user]\ndefault=<uzivatel>\n' >> /etc/wsl.conf
   ```
6. Ukončete Arch Linux:
   ```bash
   exit
   ```
7. V PowerShellu zastavte distribuci:
   ```powershell
   wsl --terminate archlinux
   ```
8. Spusťte distribuci znovu:
   ```powershell
   wsl -d archlinux
   ```
9. Zkontrolujte přihlášeného uživatele:
   ```bash
   whoami
   ```
   Příkaz musí zobrazit `<uzivatel>`, ne `root`.

### Nainstalujte prostředí

1. Nainstalujte Git:
   ```bash
   sudo pacman -S --needed git
   ```
2. Naklonujte repozitář:
   ```bash
   git clone https://github.com/MikeshCZ/zsh-config.git ~/zsh-config
   ```
3. Přejděte do složky repozitáře:
   ```bash
   cd ~/zsh-config
   ```
4. Spusťte instalační skript:
   ```bash
   bash install-arch-wsl.sh
   ```
5. Pokud skript požádá o heslo, zadejte heslo pro `sudo`.
6. Skript zobrazí otázku `Nasadit zshrc do ~/.zshrc? [y/N]`. Zadejte `y` a stiskněte Enter.
7. Skript zobrazí otázku pro `starship.toml`. Zadejte `y` a stiskněte Enter.
8. Pokud skript zobrazí chybu příkazu `chsh`, nastavte výchozí shell ručně:
   ```bash
   chsh -s /usr/bin/zsh
   ```
9. Ukončete Arch Linux:
   ```bash
   exit
   ```
10. Spusťte distribuci znovu:
    ```powershell
    wsl -d archlinux
    ```

Poznámka: Spusťte skript jako běžný uživatel, ne jako `root`. Skript instaluje Oh My Zsh a konfiguraci do domovské složky aktuálního uživatele.

## Instalace na Windows (PowerShell 5.1)

Profil pro Windows PowerShell 5.1 nastaví prompt Starship se stejnou konfigurací jako v zsh. Profil nastaví také režim vi, návrhy z historie, fzf, zoxide, eza a bat. Profil nepoužívá zsh.

Instalační skript nainstaluje také Midnight Commander pro Windows ([mcwin32](https://github.com/adamyg/mcwin32)) se skinem Catppuccin.

Instalační skript nainstaluje také [gsudo](https://github.com/gerardog/gsudo). Profil nastaví alias `sudo` pro `gsudo`. Příkaz `sudo <příkaz>` spustí příkaz s právy administrátora, například `sudo winget upgrade --all`. Příkaz `sudo !!` spustí znovu poslední příkaz s právy administrátora.

### Nainstalujte prostředí

1. Otevřete Windows PowerShell. Nepoužívejte PowerShell 7 (`pwsh`).
2. Nainstalujte Git:
   ```powershell
   winget install --id Git.Git --exact
   ```
3. Zavřete okno a otevřete nové okno Windows PowerShellu. Nové okno načte aktualizovanou proměnnou `PATH`.
4. Naklonujte repozitář:
   ```powershell
   git clone https://github.com/MikeshCZ/zsh-config.git $HOME\zsh-config
   ```
5. Přejděte do složky repozitáře:
   ```powershell
   cd $HOME\zsh-config
   ```
6. Spusťte instalační skript:
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\install-windows.ps1
   ```
7. Skript zobrazí otázku `Nasadit powershell-profile.ps1 do ...? [y/N]`. Zadejte `y` a stiskněte Enter.
8. Skript zobrazí otázku pro `starship.toml`. Zadejte `y` a stiskněte Enter.
9. Zavřete okno a otevřete nové okno Windows PowerShellu.

Poznámka: Skript nastaví zásady spouštění (ExecutionPolicy) na `RemoteSigned` pro aktuálního uživatele. Bez tohoto nastavení PowerShell profil nenačte.

### Povolte spouštění skriptů

Ve výchozím stavu Windows nepovoluje spouštění skriptů PowerShellu. Pokud PowerShell zobrazí chybu `... cannot be loaded because running scripts is disabled on this system` (nebo `... nelze načíst, protože spouštění skriptů je v tomto systému zakázáno`), povolte spouštění skriptů:

1. Otevřete Windows PowerShell. Práva administrátora nejsou nutná.
2. Zadejte příkaz:
   ```powershell
   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
   ```
3. Pokud PowerShell zobrazí otázku na změnu zásad, zadejte `Y` a stiskněte Enter.
4. Zavřete okno a otevřete nové okno Windows PowerShellu.

Instalační skript tento příkaz provede automaticky. Příkaz zadejte ručně, když skript zobrazí varování `ExecutionPolicy nejde změnit`, nebo když se při startu PowerShellu zobrazí výše uvedená chyba pro soubor profilu.

Poznámka: Pokud zásady spouštění nastavuje skupinová politika (počítač ve firemní doméně), příkaz nastavení nezmění. Kontaktujte správce.

Poznámka: Skript nainstaluje novější modul PSReadLine. Windows PowerShell 5.1 obsahuje verzi 2.0. Tato verze nezobrazuje návrhy z historie. Nová verze se načte až v novém okně.

### Zkontrolujte instalaci

1. Zkontrolujte Starship:
   ```powershell
   starship --version
   ```
2. Zkontrolujte prompt. Prompt musí začínat barevným pásem s cestou.
3. Stiskněte Esc. Kurzor se změní na blok.
4. Stiskněte `i`. Kurzor se změní na svislou čáru.
5. Stiskněte Ctrl+R. Musí se zobrazit vyhledávání v historii příkazů (`fzf`).
6. Zadejte `ll`. Výpis musí mít barvy a sloupec se stavem Gitu (`eza`).

### Rozdíly proti zsh

| Funkce | zsh | PowerShell |
|---|---|---|
| Výpis souborů přes `eza` | `ls`, `l`, `ll`, `la`, `lt` | `l`, `ll`, `la`, `lt` |
| Zobrazení souboru přes `bat` | `cat` | `bat` |
| Úprava konfigurace | `zshconfig` | `psconfig` |
| Lokální nastavení | `~/.zshrc.local` | `profile.local.ps1` ve složce, kterou zobrazí příkaz `Split-Path $PROFILE` |
| `fzf` | Ctrl+T, Ctrl+R, Alt+C | Ctrl+T, Ctrl+R |
| Přepínání palety | `theme` | `theme` |
| Indikátor baterie | macOS ano, WSL ne | ano |
| Colorscripts | ano | ne |

Příkazy `ls` a `cat` vracejí v PowerShellu objekty pro další příkazy v rouře. Proto je profil nemění.

## Kontrola instalace

Proveďte tuto kontrolu na macOS i na Arch Linuxu.

1. Zkontrolujte výchozí shell:
   ```bash
   echo $SHELL
   ```
   Příkaz musí zobrazit cestu, která končí na `zsh`.
2. Zkontrolujte Starship:
   ```bash
   starship --version
   ```
3. Zkontrolujte prompt. Prompt musí končit znakem `❯`.
4. Stiskněte Esc. Kurzor se změní na blok a prompt se změní na `❮`.
5. Stiskněte `i`. Kurzor se změní na svislou čáru.
6. Stiskněte Ctrl-R. Musí se zobrazit vyhledávání v historii příkazů (`fzf`).
7. Zadejte `ll`. Výpis musí mít barvy a sloupec se stavem Gitu (`eza`).

## Nastavení po instalaci

### Lokální nastavení

Soubor `~/.zshrc.local` je pro nastavení jednoho počítače. Do tohoto souboru zapište například aliasy a tokeny. Soubor `~/.zshrc` tento soubor načte automaticky.

Příklad:

```bash
alias nas='ssh nas'
export GITHUB_TOKEN='...'
```

### Hosty SSH

Zapište hosty SSH do souboru `~/.ssh/config`. Zsh potom doplní název hostu po stisku Tab.

Příklad:

```
Host nas
    HostName nas.example.ts.net
    User <uzivatel>
```

## Colorscripts

Při startu shellu zobrazí funkce `colorscript` náhodný barevný obrázek. Funkce vybere jen obrázek, který se vejde do okna terminálu. Instalační skript zkopíruje obrázky do složky `~/.config/colorscripts`.

| Příkaz | Popis |
|---|---|
| `colorscript` | Zobrazí náhodný obrázek, který se vejde do okna. Stejně funguje `colorscript -r`. |
| `colorscript -l` | Zobrazí seznam obrázků, které se vejdou do okna. |
| `colorscript -a` | Zobrazí seznam všech obrázků. |
| `colorscript <název>` | Zobrazí jeden obrázek. Příklad: `colorscript arch`. |
| `colorscript -i` | Změří výšku všech obrázků a uloží ji do souboru `.heights`. |

### Přidejte vlastní obrázek

1. Zkopírujte skript s obrázkem do složky `~/.config/colorscripts`.
2. Nastavte příznak spustitelnosti:
   ```bash
   chmod +x ~/.config/colorscripts/<název>
   ```
3. Změřte výšku obrázků znovu:
   ```bash
   colorscript -i
   ```

Pokud chcete obrázek vyřadit z výběru, přesuňte ho do složky `~/.config/colorscripts/_tests`.

Poznámka: Obrázek `unowns` potřebuje `python3`. Obrázek `fetch-master-6000` potřebuje `perl`. Pokud program chybí, obrázek zobrazí chybu.

## Barevné schéma Catppuccin

Konfigurace obsahuje barvy Catppuccin ve čtyřech variantách: Latte (světlá), Frappé, Macchiato a Mocha. Výchozí varianta je Macchiato.

Barvy se nastavují na dvou místech:

- Paleta promptu Starship. Paleta mění jen barvy promptu.
- Schéma terminálu. Schéma mění barvy všech programů v terminálu, například `eza`, `mc`, `fzf` a `fastfetch`.

Nastavte na obou místech stejnou variantu.

### Přepněte paletu promptu

1. Zobrazte aktuální paletu:
   ```bash
   theme
   ```
2. Nastavte jinou paletu. Příklad pro variantu Mocha:
   ```bash
   theme mocha
   ```

Funkce `theme` přijme hodnoty `latte`, `frappe`, `macchiato` a `mocha`. Funkce změní řádek `palette` v souboru `~/.config/starship.toml`. Prompt použije novou paletu na dalším řádku. Funkce nemění schéma terminálu.

### Nastavte schéma ve Windows Terminalu

1. Otevřete Windows Terminal.
2. Stiskněte Ctrl+Shift+, (čárka). Windows Terminal otevře soubor `settings.json`.
3. Vytvořte zálohu souboru `settings.json`.
4. Otevřete soubor `windows-terminal-catppuccin.json` z tohoto repozitáře.
5. Zkopírujte čtyři objekty z pole `schemes`.
6. Vložte objekty do pole `"schemes": [ ... ]` v souboru `settings.json`. Oddělte objekty čárkou. Pokud pole `schemes` neexistuje, vytvořte ho.
7. Zkopírujte čtyři objekty z pole `themes` do pole `"themes": [ ... ]` v souboru `settings.json`. Tento krok je volitelný. Motiv mění barvy záložek a okna.
8. Uložte soubor `settings.json`.
9. Otevřete nastavení (Ctrl+,).
10. Vyberte Profily > Arch Linux > Vzhled > Barevné schéma.
11. Vyberte schéma, například „Catppuccin Macchiato“. Pokud chcete schéma pro všechny profily, nastavte ho v části Výchozí.
12. Volitelně vyberte Vzhled > Motiv > „Catppuccin Macchiato“.
13. Uložte nastavení.

### Nastavte schéma na macOS

Catppuccin má oficiální schémata pro terminály na macOS. Postup instalace je v repozitáři každého schématu.

- Terminal.app: https://github.com/catppuccin/Terminal.app
- iTerm2: https://github.com/catppuccin/iterm

### Midnight Commander

Instalační skript vytvoří na všech systémech čtyři skiny s pevnými barvami: `catppuccin-latte`, `catppuccin-frappe`, `catppuccin-macchiato` a `catppuccin-mocha`. Variantu, kterou vyberete ručně, skript při další instalaci nezmění.

Na macOS a Arch Linuxu skript nainstaluje také skin `catppuccin` a nastaví ho jako výchozí. Tento skin používá barvy schématu terminálu. Pokud terminál nemá schéma Catppuccin, skin zobrazí jiné barvy. V tom případě vyberte skin s pevnými barvami. Skiny s pevnými barvami potřebují terminál s podporou truecolor a proměnnou `COLORTERM=truecolor`. Pro Windows Terminal ji nastaví soubor `zshrc`.

Na Windows `mc` nepoužívá barvy schématu terminálu, proto tam skin `catppuccin` není. Skript nastaví variantu podle prvního schématu Catppuccin v nastavení Windows Terminalu. Pokud ho nenajde, nastaví `catppuccin-macchiato`. Když změníte schéma terminálu, změňte také skin. Funkce `mc` v profilu PowerShellu nastaví správné pozadí příkazového řádku. Bez profilu má příkazový řádek v `mc` černé pozadí.

Pokud chcete skin nastavit ručně, proveďte tyto kroky:

1. Spusťte `mc`.
2. Stiskněte F9 a vyberte Options > Appearance.
3. Vyberte skin `catppuccin-<varianta>`. Na macOS a Arch Linuxu můžete vybrat také skin `catppuccin`.
4. Stiskněte F9 a vyberte Options > Save setup.

Zdroj barev: https://catppuccin.com/palette

## Aktualizace

1. Přejděte do složky repozitáře:
   ```bash
   cd ~/zsh-config
   ```
2. Stáhněte novou verzi repozitáře:
   ```bash
   git pull
   ```
3. Spusťte instalační skript. Na macOS spusťte `bash install-macos.sh`. Na Arch Linuxu spusťte `bash install-arch-wsl.sh`. Na Windows spusťte `powershell -NoProfile -ExecutionPolicy Bypass -File .\install-windows.ps1`. Skript aktualizuje balíčky, pluginy a skin pro `mc`. Skript také zkopíruje colorscripts do složky `~/.config/colorscripts`. Soubory se stejným názvem skript přepíše.
4. Skript zobrazí otázky pro nasazení souborů `zshrc` a `starship.toml`.
   - Pokud chcete novou verzi konfigurace, zadejte `y`. Skript nejdříve vytvoří zálohu stávajícího souboru.
   - Pokud chcete stávající konfiguraci zachovat, zadejte `N`.
5. Aktualizujte Oh My Zsh:
   ```bash
   omz update
   ```

Poznámka: Zapište vlastní nastavení do souboru `~/.zshrc.local`, ne do souboru `~/.zshrc`. Aktualizace soubor `~/.zshrc` přepíše, ale soubor `~/.zshrc.local` nezmění.

Poznámka: Funkce `theme` mění řádek `palette` v souboru `~/.config/starship.toml`. Pokud nasadíte novou verzi souboru `starship.toml`, nastavte paletu znovu.

## Řešení problémů

| Problém | Příčina | Řešení |
|---|---|---|
| Skript zobrazí chybu `$'\r': command not found`. | Soubory mají konce řádků z Windows. | Ve složce repozitáře spusťte `sed -i 's/\r$//' *.sh zshrc starship.toml`. |
| Shell zobrazí zprávu `Oh My Zsh není nainstalovaný`. | Instalace Oh My Zsh neproběhla. | Spusťte instalační skript znovu. |
| PowerShell při startu zobrazí chybu „running scripts is disabled on this system“. | Zásady spouštění nepovolují profil. | Spusťte `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`. |
| PowerShell zobrazí v promptu nebo v profilu rozbitou diakritiku. | Soubor profilu nemá kódování UTF-8 s BOM. | Nasaďte soubor `powershell-profile.ps1` z repozitáře znovu. Při úpravě v editoru uložte soubor jako UTF-8 s BOM. |
| Prompt zobrazí čtverce místo symbolů. | Terminál nepoužívá kódování UTF-8 nebo písmo neobsahuje symboly. | Zkontrolujte výstup příkazu `locale`. Hodnota `LANG` musí obsahovat `UTF-8`. Nastavte v terminálu jiné písmo. |
| Zkratka Alt-C na macOS zapíše znak `ç`. | Klávesa Option nefunguje jako klávesa Meta. | Proveďte krok 12 v části „Instalace na macOS“. |
| Příkaz `tailscale` na macOS nefunguje. | CLI Tailscale není v `PATH`. | V aplikaci Tailscale použijte volbu „Install CLI“. Konfigurace také obsahuje záložní alias pro aplikaci ve složce `/Applications`. |

## Slovník pojmů

| Anglicky | Česky |
|---|---|
| shell | shell (příkazový interpret) |
| prompt | prompt (výzva příkazového řádku) |
| plugin | plugin (rozšíření) |
| package manager | správce balíčků |
| default shell | výchozí shell |
| backup | záloha |
| deploy | nasadit |
| locale | locale (jazykové a regionální nastavení) |
| palette | paleta (sada barev promptu) |
| color scheme | barevné schéma (barvy terminálu) |
| theme | motiv (barvy záložek a okna) |
| skin | skin (vzhled programu `mc`) |

## Licence

Tento projekt je pod licencí MIT. Text licence je v souboru `LICENSE`.

### Software třetích stran

Soubor `windows-terminal-catppuccin.json` obsahuje barevná schémata a motivy z repozitáře [catppuccin/windows-terminal](https://github.com/catppuccin/windows-terminal). Palety v souboru `starship.toml` používají hodnoty barev z repozitáře [catppuccin/palette](https://github.com/catppuccin/palette). Pro tyto části platí licence MIT, Copyright (c) 2021 Catppuccin. Text licence je v souboru `LICENSE-catppuccin`.

Většina skriptů ve složce `colorscripts` pochází z projektu [Shell Color Scripts](https://gitlab.com/dwt1/shell-color-scripts), který sestavil Derek Taylor (DistroTube). Pro tyto skripty platí licence MIT, Copyright (c) 2020 Derek Taylor. Text licence je v souboru `LICENSE-shell-color-scripts`.

Autor skriptů `sinucraft`, `sinucraft-2`, `sinucraft-3` a `sinucraft-4` je Michal Šára. Pro tyto soubory platí licence tohoto projektu (soubor `LICENSE`).

Instalační skripty stahují další software z jeho původních zdrojů:

- [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh)
- [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions)
- [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- [Catppuccin pro Midnight Commander](https://github.com/catppuccin/mc)
- [PSReadLine](https://github.com/PowerShell/PSReadLine) a [PSFzf](https://github.com/kelleyma49/PSFzf) z PowerShell Gallery
- balíčky ze správců balíčků Homebrew, pacman a winget

Tento repozitář neobsahuje kopii tohoto softwaru. Pro tento software platí licence v jeho repozitáři nebo balíčku.
