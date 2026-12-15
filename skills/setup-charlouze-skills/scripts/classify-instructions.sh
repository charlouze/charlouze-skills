#!/usr/bin/env bash
# Classe les consignes du plugin dans un projet : pour chacune, son état face au
# texte du plugin et à ses anciennes versions, et l'action que la mise en place
# lui applique. N'écrit rien dans le projet.
#
#   classify-instructions.sh <racine du projet> <dossier du plugin>
#
# Sortie, un document JSON :
#   { "setupVersion": <commit que peut prendre la ligne Setup version, ou null>,
#     "entries": [ { file, kind, name, state, action, from,
#                    texts: {from, project, plugin}, commits: [{sha, subject}],
#                    range: {start, end} | null, after: <ligne> | null } ] }
#
# Codes de sortie : 0 fait ; 2 usage ; 3 historique du plugin illisible alors
# que le projet a des consignes ; un autre, un fichier du plugin hors du format
# que le script lit, nommé sur l'erreur. En échec, rien sur la sortie.
#
# Le plugin se lit par une seule porte, deux fonctions : `plugin_commits`, les
# commits qui touchent un fichier, et `plugin_text`, le texte d'un fichier à un
# commit. La source, le dépôt git du dossier du plugin ou GitHub par `gh api`, se
# choisit une fois, à l'entrée. Le texte que porte le plugin qui tourne, lui, se
# lit dans ses fichiers.
#
# Chaque source, de consignes (le bloc CLAUDE.md) ou de déclaration (grids.md), se classe par
# `classify_source`, qui prend son fichier dans le projet, son fichier dans le
# plugin, et les deux filtres jq qui tirent ses consignes de l'un et de l'autre.

set -euo pipefail

# jq natif sous Windows écrit ses fins de ligne en CRLF.
j() { jq "$@" | tr -d '\r'; }

usage() {
  echo "usage: classify-instructions.sh <project root> <plugin dir>" >&2
  exit 2
}

