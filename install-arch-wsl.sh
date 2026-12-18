#!/usr/bin/env bash
# Instalace zsh prostředí – Arch Linux (WSL, pacman)
# Použití: bash install-arch-wsl.sh
# Volitelně dej vedle skriptu soubory zshrc a starship.toml – skript je nabídne nasadit.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSH_DIR="$HOME/.oh-my-zsh"
ZSH_CUSTOM_DIR="$ZSH_DIR/custom"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*"; }

# sudo jen když nejsme root (čerstvá ArchWSL instance často běží jako root)
if [[ $EUID -eq 0 ]]; then SUDO=""; else SUDO="sudo"; fi

if [[ $EUID -eq 0 ]]; then
  warn "Běžíš jako root – Oh My Zsh a konfigurace se nainstalují do /root."
  warn "Pro běžného uživatele spusť skript znovu pod ním."
fi

# ── Balíčky ──────────────────────────────────────────────────────────────────
PACKAGES=(
  zsh git curl
  starship fzf zoxide eza bat fd ripgrep
  neovim mc lazygit lazydocker yazi btop termscp glow rustnet
)

info "Aktualizace systému a instalace balíčků"
$SUDO pacman -Syu --needed --noconfirm "${PACKAGES[@]}"

# ── Locale (UTF-8 kvůli symbolům v promptu a diakritice) ─────────────────────
if ! locale -a 2>/dev/null | grep -qi '^en_US\.utf8$'; then
  info "Generuji locale en_US.UTF-8"
  $SUDO sed -i 's/^#\s*en_US\.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
  $SUDO locale-gen
  [[ -f /etc/locale.conf ]] || echo 'LANG=en_US.UTF-8' | $SUDO tee /etc/locale.conf >/dev/null
fi

# ── Oh My Zsh ────────────────────────────────────────────────────────────────
if [[ -d $ZSH_DIR ]]; then
  info "Oh My Zsh už je nainstalovaný"
else
  info "Instalace Oh My Zsh"
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc
fi

# ── Pluginy ──────────────────────────────────────────────────────────────────
clone_or_update() {
  local repo=$1 dest=$2
  if [[ -d $dest/.git ]]; then
    info "Aktualizace $(basename "$dest")"
    git -C "$dest" pull --ff-only --quiet
  else
    info "Klonuji $(basename "$dest")"
    # autocrlf=false: globální core.autocrlf=true by do skriptů vložilo CRLF a zsh je nenačte
    git clone -c core.autocrlf=false -c core.eol=lf --depth 1 --quiet "$repo" "$dest"
  fi
}
clone_or_update https://github.com/zsh-users/zsh-autosuggestions     "$ZSH_CUSTOM_DIR/plugins/zsh-autosuggestions"
clone_or_update https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM_DIR/plugins/zsh-syntax-highlighting"

# ── Midnight Commander: skin Catppuccin ──────────────────────────────────────
# Repozitář musí být mimo složku skins, jinak ho mc nabízí jako další skin.
MC_SHARE="$HOME/.local/share/mc"
mkdir -p "$MC_SHARE/skins"
clone_or_update https://github.com/catppuccin/mc "$MC_SHARE/catppuccin-repo"
ln -sf "$MC_SHARE/catppuccin-repo/catppuccin.ini" "$MC_SHARE/skins/catppuccin.ini"
# Skin catppuccin používá barvy schématu terminálu. Navíc vytvořit skiny
# catppuccin-<varianta> s pevnými barvami (latte, frappe, macchiato, mocha).
awk -v out="$MC_SHARE/skins" -f "$SCRIPT_DIR/mc-skins.awk" \
  "$SCRIPT_DIR/windows-terminal-catppuccin.json" "$MC_SHARE/catppuccin-repo/catppuccin.ini"

# Nastavení skinu v ~/.config/mc/ini (sekce [Midnight-Commander]).
# Ručně vybranou variantu catppuccin-<varianta> skript nemění.
MC_SKIN=catppuccin
MC_INI="$HOME/.config/mc/ini"
mkdir -p "$(dirname "$MC_INI")"
if [[ ! -f $MC_INI ]]; then
  printf '[Midnight-Commander]\nskin=catppuccin\n' > "$MC_INI"
elif grep -qE '^skin=catppuccin-(latte|frappe|macchiato|mocha)$' "$MC_INI"; then
  MC_SKIN="$(sed -n 's/^skin=//p' "$MC_INI" | head -n 1)"
