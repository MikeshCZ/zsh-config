# ~/.zshrc
# Oh My Zsh + Starship, vi mód, macOS (Homebrew) + Windows (WSL)
# Strojově specifické věci, tajnosti a SSH zkratky patří do ~/.zshrc.local
#
# ── Instalace ────────────────────────────────────────────────────────────────
# macOS:
#   brew install starship fzf zoxide eza bat fd ripgrep neovim
# WSL (Ubuntu/Debian):
#   sudo apt install zsh fzf zoxide eza bat fd-find ripgrep neovim
#   curl -sS https://starship.rs/install.sh | sh
#   chsh -s "$(which zsh)"
# Oba systémy:
#   sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended --keep-zshrc
#   git clone https://github.com/zsh-users/zsh-autosuggestions     ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions
#   git clone https://github.com/zsh-users/zsh-syntax-highlighting ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting
# ─────────────────────────────────────────────────────────────────────────────

# ── 0) Colorscript – náhodný obrázek při startu ──────────────────────────────
# Skripty nasadí instalační skript do ~/.config/colorscripts
if [[ -r ~/.config/colorscripts/colorscript.zsh ]]; then
  source ~/.config/colorscripts/colorscript.zsh
  colorscript -r
fi

# ── 1) Detekce systému ───────────────────────────────────────────────────────
IS_MAC=; IS_WSL=
case "$OSTYPE" in
  darwin*) IS_MAC=1 ;;
  linux*)  [[ -n $WSL_DISTRO_NAME || -e /proc/sys/fs/binfmt_misc/WSLInterop ]] && IS_WSL=1 ;;
esac

# Windows Terminal umí truecolor, ale do WSL proměnnou COLORTERM nepředává.
# Potřebují ji například skiny catppuccin-<varianta> pro mc.
[[ -n $WT_SESSION && -z $COLORTERM ]] && export COLORTERM=truecolor


# ── 2) Homebrew a PATH ───────────────────────────────────────────────────────
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  if [[ -x $_brew ]]; then
    eval "$($_brew shellenv)"
    break
  fi
done
unset _brew

typeset -U path fpath                         # žádné duplicity v PATH/fpath
path=(~/.local/bin(N-/) ~/bin(N-/) $path)     # (N-/) = přidat jen existující adresáře

# Doplňování z Homebrew musí být ve fpath dřív, než OMZ spustí compinit
[[ -n $HOMEBREW_PREFIX ]] && fpath=($HOMEBREW_PREFIX/share/zsh/site-functions(N-/) $fpath)


# ── 3) Proměnné prostředí ────────────────────────────────────────────────────
export LANG=${LANG:-en_US.UTF-8}
export EDITOR=nvim
export VISUAL=nvim
export MANPAGER='nvim +Man!'
export PAGER=less
export LESS='-R -F -i -M'


# ── 4) Oh My Zsh ─────────────────────────────────────────────────────────────
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""                                  # prompt řeší Starship
HYPHEN_INSENSITIVE=true                       # _ a - jsou při doplňování zaměnitelné
DISABLE_MAGIC_FUNCTIONS=true                  # rychlé vkládání URL a dlouhých textů
zstyle ':omz:update' mode reminder            # jen upozornit na update, nic nestahovat samo
zstyle ':omz:update' frequency 14

ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20

ENABLE_CORRECTION="true"
COMPLETION_WAITING_DOTS="true"

plugins=(git)
# Externí pluginy přidat jen pokud jsou naklonované (jinak OMZ hlásí chybu).
# zsh-syntax-highlighting musí být poslední.
for _p in zsh-autosuggestions zsh-syntax-highlighting; do
  [[ -d ${ZSH_CUSTOM:-$ZSH/custom}/plugins/$_p ]] && plugins+=($_p)
done
unset _p

if [[ -r $ZSH/oh-my-zsh.sh ]]; then
  source $ZSH/oh-my-zsh.sh
