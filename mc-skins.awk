# Vytvoří skiny catppuccin-<varianta>.ini pro Midnight Commander s pevnými barvami #rrggbb.
# Použití: awk -v out=<složka skins> -f mc-skins.awk windows-terminal-catppuccin.json catppuccin.ini
# Používají ho install-macos.sh a install-arch-wsl.sh. Jen POSIX awk, macOS nemá gawk.

BEGIN {
  # Název barvy v mc -> klíč ve schématu Windows Terminalu
  n = split("black=black red=red green=green brown=yellow blue=blue magenta=purple cyan=cyan " \
            "lightgray=white gray=brightBlack brightred=brightRed brightgreen=brightGreen " \
            "yellow=brightYellow brightblue=brightBlue brightmagenta=brightPurple " \
            "brightcyan=brightCyan white=brightWhite default=background", pairs, " ")
  for (i = 1; i <= n; i++) { split(pairs[i], kv, "="); key[kv[1]] = kv[2] }
}

# 1. soubor: barevná schémata (pole "schemes", každý klíč na vlastním řádku)
FNR == NR {
  if ($0 ~ /"themes"/) done = 1
  if (done || split($0, q, "\"") < 5) next
  if (q[2] == "name") {
    scheme[++count] = q[4]
    file[count] = tolower(q[4])
    gsub(/ /, "-", file[count])
    file[count] = out "/" file[count] ".ini"
  } else {
    color[count, q[2]] = tolower(q[4])
  }
  next
}

# 2. soubor: původní skin
{
  sub(/\r$/, "")
  for (s = 1; s <= count; s++) {
    line = $0
    if (line ~ /^[ \t]*description[ \t]*=/) {
      line = "    description = " scheme[s] "\n    truecolors = true"
    } else if (line ~ /^[ \t]*[A-Za-z0-9_-]+[ \t]*=.*;/) {
      # Řádek s barvami: <klíč> = <popředí>;<pozadí>;<atributy>
      eq = index(line, "=")
      n = split(substr(line, eq + 1), value, ";")
      line = substr(line, 1, eq) " "
      for (i = 1; i <= n; i++) {
        gsub(/[ \t]/, "", value[i])
        if (value[i] in key) value[i] = color[s, key[value[i]]]
        line = line (i > 1 ? ";" : "") value[i]
      }
    }
    print line > file[s]
  }
}