elif grep -q '^skin=' "$MC_INI"; then
  sed -i.bak 's/^skin=.*/skin=catppuccin/' "$MC_INI" && rm -f "$MC_INI.bak"
elif grep -q '^\[Midnight-Commander\]' "$MC_INI"; then
  sed -i.bak '/^\[Midnight-Commander\]/a\
skin=catppuccin' "$MC_INI" && rm -f "$MC_INI.bak"
else
  printf '\n[Midnight-Commander]\nskin=catppuccin\n' >> "$MC_INI"
fi
info "mc: skin $MC_SKIN nastaven"

# ── Konfigurační soubory (jen se souhlasem, se zálohou) ──────────────────────
deploy() {
  local src=$1 dest=$2 answer
  [[ -f $src ]] || return 0
  read -r -p "Nasadit $(basename "$src") do $dest? [y/N] " answer
  [[ $answer =~ ^[yYaA]$ ]] || return 0
  mkdir -p "$(dirname "$dest")"
  if [[ -e $dest ]]; then
    cp -p "$dest" "$dest.bak.$(date +%Y%m%d-%H%M%S)"
    info "Záloha: $dest.bak.*"
  fi
  cp "$src" "$dest"
  info "Nasazeno: $dest"
}
deploy "$SCRIPT_DIR/zshrc"         "$HOME/.zshrc"
deploy "$SCRIPT_DIR/starship.toml" "$HOME/.config/starship.toml"

# ── Colorscripts (náhodný obrázek při startu shellu) ─────────────────────────
# Kopíruje soubory z repozitáře do ~/.config/colorscripts. Vlastní soubory v cíli zůstanou.
if [[ -d $SCRIPT_DIR/colorscripts ]]; then
  CS_DIR="$HOME/.config/colorscripts"
  info "Kopíruji colorscripts do $CS_DIR"
  mkdir -p "$CS_DIR"
  cp -R "$SCRIPT_DIR/colorscripts/." "$CS_DIR/"
  # Git na Windows (core.filemode=false) ukládá soubory bez příznaku spustitelnosti.
  # Losování vybírá jen spustitelné soubory, proto ho nastavit tady.
  # colorscript.zsh se načítá přes source a spustitelný být nesmí, jinak by ho losování vybralo.
  find "$CS_DIR" -maxdepth 1 -type f ! -name '.*' ! -name 'colorscript.zsh' -exec chmod +x {} +
  chmod -x "$CS_DIR/colorscript.zsh" 2>/dev/null || true
fi

# ── Výchozí shell ────────────────────────────────────────────────────────────
# Cesta musí být uvedená v /etc/shells. Na Archu je /usr/sbin jen odkaz na /usr/bin,
# takže "command -v zsh" může vrátit /usr/sbin/zsh, kterou chsh odmítne.
ZSH_BIN="$(grep -m1 -E '^/usr/bin/zsh$' /etc/shells || grep -m1 -E '/zsh$' /etc/shells || true)"
if [[ -z $ZSH_BIN ]]; then
  ZSH_BIN="$(command -v zsh)"
  info "Přidávám $ZSH_BIN do /etc/shells"
  echo "$ZSH_BIN" | $SUDO tee -a /etc/shells >/dev/null
fi
CURRENT_SHELL="$(getent passwd "$USER" | cut -d: -f7)"
if [[ $(readlink -f "$CURRENT_SHELL") != "$(readlink -f "$ZSH_BIN")" ]]; then
  info "Nastavuji zsh jako výchozí shell"
  chsh -s "$ZSH_BIN" || warn "chsh selhal – spusť ručně: chsh -s $ZSH_BIN"
fi

# ── Konfigurace Neovimu (volitelně) ──────────────────────────────────────────
# Skript nabídne Omarchy LazyVim. Pokud ho odmítneš (nebo se nestáhne), nabídne NvChad.
# Stávající konfigurace a data nvim se přesunou do záloh *.bak.<datum>,
# aby se staré pluginy nemíchaly s novými.
NVIM_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

backup_nvim() {
  local stamp dir
  stamp="$(date +%Y%m%d-%H%M%S)"
  for dir in "$NVIM_CONFIG" \
             "${XDG_DATA_HOME:-$HOME/.local/share}/nvim" \
             "${XDG_STATE_HOME:-$HOME/.local/state}/nvim"; do
    if [[ -e $dir ]]; then
      mv "$dir" "$dir.bak.$stamp" || return 1
      info "Záloha: $dir.bak.$stamp"
    fi
  done
}