else
  print -P "%F{yellow}Oh My Zsh není nainstalovaný – viz hlavička ~/.zshrc%f"
  autoload -Uz compinit && compinit
fi


# ── 5) Historie a chování shellu (až po OMZ, aby se nepřepsalo) ──────────────
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt EXTENDED_HISTORY        # čas a délka běhu u každého příkazu
setopt SHARE_HISTORY           # sdílená historie mezi okny
setopt HIST_IGNORE_ALL_DUPS    # starší duplicita se zahodí
setopt HIST_IGNORE_SPACE       # příkaz začínající mezerou se neuloží (hesla, tokeny)
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY             # !! a !$ se nejdřív jen rozbalí na řádek
setopt AUTO_CD                 # "proj" místo "cd proj"
setopt AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT
setopt INTERACTIVE_COMMENTS    # # komentáře i v interaktivním shellu


# ── 6) Vi mód ────────────────────────────────────────────────────────────────
bindkey -v
export KEYTIMEOUT=1            # Esc bez 0,4 s prodlevy

# V insert módu nechat nejpoužívanější emacs zkratky
bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^U' backward-kill-line
bindkey -M viins '^K' kill-line
bindkey -M viins '^?' backward-delete-char    # backspace i před místo, kde začal insert
bindkey -M viins '^H' backward-delete-char

# Ctrl-P / Ctrl-N a k / j: historie podle už napsaného začátku
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey -M viins '^P' up-line-or-beginning-search
bindkey -M viins '^N' down-line-or-beginning-search
bindkey -M vicmd 'k'  up-line-or-beginning-search
bindkey -M vicmd 'j'  down-line-or-beginning-search

# "v" v normal módu otevře aktuální příkaz v Neovimu
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M vicmd 'v' edit-command-line

# Tvar kurzoru: blok v normal módu, svislá čára v insert módu
_vi_cursor() {
  if [[ $KEYMAP == vicmd ]]; then print -n '\e[2 q'; else print -n '\e[6 q'; fi
}
zle -N _vi_cursor
autoload -Uz add-zle-hook-widget
add-zle-hook-widget zle-keymap-select _vi_cursor
add-zle-hook-widget zle-line-init     _vi_cursor

# Ctrl-Space přijme návrh z autosuggestions (šipka → funguje taky)
(( $+widgets[autosuggest-accept] )) && bindkey -M viins '^ ' autosuggest-accept


# ── 7) Moderní CLI náhrady ───────────────────────────────────────────────────
# Debian/Ubuntu instaluje bat jako batcat a fd jako fdfind
(( $+commands[batcat] && ! $+commands[bat] )) && alias bat=batcat
(( $+commands[fdfind] && ! $+commands[fd] ))  && alias fd=fdfind

if (( $+commands[eza] )); then
  alias ls='eza --icons=auto --group-directories-first'
  alias l='eza -l --icons=auto --group-directories-first --time-style=long-iso'
  alias ll='eza -l --icons=auto --git --group-directories-first --time-style=long-iso'
  alias la='eza -la --icons=auto --git --group-directories-first --time-style=long-iso'
  alias lt='eza --tree --icons=auto --level=2 --group-directories-first'
fi

if (( $+commands[bat] || $+commands[batcat] )); then
  alias cat='bat --paging=never'              # původní cat: \cat
fi


# ── 8) fzf ───────────────────────────────────────────────────────────────────
if (( $+commands[fzf] )); then
  _fd=; _bat=
  (( $+commands[fdfind] )) && _fd=fdfind
  (( $+commands[fd] ))     && _fd=fd
  (( $+commands[batcat] )) && _bat=batcat
  (( $+commands[bat] ))    && _bat=bat

  if [[ -n $_fd ]]; then
    export FZF_DEFAULT_COMMAND="$_fd --type f --hidden --follow --exclude .git"
    export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
    export FZF_ALT_C_COMMAND="$_fd --type d --hidden --follow --exclude .git"
  fi
  export FZF_DEFAULT_OPTS='--height 40% --layout reverse --border --info inline'
  [[ -n $_bat ]] && export FZF_CTRL_T_OPTS="--preview '$_bat --color=always --style=numbers --line-range :300 {}'"
  (( $+commands[eza] )) && export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always {}'"

  # fzf >= 0.48 umí "fzf --zsh"; starší verze z apt mají skripty v /usr/share
  source <(fzf --zsh 2>/dev/null)
  if (( ! $+widgets[fzf-history-widget] )); then
    for _f in /usr/share/doc/fzf/examples/{key-bindings,completion}.zsh; do
      [[ -r $_f ]] && source $_f
    done
    unset _f
  fi
  unset _fd _bat
