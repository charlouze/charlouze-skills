#!/usr/bin/env bash
# Vérifie, depuis la racine du plugin, que le bloc du gabarit, le premier bloc
# de code sous le titre `## The block`, ne dépasse pas 4 096 octets : Codex ne
# lit que les 32 premiers Kio des fichiers de consignes (ADR 0011).
#
#   plugin-block-size.sh
#
# Écrit `<fichier>: <écart>` quand le bloc dépasse le seuil ou manque. Sort en
# code 1 dans ce cas, 0 sinon. Compte les octets des lignes du bloc, sans ses
# clôtures.

template=skills/setup-charlouze-skills/claude-md-block.md
limit=4096

set -o pipefail

# Le marqueur d'ouverture garde sa longueur : un bloc ne se ferme que sur autant
# d'accents graves ou plus.
# shortcut: seuls les blocs d'accents graves sans retrait sont lus, comme le
# gabarit les écrit ; reprendre les règles de fence-languages.sh s'il en change.
if ! size=$(awk '
  /^## The block[ \t]*$/ { after_heading = 1; next }
  after_heading && !marker && match($0, /^```+/) { marker = substr($0, 1, RLENGTH); next }
  marker && $0 ~ "^" marker "`*[ \\t]*$" { exit }
  marker { print }
  END { if (!marker) exit 2 }
' "$template" | wc -c); then
  echo "$template: no code fence under ## The block"
  exit 1
fi
if [ "$size" -gt "$limit" ]; then
  echo "$template: the plugin block is $size bytes, over the $limit-byte limit"
  exit 1
fi
