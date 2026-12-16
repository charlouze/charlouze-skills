#!/usr/bin/env bash
# Vérifie que tout bloc de code des fichiers Markdown donnés nomme son langage
# (`text` à défaut) : la règle de CONTRIBUTING.md.
#
#   fence-languages.sh <fichier.md> …
#
# Écrit `<fichier>:<ligne>` pour chaque bloc ouvert sans langage, et
# `<fichier>:<ligne>: unclosed` pour un bloc que rien ne ferme, qui cacherait
# les blocs après lui. Sort en code 1 s'il y en a un, 0 sinon. Un bloc dans un
# bloc plus long (```` autour de ```) est du contenu, non vérifié.

awk '
  function unclosed() { if (fence != "") { print file ":" opened ": unclosed"; bad = 1 } }
  FNR == 1 { unclosed(); fence = ""; file = FILENAME }
  # shortcut: toute indentation ouvre un bloc, même 4 espaces hors liste (du code indenté en CommonMark) ; à revoir si le dépôt en écrit.
  match($0, /^[ \t]*(```+|~~~+)/) {
    run = substr($0, RSTART, RLENGTH)
    sub(/^[ \t]*/, "", run)
    rest = substr($0, RSTART + RLENGTH)
    bare = rest ~ /^[ \t]*$/
    if (fence == "") {
      fence = run
      opened = FNR
      if (bare) { print FILENAME ":" FNR; bad = 1 }
    } else {
      closes = bare && substr(run, 1, 1) == substr(fence, 1, 1) && length(run) >= length(fence)
      if (closes) fence = ""
    }
  }
  END { unclosed(); exit bad }
' "$@"