fi


# ── 9) SSH / Tailscale ───────────────────────────────────────────────────────
# Hosty definuj v ~/.ssh/config (Host nas / HostName ... / User ...),
# zsh je pak sám doplňuje: ssh <Tab>, scp nas:<Tab>
#
# Na macOS má aplikace Tailscale CLI uvnitř balíčku. Pokud jsi nepoužil
# "Install CLI" z menu aplikace, použije se alias:
if (( ! $+commands[tailscale] )) && [[ -n $IS_MAC && -x /Applications/Tailscale.app/Contents/MacOS/Tailscale ]]; then
  alias tailscale='/Applications/Tailscale.app/Contents/MacOS/Tailscale'
fi
# Ve WSL ovládat Tailscale nainstalovaný na Windows (tailscale.exe přes interop)
if (( ! $+commands[tailscale] )) && [[ -n $IS_WSL && -x "/mnt/c/Program Files/Tailscale/tailscale.exe" ]]; then
  alias tailscale='"/mnt/c/Program Files/Tailscale/tailscale.exe"'
fi
alias ts='tailscale'
alias tss='tailscale status'
alias tsip='tailscale ip -4'
alias tsping='tailscale ping'


# ── 10) Systémově specifické věci ────────────────────────────────────────────
if [[ -n $IS_WSL ]]; then
  alias open='explorer.exe'
  alias pbcopy='iconv -f utf-8 -t utf-16 | clip.exe'   # UTF-16 kvůli diakritice
  alias pbpaste="powershell.exe -NoProfile -Command Get-Clipboard | tr -d '\r'"
  (( $+commands[wslview] )) && export BROWSER=wslview
fi


# ── 11) Přepínání palety Catppuccin ve Starshipu ─────────────────────────────
# theme            vypíše aktuální paletu
# theme <paleta>   přepne paletu (latte | frappe | macchiato | mocha)
theme() {
  local cfg=${STARSHIP_CONFIG:-$HOME/.config/starship.toml}
  local -a flavors=(latte frappe macchiato mocha)
  if [[ -z $1 ]]; then
    grep '^palette' $cfg
    return
  fi
  if (( ! ${flavors[(Ie)$1]} )); then
    print -u2 "Použití: theme [${(j:|:)flavors}]"
    return 1
  fi
  sed -i.bak "s/^palette = .*/palette = \"catppuccin_$1\"/" $cfg && rm -f $cfg.bak
}
compdef '_values paleta latte frappe macchiato mocha' theme 2>/dev/null


# ── 12) Ostatní aliasy (před ~/.zshrc.local, aby je šlo přepsat) ─────────────
alias zshconfig="nvim ~/.zshrc"
alias ohmyzsh="nvim ~/.oh-my-zsh"
alias vim="nvim"
alias vi="nvim"
alias py="python3"
alias lg='lazygit'
alias ld='lazydocker'

# yazi: y spustí správce souborů, po ukončení (q) shell přejde do poslední složky.
# Ukončení bez změny složky: Q
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd < "$tmp"
  [[ -n $cwd && $cwd != $PWD ]] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}


# ── 13) zoxide, lokální nastavení, prompt (pořadí je důležité) ───────────────
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"     # z <část názvu>, zi = interaktivně

[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local

(( $+commands[starship] )) && eval "$(starship init zsh)"