[ $# -eq 2 ] && [ -d "$1" ] && [ -d "$2" ] || usage
project=$1
plugin=$(cd "$2" && pwd) # le dossier de cache nomme le commit : pas de `..` à la fin
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

unreadable() {
  echo "classify-instructions: the plugin's history is unreadable: $*" >&2
  exit 3
}

# --- La lecture des textes ----------------------------------------------------

# Les filtres jq partagés. Chacun lit un fichier en tableau de lignes, sans CR.
LIB='
# Une consigne comparée : sans fins de ligne CR, sans espaces en fin de ligne,
# sans lignes vides en tête ni en fin.
def norm: gsub("\r"; "") | split("\n") | map(sub("[ \t]+$"; ""))
  | until(length == 0 or .[0] != ""; .[1:]) | until(length == 0 or .[-1] != ""; .[:-1])
  | join("\n");

def level: if test("^#{1,6}([ \t]|$)") then (capture("^(?<h>#+)").h | length) else 0 end;

def blank: test("\\S") | not;

# Le délimiteur qui ouvre un bloc de code, ou null ; celui qui le ferme.
def fence_open: (capture("^ {0,3}(?<f>`{3,}|~{3,})") | .f) // null;
def fence_close($f): test("^ {0,3}" + $f + "[" + $f[0:1] + "]*[ \t]*$");

# Pour chaque ligne, si elle est dans un bloc de code ou le délimite.
def fenced:
  reduce .[] as $l ({f: null, o: []};
    if .f == null then
      ($l | fence_open) as $m
      | if $m then .f = $m | .o += [true] else .o += [false] end
    elif ($l | fence_close(.f)) then .f = null | .o += [true]
    else .o += [true] end)
  | .o;

# Le bloc CLAUDE.md dans un fichier : ses consignes, lignes puis sections,
# leurs plages (indices à partir de 0), et les lignes après lesquelles on
# ajoute. Une ligne est un paragraphe ouvert par son libellé ; une section, un
# titre ### et ce qui suit, jusqu au titre de niveau 3 ou moins suivant, hors
# bloc de code.
def claude_md_block:
  . as $L | ($L | fenced) as $F | ($L | length) as $n
  | ([range(0; $n) | select(($F[.] | not) and ($L[.] | sub("[ \t]+$"; "")) == "## charlouze-skills")] | first) as $h
  | if $h == null then {found: false, instructions: []} else
    ([range($h + 1; $n) | select(($F[.] | not) and (($L[.] | level) as $v | $v >= 1 and $v <= 2))] | first // $n) as $e
    | [range($h + 1; $e) | select(($F[.] | not) and ($L[.] | level) == 3)] as $ss
    | ($ss[0] // $e) as $fs
    | [range($h + 1; $fs) | select(($L[.] | blank | not) and ($L[. - 1] | blank))
        | . as $p | {start: $p, end: (([range($p; $fs) | select($L[.] | blank)] | first // $fs) - 1)}] as $paras
    | [$paras[] | select($L[.start] | test("^[^:`]+:"))
        | . + {kind: "line", name: ($L[.start] | capture("^(?<k>[^:`]+):").k)}] as $lines
    | [range(0; $ss | length) as $i | $ss[$i] as $s
        | {kind: "section", name: ($L[$s] | sub("^###[ \t]+"; "") | sub("[ \t]+$"; "")), start: $s,
           end: ([range($s; $ss[$i + 1] // $e) | select($L[.] | blank | not)] | last)}] as $secs
    | {found: true,
       # Une ligne manquante va avant Setup version, la dernière ligne du bloc.
       linesAfter: ([$lines[] | select(.name != "Setup version") | .end] | max // $h),
       sectionsAfter: ([$paras[].end] | max // $h),
       setupVersion: ([$lines[] | select(.name == "Setup version") | $L[.start] | sub("^Setup version:[ \t]*"; "") | sub("[ \t]+$"; "")] | first),
       instructions: [($lines + $secs)[] | . + {text: ($L[.start:.end + 1] | join("\n") | norm)}
         | select(.name != "Language of produced documents" and .name != "Setup version")]}
  end;

# Les lignes du premier bloc de code après la ligne d indice $t, dans le fichier
# $file du plugin ; sans bloc fermé, une erreur : le format est un contrat.
def fenced_body_after($t; $file):
  . as $L
  | ([range($t + 1; length) | select($L[.] | fence_open)] | first) as $o
  | if $o == null then error($file + ": no code fence after line \($t + 1)") else . end
  | ($L[$o] | fence_open) as $f
  | ([range($o + 1; length) | select($L[.] | fence_close($f))] | first) as $c
  | if $c == null then error($file + ": unclosed code fence at line \($o + 1)") else $L[$o + 1:$c] end;

# Le bloc que porte le gabarit : le bloc de code sous "## The block".
def template_claude_md_block:
  . as $L
  | ([range(0; length) | select($L[.] == "## The block")] | first) as $t
  | if $t == null then error("claude-md-block.md: no \"## The block\" heading") else . end
  | fenced_body_after($t; "claude-md-block.md") | claude_md_block;

# Un fichier entier, une seule consigne ou déclaration, sans nom.
def whole_file($kind): {found: true, instructions: [{kind: $kind, name: null, start: 0, end: (length - 1), text: (join("\n") | norm)}]};
'

lines_of() { j -Rn '[inputs | sub("\r$"; "")]' "$@"; }
parse() { lines_of | j -c "$LIB $1"; } # filtre, le fichier sur l'entrée

# --- La porte de lecture du plugin --------------------------------------------

if [ -d "$plugin/.git" ] || [ -f "$plugin/.git" ]; then
  plugin_source=checkout
else
  plugin_source=github
fi

plugin_head=""
pushed=""
if [ "$plugin_source" = checkout ]; then
  plugin_head=$(git -C "$plugin" rev-parse HEAD 2>/dev/null) || unreadable "no commit in $plugin"
  # shortcut: un commit présent sur une branche distante connue passe pour poussé, sans fetch ; un fetch en retard laisse Setup version telle quelle.
  if [ -n "$(git -C "$plugin" branch -r --contains "$plugin_head" 2>/dev/null)" ]; then pushed=$plugin_head; fi

  plugin_commits() { # chemin commit : "sha<TAB>chemin<TAB>titre", du plus récent, à travers les renommages
    git -C "$plugin" log --follow --name-only --format=$'\x1f%H\t%s' "$2" -- "$1" \
      | awk -F'\t' '/^\x1f/ { sha = substr($1, 2); subject = $2; next } NF { print sha "\t" $0 "\t" subject }'
  }
  plugin_text() { git -C "$plugin" show "$1:$2"; } # commit chemin
else
  repo=$(j -r '.repository // ""' "$plugin/.claude-plugin/plugin.json" 2>/dev/null | sed -E 's#^https://github\.com/##; s#\.git$##') || repo=""

  plugin_commits() { # chemin commit
    local path=$1 commit=$2 oldest prev
    while :; do
      gh api "repos/$repo/commits?path=$path&sha=$commit&per_page=100" --paginate \
        --jq '.[] | .sha + "\t" + (.commit.message | split("\n")[0])' >"$work/page" || return 1
      tr -d '\r' <"$work/page" | awk -F'\t' -v path="$path" '{ print $1 "\t" path "\t" $2 }'
      oldest=$(tail -n 1 "$work/page" | cut -f1 | tr -d '\r')
      [ -n "$oldest" ] || return 0
      # GitHub ne suit pas un renommage : le commit qui l'a fait donne l'ancien chemin.
      prev=$(gh api "repos/$repo/commits/$oldest" \
        --jq ".files[] | select(.filename == \"$path\" and .status == \"renamed\") | .previous_filename" | tr -d '\r') || return 1
      [ -n "$prev" ] || return 0
      commit=$(gh api "repos/$repo/commits/$oldest" --jq '.parents[0].sha' | tr -d '\r') || return 1
      path=$prev
    done
  }
  plugin_text() { gh api "repos/$repo/contents/$2?ref=$1" -H 'Accept: application/vnd.github.raw+json'; }
fi

# Le commit du plugin qui tourne, résolu à la demande : sans checkout, le
# dossier de cache le nomme par son hash court.
resolve_head() {
  [ "$plugin_source" = github ] && [ -z "$plugin_head" ] || return 0
  local short
  short=$(basename "$plugin")
  [ -n "$repo" ] && [[ "$short" =~ ^[0-9a-f]{7,40}$ ]] || return 1
  plugin_head=$(gh api "repos/$repo/commits/$short" --jq .sha 2>/dev/null | tr -d '\r') && [ -n "$plugin_head" ] || return 1
  pushed=$plugin_head
}

# --- Le classement ------------------------------------------------------------

# Les versions d'un fichier du plugin, du plus récent : ses consignes à chaque
# commit qui le touche, depuis le log donné.
versions() { # filtre, log sur l'entrée
  local sha path subject
  while IFS=$'\t' read -r sha path subject; do
    plugin_text "$sha" "$path" >"$work/text" || unreadable "cannot read $path at $sha"
    parse "$1" <"$work/text" | j -c --arg sha "$sha" --arg subject "$subject" '{sha: $sha, subject: $subject, instructions: .instructions}'
  done | j -sc .
}

# La règle par état, en un seul endroit. Rend les entrées, et si le classement
# demande des versions plus anciennes que celles chargées.
CLASSIFY='
def text_in($instructions; $name): [$instructions[] | select(.name == $name) | .text] | first;
# Une déclaration retouchée reste au projet, même quand le défaut a changé.
def action($kind): if $kind == "declaration" and . == "edited-stale" then "keep"
  else {current: "none", stale: "update", missing: "add", obsolete: "remove",
    edited: "keep", "edited-stale": "keep", "edited-obsolete": "keep"}[.] end;
def newest_identical($text; $name): [range(0; $versions | length) | select(text_in($versions[.].instructions; $name) == $text)] | first;
# Les commits qui changent le texte depuis la version d indice $k, exclue, du plus ancien.
def since($k; $name): [range(0; $k) as $i | $versions[$i]
  | select(text_in(.instructions; $name) != text_in($versions[$i + 1].instructions // []; $name)) | {sha, subject}] | reverse;
def sv_text($name): if $svi == null then null else text_in($versions[$svi].instructions; $name) end;

$running.instructions as $H | $project.instructions as $P | [$H[].name] as $hn | ($versions | length) as $all
| [$P[].name | select(IN($hn[]) | not)] as $extra
| [$versions[].instructions[].name] as $carried
| {needMore: any($P[]; .text != text_in($H; .name) and .text != sv_text(.name)),
   entries: [($hn + [$extra[] | select(IN($carried[]))])[] as $name
  | ([$P[] | select(.name == $name)] | first) as $p
  | ([$H[] | select(.name == $name)] | first) as $h
  | ($h.text // null) as $ht | sv_text($name) as $st
  | (if $p == null then {state: "missing", from: $sv, k: ($svi // $all), fromText: $st}
     else
       (if $st != null and $st == $p.text then {from: $sv, k: $svi}
        else newest_identical($p.text; $name) as $i
          | if $i == null then null else {from: $versions[$i].sha, k: $i} end end) as $b
       | if $p.text == $ht then {state: "current", from: $b.from, k: ($b.k // 0), fromText: (if $b then $p.text else null end)}
         elif $b != null then $b + {state: (if $ht == null then "obsolete" else "stale" end), fromText: $p.text}
         elif $ht == null then {state: "edited-obsolete", from: $sv, k: ($svi // $all), fromText: $st}
         elif $st != null and $st == $ht then {state: "edited", from: $sv, k: $svi, fromText: $st}
         else {state: "edited-stale", from: $sv, k: ($svi // $all), fromText: $st} end
     end) as $c
  | {file: $file, kind: ($p.kind // $h.kind), name: $name, state: $c.state, action: ($c.state | action($p.kind // $h.kind)),
     from: $c.from, texts: {from: $c.fromText, project: ($p.text // null), plugin: $ht},
     commits: since($c.k; $name),
     range: (if $p == null then null else {start: ($p.start + 1), end: ($p.end + 1)} end),
     after: (if $p != null or ($project.found | not) then null
       elif $h.kind == "line" then $project.linesAfter + 1
       else ([($hn | index($name)) as $at | $hn[:$at][] as $prev | $P[] | select(.name == $prev and .kind == "section") | .end] | max
             // $project.sectionsAfter) + 1 end)}]}
'

# Classe une source de consignes : son fichier dans le projet, son fichier dans
# le plugin, et les filtres jq qui en tirent les consignes, pour le plugin et
# pour le projet. Rend ses entrées.
classify_source() { # fichier-projet chemin-plugin filtre-plugin filtre-projet
  local file=$1 path=$2 sv svi=null complete=true result try_path
  [ -f "$plugin/$path" ] || return 0 # un plugin qui ne porte pas le fichier ne porte pas ses consignes
  if [ -f "$project/$file" ]; then
    parse "$4" <"$project/$file" >"$work/project.json"
  else
    echo '{"found": false, "instructions": []}' >"$work/project.json"
  fi
  parse "$3" <"$plugin/$path" >"$work/running.json"
  echo '[]' >"$work/versions.json"

  # Un projet sans consignes de cette source n'a rien à comparer : pas d'historique.
  if [ "$(j '.found' "$work/project.json")" = true ]; then
    resolve_head || unreadable "cannot resolve the plugin's commit"
    plugin_commits "$path" "$plugin_head" >"$work/log" || unreadable "cannot list the commits of $path"
    sv=$setup_version
    # Setup version inconnue du plugin : comme absente. Elle peut précéder un
    # renommage : chaque chemin du fichier, du plus récent, jusqu'à celui qu'elle connaît.
    if [ -n "$sv" ]; then
      while IFS= read -r try_path; do
        if plugin_commits "$try_path" "$sv" >"$work/svlog" 2>/dev/null && [ -s "$work/svlog" ]; then
          svi=$(awk -F'\t' -v s="$(head -n 1 "$work/svlog" | cut -f1)" '$1 == s { print NR - 1; exit }' "$work/log")
          [ -n "$svi" ] || svi=null
          break
        fi
      done < <(cut -f2 "$work/log" | awk '!seen[$0]++')
    fi
    if [ "$svi" = null ]; then
      sv=""
      versions "$3" <"$work/log" >"$work/versions.json"
    else
      # Depuis Setup version seulement ; le reste de l'historique, à la demande.
      head -n $((svi + 1)) "$work/log" | versions "$3" >"$work/versions.json"
      complete=false
    fi
  else
    sv=""
  fi

  while :; do
    result=$(j -c --arg file "$file" --slurpfile project "$work/project.json" --slurpfile running "$work/running.json" \
      --slurpfile versions "$work/versions.json" --argjson svi "$svi" --arg sv "$sv" \
      '$project[0] as $project | $running[0] as $running | $versions[0] as $versions | (if $sv == "" then null else $sv end) as $sv
       | '"$CLASSIFY" -n)
    if [ "$complete" = true ] || [ "$(j '.needMore' <<<"$result")" != true ]; then break; fi
    versions "$3" <"$work/log" >"$work/versions.json"
    complete=true
  done
  j -c '.entries[]' <<<"$result"
}

# --- Les sources ----------------------------------------------------------------

# Le fichier d'instructions : celui qui tient la section de Matt.
instructions_file=CLAUDE.md
if ! grep -q '^## Agent skills' "$project/CLAUDE.md" 2>/dev/null && grep -q '^## Agent skills' "$project/AGENTS.md" 2>/dev/null; then
  instructions_file=AGENTS.md
fi

# Setup version, lue dans le bloc CLAUDE.md, vaut pour toutes les sources.
setup_version=""
if [ -f "$project/$instructions_file" ]; then
  setup_version=$(parse claude_md_block <"$project/$instructions_file" | j -r '.setupVersion // ""')
fi

classify_source "$instructions_file" skills/setup-charlouze-skills/claude-md-block.md template_claude_md_block claude_md_block >"$work/entries"
classify_source docs/agents/grids.md skills/grid-review/default-grids.md 'whole_file("declaration")' 'whole_file("declaration")' >>"$work/entries"

next=null
if resolve_head && [ -n "$pushed" ]; then next=$pushed; fi
j -sc --arg next "$next" '{setupVersion: (if $next == "null" then null else $next end), entries: .}' "$work/entries"
