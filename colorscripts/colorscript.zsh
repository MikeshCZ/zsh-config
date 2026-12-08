#
# colorscript.zsh - nahodny ASCII/ANSI obrazek pri startu terminalu
#
# Scripty:  ~/.config/colorscripts/          (spustitelne soubory)
# Vyrazene: ~/.config/colorscripts/_tests/   (mimo losovani, nerekurzivni glob je nevidi)
# Cache:    ~/.config/colorscripts/.heights  (vyska<TAB>jmeno, generuje colorscript -i)
#
# Nacteni v ~/.zshrc (na zacatku souboru, pred inicializaci promptu):
#   source ~/.config/colorscripts/colorscript.zsh
#   colorscript -r
#
# Tento soubor nesmi byt spustitelny, jinak ho losovani vybere jako script.
#

typeset -g COLORSCRIPT_DIR="$HOME/.config/colorscripts"

# Pocet radku rezervovanych na prompt (dvouradkovy prompt = 4, jednoradkovy = 2)
typeset -g COLORSCRIPT_RESERVE=4

# Zmeri vysku vsech scriptu a ulozi do cache. Poustet po kazde zmene ve slozce.
colorscript-index() {
  local dir="$COLORSCRIPT_DIR"
  local idx="$dir/.heights"
  local f h

  [[ -d "$dir" ]] || { print -u2 "colorscript: $dir neexistuje"; return 1 }

  : > "$idx"
  for f in "$dir"/*(N.x); do
    h=$("$f" 2>/dev/null | awk 'END{print NR}')
    printf '%s\t%s\n' "$h" "${f:t}" >> "$idx"
  done

  print "Zaindexovano: $(wc -l < "$idx" | tr -d ' ') scriptu"
}

colorscript() {
  local dir="$COLORSCRIPT_DIR"
  local idx="$dir/.heights"
  local -a scripts

  if [[ -r "$idx" ]]; then
    local max=$(( ${LINES:-24} - COLORSCRIPT_RESERVE ))
    scripts=("${(@f)$(awk -F'\t' -v m="$max" '$1 <= m && $1 > 0 { print $2 }' "$idx")}")
    scripts=("${scripts[@]/#/$dir/}")
    # z cache mohl zmizet soubor - propust jen to, co porad existuje
    scripts=("${(@)scripts:#^*}")
    scripts=(${^scripts}(N.x))
  else
    scripts=("$dir"/*(N.x))
  fi

  case "$1" in
    -l|--list)
      (( ${#scripts} )) || { print -u2 "colorscript: zadny script se nevejde"; return 1 }
      print -l "${scripts[@]:t}"
      ;;
    -a|--all)
      print -l "$dir"/*(N.x:t)
      ;;
    -i|--index)
      colorscript-index
      ;;
    -h|--help)
      print "colorscript [volba|jmeno]"
      print "  -r, --random   nahodny script, ktery se vejde do okna (vychozi)"
      print "  -l, --list     scripty, ktere se vejdou do aktualniho okna"
      print "  -a, --all      vsechny scripty bez ohledu na vysku"
      print "  -i, --index    prepocitat cache vysek"
      print "  <jmeno>        konkretni script"
      ;;
    ""|-r|--random)
      (( ${#scripts} )) || { print -u2 "colorscript: nic se nevejde do ${LINES:-24} radku"; return 1 }
      "${scripts[RANDOM % ${#scripts} + 1]}"
      ;;
    *)
      if [[ -x "$dir/$1" ]]; then
        "$dir/$1"
      else
        print -u2 "colorscript: '$1' neexistuje nebo neni spustitelny"
        return 1
      fi
      ;;
  esac
}
