#!/usr/bin/env bash
# Instalace zsh prostředí – macOS (Homebrew)
# Použití: bash install-macos.sh
# Volitelně dej vedle skriptu soubory zshrc a starship.toml – skript je nabídne nasadit.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSH_DIR="$HOME/.oh-my-zsh"
ZSH_CUSTOM_DIR="$ZSH_DIR/custom"

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*"; }

if [[ $(uname -s) != Darwin ]]; then
  echo "Tento skript je jen pro macOS." >&2
  exit 1
fi

# ── Xcode Command Line Tools (git, kompilátor) ───────────────────────────────
if ! xcode-select -p >/dev/null 2>&1; then
  info "Instalace Xcode Command Line Tools – potvrď dialog a pak skript spusť znovu"
  xcode-select --install || true
  exit 0
fi

# ── Homebrew ─────────────────────────────────────────────────────────────────
if ! command -v brew >/dev/null 2>&1; then
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [[ -x $b ]] && eval "$("$b" shellenv)" && break
  done
fi
if ! command -v brew >/dev/null 2>&1; then
  info "Instalace Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [[ -x $b ]] && eval "$("$b" shellenv)" && break
  done
fi

# ── Balíčky ──────────────────────────────────────────────────────────────────
PACKAGES=(
  starship fzf zoxide eza bat fd ripgrep
  neovim midnight-commander lazygit
)

info "Aktualizace Homebrew a instalace balíčků"
brew update
brew install "${PACKAGES[@]}"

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

# ── Výchozí shell (na macOS je zsh výchozí od Cataliny, jen pro jistotu) ─────
CURRENT_SHELL="$(dscl . -read "/Users/$USER" UserShell | awk '{print $2}')"
if [[ $CURRENT_SHELL != */zsh ]]; then
  info "Nastavuji /bin/zsh jako výchozí shell"
  chsh -s /bin/zsh
fi

# ── NvChad (volitelně) ───────────────────────────────────────────────────────
# Starter konfigurace z https://github.com/NvChad/starter.
# Stávající konfigurace a data nvim se přesunou do záloh *.bak.<datum>,
# aby se staré pluginy nemíchaly s novými.
install_nvchad() {
  local answer stamp dir
  local nvim_config="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
  read -r -p "Nainstalovat NvChad (konfigurace pro Neovim)? [y/N] " answer
  [[ $answer =~ ^[yYaA]$ ]] || return 0
  stamp="$(date +%Y%m%d-%H%M%S)"
  for dir in "$nvim_config" \
             "${XDG_DATA_HOME:-$HOME/.local/share}/nvim" \
             "${XDG_STATE_HOME:-$HOME/.local/state}/nvim"; do
    if [[ -e $dir ]]; then
      mv "$dir" "$dir.bak.$stamp"
      info "Záloha: $dir.bak.$stamp"
    fi
  done
  info "Klonuji NvChad starter do $nvim_config"
  git clone -c core.autocrlf=false -c core.eol=lf --depth 1 --quiet https://github.com/NvChad/starter "$nvim_config"
  # Starter je základ vlastní konfigurace – historie repozitáře není potřeba
  rm -rf "$nvim_config/.git"
  info "Spouštím nvim – první start stáhne pluginy. Ukončení: :q"
  nvim || true
}
install_nvchad

info "Hotovo. Otevři nové okno terminálu nebo spusť: exec zsh"
warn "Pro Alt-C (fzf) zapni v terminálu 'Use Option as Meta key'."