# LazyVim starter + úpravy z balíčku omarchy-nvim (https://github.com/omacom/omarchy-pkgs).
# Vynechává omarchy-theme-hotreload.lua: závisí na systému motivů Omarchy.
# Funkce běží v podmínce, kde "set -e" neplatí, proto jsou kroky spojené přes && a ||.
fetch_omarchy_lazyvim() {
  local dest=$1 file
  local base="https://raw.githubusercontent.com/omacom/omarchy-pkgs/master/pkgbuilds/omarchy-nvim"
  git clone -c core.autocrlf=false -c core.eol=lf --depth 1 --quiet https://github.com/LazyVim/starter "$dest" || return 1
  # Starter je základ vlastní konfigurace – historie repozitáře není potřeba
  rm -rf "$dest/.git"
  for file in lazyvim.json \
              lua/config/options.lua \
              lua/config/remote_clipboard.lua \
              lua/plugins/all-themes.lua \
              lua/plugins/disable-news-alert.lua \
              lua/plugins/lualine-transparent.lua \
              lua/plugins/snacks-animated-scrolling-off.lua \
              plugin/after/transparency.lua; do
    mkdir -p "$(dirname "$dest/$file")" &&
      curl -fsSL "$base/$(basename "$file")" -o "$dest/$file" || return 1
  done
  # V Omarchy je theme.lua odkaz na aktuální motiv systému, tady pevné schéma
  cat > "$dest/lua/plugins/theme.lua" <<'EOF'
-- Barevné schéma. Náhled ostatních: Space U C
return {
  { "LazyVim/LazyVim", opts = { colorscheme = "catppuccin-macchiato" } },
}
EOF
}

# Vrací 0, když se konfigurace nainstalovala
install_omarchy_lazyvim() {
  local answer tmp
  read -r -p "Nainstalovat Omarchy LazyVim (konfigurace pro Neovim)? [y/N] " answer
  [[ $answer =~ ^[yYaA]$ ]] || return 1
  # nvim-treesitter překládá parsery: potřebuje kompilátor C a tree-sitter CLI
  $SUDO pacman -S --needed --noconfirm gcc tree-sitter-cli ||
    warn "Instalace gcc a tree-sitter-cli selhala – zvýraznění syntaxe nemusí fungovat."
  # Nejdřív stáhnout vedle, aby při chybě zůstala stávající konfigurace na místě
  info "Stahuji LazyVim starter a úpravy z Omarchy"
  tmp="$(mktemp -d)" || return 1
  if ! fetch_omarchy_lazyvim "$tmp/nvim"; then
    rm -rf "$tmp"
    warn "Stažení Omarchy LazyVim selhalo – stávající konfigurace zůstala beze změny."
    return 1
  fi
  backup_nvim && mkdir -p "$(dirname "$NVIM_CONFIG")" && mv "$tmp/nvim" "$NVIM_CONFIG" || {
    warn "Nasazení do $NVIM_CONFIG selhalo. Stažená konfigurace zůstala v $tmp/nvim"
    return 1
  }
  rmdir "$tmp"
  info "Spouštím nvim – první start stáhne pluginy. Ukončení: :q"
  nvim || true
}

# Starter konfigurace z https://github.com/NvChad/starter
install_nvchad() {
  local answer
  read -r -p "Nainstalovat NvChad (konfigurace pro Neovim)? [y/N] " answer
  [[ $answer =~ ^[yYaA]$ ]] || return 0
  backup_nvim
  info "Klonuji NvChad starter do $NVIM_CONFIG"
  git clone -c core.autocrlf=false -c core.eol=lf --depth 1 --quiet https://github.com/NvChad/starter "$NVIM_CONFIG"
  # Starter je základ vlastní konfigurace – historie repozitáře není potřeba
  rm -rf "$NVIM_CONFIG/.git"
  info "Spouštím nvim – první start stáhne pluginy. Ukončení: :q"
  nvim || true
}

install_omarchy_lazyvim || install_nvchad

info "Hotovo. Otevři nové okno terminálu nebo spusť: exec zsh"
warn "Pro open/pbcopy ve WSL je potřeba zapnutý Windows interop (výchozí stav)."
