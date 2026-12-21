#!/usr/bin/env bash
# Vérifie, depuis la racine du plugin, que ses manifestes Codex s'accordent
# avec ceux de Claude Code : la règle de CONTRIBUTING.md.
#
#   manifests.sh
#
# Écrit `<fichier>: <écart>` pour chaque écart. Sort en code 1 s'il y en a un,
# 0 sinon. Les `agents/openai.yaml` ont une forme fixe, lue par motifs : une
# clé de second niveau en retrait de deux espaces sous son bloc de premier niveau.

claude=.claude-plugin/plugin.json
codex=.codex-plugin/plugin.json
market=.agents/plugins/marketplace.json
bad=0

# jq natif sous Windows écrit ses fins de ligne en CRLF.
j() { jq "$@" | tr -d '\r'; }
fail() { echo "$1: $2"; bad=1; }
# has <fichier.yaml> <bloc> <motif> : une ligne du bloc de premier niveau suit le motif.
has() { awk -v block="$2:" -v line="^  $3" '/^[^ ]/ { in_block = ($1 == block) } in_block && $0 ~ line { found = 1 } END { exit !found }' "$1"; }

for key in name description; do
  [ "$(j -r ".$key" "$claude")" = "$(j -r ".$key" "$codex")" ] ||
    fail "$codex" "$key differs from $claude"
done

# Codex charge tout le dossier des skills, Claude Code ce que déclare son manifeste.
declared=$(j -r '.skills[]' "$claude")
for dir in skills/*/; do
  dir=${dir%/}
  grep -qxF "./$dir" <<< "$declared" || fail "$claude" "$dir is not declared"

  yaml=$dir/agents/openai.yaml
  if [ ! -f "$yaml" ]; then
    fail "$yaml" "missing"
    continue
  fi
  for key in display_name short_description; do
    has "$yaml" interface "$key: *[^ ]" || fail "$yaml" "no interface.$key"
  done
  # Une skill est réservée à l'humain sous les deux harnais ou sous aucun.
  reserved_claude=$(awk 'NR == 1 { next } /^---/ { exit } /^disable-model-invocation: *true *$/ { print "yes" }' "$dir/SKILL.md")
  reserved_codex=$(has "$yaml" policy 'allow_implicit_invocation: *false *$' && echo yes)
  [ "$reserved_claude" = "$reserved_codex" ] ||
    fail "$yaml" "allow_implicit_invocation: false must go with disable-model-invocation: true in $dir/SKILL.md"
done
while read -r dir; do
  [ -d "$dir" ] || fail "$claude" "$dir does not exist"
done <<< "$declared"

name=$(j -r .name "$claude")
url=$(j -r --arg name "$name" '.plugins[] | select(.name == $name) | .source.url' "$market")
if [ -z "$url" ]; then
  fail "$market" "no plugin named $name"
elif [ "${url%.git}" != "$(j -r .repository "$claude")" ]; then
  fail "$market" "$name does not point at the repository of $claude"
fi

exit "$bad"
