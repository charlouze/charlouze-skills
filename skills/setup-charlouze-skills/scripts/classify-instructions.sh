#!/usr/bin/env bash
# Classe les consignes du plugin dans un projet : pour chacune, son état face au
# texte du plugin et à ses anciennes versions, et l'action que la mise en place
# lui applique. N'écrit rien dans le projet.
#
#   classify-instructions.sh <racine du projet> <dossier du plugin>
#
# Sortie, un document JSON :
#   { "setupVersion": <commit que peut prendre la ligne Setup version, ou null>,
#     "placement": { file, agentSkills: {files, action}, pluginBlock: {files, action},
#                    import },
#     "entries": [ { file, kind, name, state, action, from,
#                    texts: {from, project, plugin} | null, commits: [{sha, subject}],
#                    projectCommits: [{sha, subject}],
#                    merge: {text, conflicts} | null,
#                    range: {start, end} | null, after: <ligne> | null } ] }
#
# `texts` : null quand `action` est `none`. L'agent lit toute la sortie, et rien
# ne se sert du texte d'une consigne sans changement.
#
# `commits` : les commits du plugin qui changent le texte depuis `from` ;
# `projectCommits` : ceux du projet qui ont retouché ou retiré la consigne ;
# `merge` : pour `edited-stale`, la fusion de `git merge-file`, ses conflits
# marqués tels quels. Tous du plus ancien.
#
# `placement` : où vivent la section de Matt, `## Agent skills`, et le bloc
# du plugin, `pluginBlock`, et ce qu'il faut en faire pour que le fichier de
# consignes soit AGENTS.md, que CLAUDE.md importe. `file`, le fichier de consignes
# une fois le déplacement fait ; pour chacun des deux, `files`, [{file, range: {start, end}}],
# AGENTS.md d'abord, et `action` : `none` (dans AGENTS.md seul, ou nulle part),
# `move` (dans CLAUDE.md seul), `replace` (Matt dans les deux : celui de
# CLAUDE.md remplace l'autre), `remove` (le bloc du plugin dans les deux : celui
# de CLAUDE.md est retiré) ; `import`, `add` quand CLAUDE.md doit gagner la ligne
# `@AGENTS.md`, sinon `none`.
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
# Chaque source de consignes (le bloc du plugin, les sections taguées de chaque
# fichier de Matt, chaque fichier de consignes entier) ou de déclaration (grids.md) se classe par
# `classify_source`, qui prend son fichier dans le projet, son fichier dans le
# plugin, et les deux filtres jq qui tirent ses consignes de l'un et de l'autre.
# Toutes partent de la ligne Setup version du bloc du plugin, et lisent
# l'historique quand le projet a ce bloc ou une consigne de la source.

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
    elif (.f as $f | $l | fence_close($f)) then .f = null | .o += [true]
    else .o += [true] end)
  | .o;

# L étendue d un titre $title dans un fichier : de ce titre au titre # ou ## suivant, hors bloc
# de code. Ses indices, à partir de 0 : son titre, sa dernière ligne non vide, et
# le titre suivant ou la fin du fichier ; null sans ce titre.
def heading_span($title):
  . as $L | ($L | fenced) as $F | ($L | length) as $n
  | ([range(0; $n) | select(($F[.] | not) and ($L[.] | sub("[ \t]+$"; "")) == $title)] | first) as $h
  | if $h == null then null else
    ([range($h + 1; $n) | select(($F[.] | not) and (($L[.] | level) as $v | $v >= 1 and $v <= 2))] | first // $n) as $e
    | {start: $h, end: ([range($h; $e) | select($L[.] | blank | not)] | last), next: $e} end;

# Le bloc du plugin dans un fichier : ses consignes, lignes puis sections,
# leurs plages (indices à partir de 0), et les lignes après lesquelles on
# ajoute. Une ligne est un paragraphe ouvert par son libellé ; une section, un
# titre ### et ce qui suit, jusqu au titre de niveau 3 ou moins suivant, hors
# bloc de code.
def plugin_block:
  . as $L | ($L | fenced) as $F | heading_span("## charlouze-skills") as $b
  | if $b == null then {found: false, instructions: []} else
    $b.start as $h | $b.next as $e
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
       # La langue, sans entrée, précède toutes les autres dans le gabarit.
       languageEnd: ([$lines[] | select(.name == "Language of produced documents") | .end] | first),
       # Une ligne manquante qu aucune ligne présente ne précède dans le gabarit va avant Setup version, la dernière ligne du bloc.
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
def template_plugin_block:
  . as $L
  | ([range(0; length) | select($L[.] == "## The block")] | first) as $t
  | if $t == null then error("claude-md-block.md: no \"## The block\" heading") else . end
  | fenced_body_after($t; "claude-md-block.md") | plugin_block;

# Un fichier entier, une seule consigne ou déclaration, sans nom ; vide, il n en porte pas :
# c est ainsi qu un commit qui le supprime le donne.
def whole_file($kind): {found: true, instructions: (if length == 0 then [] else [{kind: $kind, name: null, start: 0, end: (length - 1), text: (join("\n") | norm)}] end)};
# Les sections taguées d un fichier : un titre ## dont la première ligne non
# vide est la marque du plugin, jusqu au titre # ou ## suivant, hors bloc de
# code. Une section manquante va après la dernière ligne non vide du fichier.
def tagged_sections:
  . as $L | ($L | fenced) as $F | ($L | length) as $n
  | [range(0; $n) | select(($F[.] | not) and (($L[.] | level) as $v | $v >= 1 and $v <= 2))] as $hs
  | {found: true,
     sectionsAfter: ([range(0; $n) | select($L[.] | blank | not)] | last // -1),
     instructions: [range(0; $hs | length) as $i | $hs[$i] as $s | select(($L[$s] | level) == 2)
       | ([range($s + 1; $n) | select($L[.] | blank | not)] | first) as $t
       | select($t != null and ($L[$t] | sub("[ \t]+$"; "")) == "<!-- charlouze-skills -->")
       | {kind: "tagged", name: ($L[$s] | sub("^##[ \t]+"; "") | sub("[ \t]+$"; "")), start: $s,
          end: ([range($s; $hs[$i + 1] // $n) | select($L[.] | blank | not)] | last)}
       | . + {text: ($L[.start:.end + 1] | join("\n") | norm)}]};

# Les sections taguées que la consigne des fichiers de Matt pose dans $file :
# les liens des lignes de sa table qui nomment ce fichier, puis, pour chacun,
# la section taguée du bloc de code sous le titre ## de même nom ; un lien sans
# ce titre est une erreur.
def matt_tagged($file):
  . as $L | ($L | fenced) as $F
  | [$L[] | select(startswith("| `" + $file + "` |")) | capture("\\[(?<n>[^\\]]+)\\]\\(#").n] as $names
  | {found: true, instructions: [$names[] as $name
    | ([range(0; $L | length) | select(($F[.] | not) and ($L[.] | sub("[ \t]+$"; "")) == "## " + $name)] | first) as $t
    | if $t == null then error("matt-files.md: no \"## " + $name + "\" section for its table row") else . end
    | fenced_body_after($t; "matt-files.md") | tagged_sections | .instructions[] | select(.name == $name)]};

'

lines_of() { j -Rn '[inputs | sub("\r$"; "")]' "$@"; }
parse() { lines_of | j -c "$LIB $1"; } # filtre, le fichier sur l'entrée

# Les commits d'un dépôt qui touchent un fichier : "sha<TAB>chemin<TAB>titre", du
# plus récent, à travers les renommages.
git_commits() { # dépôt commit chemin
  git -C "$1" log --follow --name-only --format=$'\x1f%H\t%s' "$2" -- "$3" \
    | awk -F'\t' '/^\x1f/ { sha = substr($1, 2); subject = $2; next } NF { print sha "\t" $0 "\t" subject }'
}

# Le projet, lu dans son dépôt : seulement quand une consigne y a été retouchée ou
# retirée. Un commit qui supprime le fichier le donne vide. Le chemin
# `$instructions_sentinel` est le fichier de consignes, que la ligne de commits suit
# d'un fichier à l'autre : à chaque commit, AGENTS.md quand il porte le bloc du plugin, sinon CLAUDE.md. Le bloc du plugin
# déplacé garde ainsi ses retouches, et son déplacement n'en est pas une.
# Sa règle n'est pas celle d'`instructions_file` : il ne lit que le bloc du
# plugin, qu'un AGENTS.md sans bloc ne porte pas.
instructions_sentinel=-
project_text() { # commit chemin
  # shortcut: le titre se cherche par grep, sans un jq par commit ; un `## charlouze-skills` cité dans un bloc de code d'AGENTS.md le tromperait ; à passer par heading_span si un projet en cite un.
  if [ "$2" = "$instructions_sentinel" ] && git -C "$project" show "$1:AGENTS.md" 2>/dev/null | grep -q '^## charlouze-skills[[:space:]]*$'; then
    set -- "$1" AGENTS.md
  elif [ "$2" = "$instructions_sentinel" ]; then
    set -- "$1" CLAUDE.md
  fi
  git -C "$project" show "$1:$2" 2>/dev/null || true
}

# Le log du projet pour une source, du plus récent : le fichier de consignes par
# ses deux fichiers, qu'un déplacement fait passer de l'un à l'autre ; un autre
# fichier, à travers ses renommages.
source_log() { # fichier option…
  local file=$1
  shift
  if [ "$file" = "$instructions_file" ]; then
    git -C "$project" log "$@" HEAD -- CLAUDE.md AGENTS.md
  else
    git -C "$project" log --follow "$@" HEAD -- "$file"
  fi 2>/dev/null || true
}

# Les commits du projet qui touchent une source, du plus récent ; le fichier de
# consignes sous le chemin `$instructions_sentinel`.
project_commits() { # fichier
  if [ "$1" = "$instructions_file" ]; then
    source_log "$1" --format="%H"$'\t'"$instructions_sentinel"$'\t%s'
  else
    git_commits "$project" HEAD "$1" 2>/dev/null || true
  fi
}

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

  plugin_commits() { git_commits "$plugin" "$2" "$1"; } # chemin commit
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

# Les versions d'un fichier, du plus récent : ses consignes à chaque commit du
# log donné, lues par le lecteur ; au commit qui l'a supprimé, aucune.
versions() { # filtre lecteur [commit qui supprime le fichier], log sur l'entrée
  local sha path subject reader=$2 deleted_by=${3:-}
  while IFS=$'\t' read -r sha path subject; do
    if [ "$sha" = "$deleted_by" ]; then
      echo '{"instructions": []}'
    else
      "$reader" "$sha" "$path" >"$work/text" || unreadable "cannot read $path at $sha"
      parse "$1" <"$work/text"
    fi | j -c --arg sha "$sha" --arg subject "$subject" '{sha: $sha, subject: $subject, instructions: .instructions, setupVersion: .setupVersion}'
  done | j -sc .
}

# La règle par état, en un seul endroit. Rend les entrées, et si le classement
# demande des versions plus anciennes que celles chargées.
CLASSIFY='
def text_in($instructions; $name): [$instructions[] | select(.name == $name) | .text] | first;
# Une déclaration retouchée reste au projet, même quand le défaut a changé.
def action($kind): if $kind == "declaration" and . == "edited-stale" then "keep"
  else {current: "none", stale: "update", missing: "add", obsolete: "remove",
    edited: "keep", "edited-stale": "ask", removed: "ask", "edited-obsolete": "ask"}[.] end;
def newest_identical($text; $name): [range(0; $versions | length) | select(text_in($versions[.].instructions; $name) == $text)] | first;
# Les commits qui changent le texte depuis la version d indice $k, exclue, du plus ancien.
def since($k; $name): [range(0; $k) as $i | $versions[$i]
  | select(text_in(.instructions; $name) != text_in($versions[$i + 1].instructions // []; $name)) | {sha, subject}] | reverse;
def sv_text($name): if $svi == null then null else text_in($versions[$svi].instructions; $name) end;
# Setup version a été écrite quand la consigne manquait au projet : son retrait
# a déjà eu sa question.
def written_without($name): ([$history[] | select(.setupVersion == $sv)] | last) as $w
  | $w != null and text_in($w.instructions; $name) == null;
def plugin_carried($t; $name): $t == text_in($running.instructions; $name) or any($versions[]; text_in(.instructions; $name) == $t);
# Les commits du projet qui ont retouché la consigne, ou l ont retirée, du plus
# ancien : ceux qui changent son texte en un texte qu aucune version ne porte.
def project_commits($name): [range(0; $history | length) as $i | $history[$i]
  | text_in(.instructions; $name) as $t
  | select($t != text_in($history[$i + 1].instructions // []; $name) and ($t == null or (plugin_carried($t; $name) | not)))
  | {sha, subject}] | reverse;
# La version de départ d une retouche, son indice : Setup version quand elle la
# porte ; sinon la dernière version que le projet a portée avant sa première
# retouche, celle qu il a commitée la première fois quand il ne l a pas mise à
# jour ; sinon la plus proche.
def edit_base($text; $name):
  if sv_text($name) != null then $svi
  else ([$history[] | text_in(.instructions; $name) | select(. != null)] | reverse) as $ts
  | ([range(0; $ts | length) | select(plugin_carried($ts[.]; $name) | not)] | first // ($ts | length)) as $e
  | (if $e == 0 then null else newest_identical($ts[$e - 1]; $name) end)
    // (($text | split("\n")) as $p
        | [range(0; $versions | length) as $i | text_in($versions[$i].instructions; $name) | select(. != null)
           | split("\n") as $v | {i: $i, d: (($p - $v | length) + ($v - $p | length))}]
        | min_by(.d) | .i?) end;

$running.instructions as $H | $project.instructions as $P | [$H[].name] as $hn | ($versions | length) as $all
| [$P[].name | select(IN($hn[]) | not)] as $extra
| [$versions[].instructions[].name] as $carried
| {needMore: any($P[]; .text != text_in($H; .name) and .text != sv_text(.name)),
   entries: [($hn + [$extra[] | select(IN($carried[]))])[] as $name
  | ([$P[] | select(.name == $name)] | first) as $p
  | ([$H[] | select(.name == $name)] | first) as $h
  | ($h.text // null) as $ht | sv_text($name) as $st
  | (if $p == null then
       # Une section taguée absente reste à ajouter : une relance de la mise en place de Matt les enlève toutes.
       (if $h.kind != "tagged" and any($history[]; text_in(.instructions; $name) != null) then "removed" else "missing" end) as $state
       | {state: $state, from: $sv, k: ($svi // $all), fromText: $st,
          settled: ($state == "removed" and $st != null and $st == $ht and written_without($name))}
     else
       (if $st != null and $st == $p.text then {from: $sv, k: $svi}
        else newest_identical($p.text; $name) as $i
          | if $i == null then null else {from: $versions[$i].sha, k: $i} end end) as $b
       | if $p.text == $ht then {state: "current", from: $b.from, k: ($b.k // 0), fromText: (if $b then $p.text else null end)}
         elif $b != null then $b + {state: (if $ht == null then "obsolete" else "stale" end), fromText: $p.text}
         else (edit_base($p.text; $name) // $all) as $k | (if $k == $all then null else $versions[$k] end) as $e
           | text_in($e.instructions // []; $name) as $et
           | {state: (if $ht == null then "edited-obsolete" elif $et == $ht then "edited" else "edited-stale" end),
              from: $e.sha, k: $k, fromText: $et,
              # Gardée à une relance déjà faite sans elle : le plugin ne la changera plus.
              settled: ($ht == null and $sv != null and $st == null)} end
     end) as $c
  | {file: $file, kind: ($p.kind // $h.kind), name: $name, state: $c.state,
     action: (if $c.settled then "keep" else $c.state | action($p.kind // $h.kind) end),
     from: $c.from, texts: {from: $c.fromText, project: ($p.text // null), plugin: $ht},
     commits: since($c.k; $name), projectCommits: project_commits($name), merge: null,
     range: (if $p == null then null else {start: ($p.start + 1), end: ($p.end + 1)} end),
     after: (if $p != null or ($project.found | not) then null
       # La ligne présente la plus proche avant elle dans le gabarit, et non la plus basse du projet, qui a pu les réordonner.
       elif $h.kind == "line" then ([($hn | index($name)) as $at | $hn[:$at][] as $prev | $P[] | select(.name == $prev and .kind == "line") | .end] | last
             // $project.languageEnd // $project.linesAfter) + 1
       else ([($hn | index($name)) as $at | $hn[:$at][] as $prev | $P[] | select(.name == $prev and .kind == $h.kind) | .end] | max
             // $project.sectionsAfter) + 1 end)}]}
# L historique du projet sert aux retouches, et aux consignes absentes que le
# projet a pu porter : le titre à chercher de chacune, rien pour un fichier entier, qui se
# cherche à ses commits. Une section taguée absente n en a pas besoin : elle reste à ajouter.
| . + {needHistory: any(.entries[]; (.state | startswith("edited")) and .kind != "declaration"),
       searches: [.entries[] | select(.state == "missing" and .kind != "declaration" and .kind != "tagged") | if .kind == "line" then .name + ":" elif .kind == "file" then "" else "### " + .name end]}
'

# L'historique du projet est-il nécessaire : une retouche, ou le titre d'une
# consigne absente trouvé dans les commits du projet (`git log -S`).
project_history_needed() { # fichier résultat
  local s
  [ "$(j '.needHistory' <<<"$2")" = true ] && return 0
  while IFS= read -r s; do
    if [ -z "$s" ]; then # un fichier entier : un commit du projet l'a-t-il porté
      [ -n "$(git -C "$project" log --format=%H -1 -- "$1" 2>/dev/null)" ] && return 0
    else
      [ -n "$(source_log "$1" -S "$s" --format=%H -1)" ] && return 0
    fi
  done < <(j -r '.searches[]' <<<"$2")
  return 1
}

# La fusion de `git merge-file` de chaque consigne retouchée que le plugin a
# changée depuis. Le résultat du classement sur l'entrée, rendu complété.
add_merges() {
  local result i side conflicts
  result=$(cat)
  for i in $(j -r '.entries | to_entries[] | select(.value.state == "edited-stale" and .value.action == "ask" and .value.texts.from != null) | .key' <<<"$result"); do
    for side in from project plugin; do j -r --argjson i "$i" --arg side "$side" '.entries[$i].texts[$side]' <<<"$result" >"$work/$side"; done
    conflicts=0
    git merge-file -p -L project -L from -L plugin "$work/project" "$work/from" "$work/plugin" >"$work/merged" || conflicts=$?
    [ "$conflicts" -lt 128 ] || { echo "classify-instructions: git merge-file failed" >&2; exit 1; }
    result=$(j -c --argjson i "$i" --rawfile text "$work/merged" --argjson conflicts "$conflicts" \
      '.entries[$i].merge = {text: ($text | sub("\n$"; "")), conflicts: $conflicts}' <<<"$result")
  done
  echo "$result"
}

# Classe une source de consignes : son fichier dans le projet, son fichier dans
# le plugin, et les filtres jq qui en tirent les consignes, pour le plugin et
# pour le projet. Rend ses entrées.
classify_source() { # fichier-projet chemin-plugin filtre-plugin filtre-projet
  local file=$1 path=$2 sv svi=null complete=true walked=false result try_path deleted_by=""
  if [ -f "$project/$file" ]; then
    parse "$4" <"$project/$file" >"$work/project.json"
  else
    echo '{"found": false, "instructions": []}' >"$work/project.json"
  fi
  if [ -f "$plugin/$path" ]; then
    parse "$3" <"$plugin/$path" >"$work/running.json"
  else
    echo '{"found": false, "instructions": []}' >"$work/running.json"
  fi
  echo '[]' >"$work/versions.json"
  echo '[]' >"$work/history.json"

  # Un projet sans bloc du plugin ni consigne de cette source n'a rien à comparer :
  # pas d'historique. Les fichiers de Matt sans section taguée n'en demandent pas.
  if [ "$plugin_block_found" = true ] || [ "$(j '.instructions | length > 0' "$work/project.json")" = true ]; then
    resolve_head || unreadable "cannot resolve the plugin's commit"
    plugin_commits "$path" "$plugin_head" >"$work/log" || unreadable "cannot list the commits of $path"
    # Absent du plugin qui tourne, le fichier a été supprimé par son dernier commit.
    [ -f "$plugin/$path" ] || deleted_by=$(head -n 1 "$work/log" | cut -f1)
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
      versions "$3" plugin_text "$deleted_by" <"$work/log" >"$work/versions.json"
    else
      # Depuis Setup version seulement ; le reste de l'historique, à la demande.
      head -n $((svi + 1)) "$work/log" | versions "$3" plugin_text "$deleted_by" >"$work/versions.json"
      complete=false
    fi
  else
    sv=""
  fi

  while :; do
    result=$(j -c --arg file "$file" --slurpfile project "$work/project.json" --slurpfile running "$work/running.json" \
      --slurpfile versions "$work/versions.json" --slurpfile history "$work/history.json" --argjson svi "$svi" --arg sv "$sv" \
      '$project[0] as $project | $running[0] as $running | $versions[0] as $versions | $history[0] as $history
       | (if $sv == "" then null else $sv end) as $sv
       | '"$CLASSIFY" -n)
    if [ "$complete" != true ] && [ "$(j '.needMore' <<<"$result")" = true ]; then
      versions "$3" plugin_text "$deleted_by" <"$work/log" >"$work/versions.json"
      complete=true
    elif [ "$walked" != true ] && { [ "$(j '.found' "$work/project.json")" = true ] || [ "$(j 'any(.searches[]; . == "")' <<<"$result")" = true ]; } \
      && project_history_needed "$file" "$result"; then
      project_commits "$file" | versions "$4" project_text >"$work/history.json"
      walked=true
      # Une retouche ne se reconnaît qu'à toutes les versions du plugin.
      if [ "$complete" != true ]; then versions "$3" plugin_text "$deleted_by" <"$work/log" >"$work/versions.json"; complete=true; fi
    else
      break
    fi
  done

  add_merges <<<"$result" | j -c '.entries[]'
}

# --- Les sources ----------------------------------------------------------------

# La section de Matt, le bloc du plugin et l'import de chaque fichier où le projet
# peut tenir ses consignes.
for name in CLAUDE AGENTS; do
  if [ -f "$project/$name.md" ]; then
    parse '{agentSkills: heading_span("## Agent skills"), pluginBlock: heading_span("## charlouze-skills"),
            imports: (. as $L | ($L | fenced) as $F | any(range(0; $L | length); ($F[.] | not) and ($L[.] | sub("[ \t]+$"; "")) == "@AGENTS.md"))}' <"$project/$name.md"
  else
    echo '{}'
  fi >"$work/$name.json"
done

# Le fichier lu, celui des consignes tant que le placement n'est pas fait : celui
# qui porte le bloc du plugin, AGENTS.md d'abord ; sans bloc, celui qui porte la
# section de Matt, AGENTS.md d'abord ; sinon CLAUDE.md. Un déplacement refusé
# laisse ainsi le bloc du plugin lu là où il est, sans en ajouter un second.
instructions_file=$(j -nr --slurpfile a "$work/AGENTS.json" --slurpfile c "$work/CLAUDE.json" '
  $a[0] as $a | $c[0] as $c
  | if $a.pluginBlock != null then "AGENTS.md" elif $c.pluginBlock != null then "CLAUDE.md"
    elif $a.agentSkills != null then "AGENTS.md" else "CLAUDE.md" end')

# Le placement de la section de Matt et du bloc du plugin ; Matt présent quelque part, le fichier de consignes
# sera AGENTS.md.
placement=$(j -nc --slurpfile a "$work/AGENTS.json" --slurpfile c "$work/CLAUDE.json" --arg file "$instructions_file" '
  $a[0] as $a | $c[0] as $c
  | def place($key; $both):
      [{file: "AGENTS.md", b: $a[$key]}, {file: "CLAUDE.md", b: $c[$key]}]
      | map(select(.b != null) | {file, range: {start: (.b.start + 1), end: (.b.end + 1)}}) as $f
      | {files: $f, action: (if ($f | length) == 2 then $both elif $f[0].file == "CLAUDE.md" then "move" else "none" end)};
  (if $a.agentSkills != null or $c.agentSkills != null then "AGENTS.md" else $file end) as $file
  | {file: $file, agentSkills: place("agentSkills"; "replace"), pluginBlock: place("pluginBlock"; "remove"),
     import: (if $file == "AGENTS.md" and ($c.imports | not) then "add" else "none" end)}')

plugin_block_found=false
setup_version=""
if [ -f "$project/$instructions_file" ]; then
  parse plugin_block <"$project/$instructions_file" >"$work/block.json"
  plugin_block_found=$(j '.found' "$work/block.json")
  setup_version=$(j -r '.setupVersion // ""' "$work/block.json")
fi

setup_dir=skills/setup-charlouze-skills
# Les consignes-fichiers : docs/agents/<nom>.md, dont le texte est $setup_dir/<nom>.md.
file_instructions=(wayfinder change-spec git-history delivery ticket-work agent-check slicing autonomous-triage roadmap domain-docs question-rounds subagent-models design-choices)
# Celles que le plugin ne porte plus, gardées ici pour qu'une relance les retire.
dropped_file_instructions=(stacked-delivery layer)
{
  classify_source "$instructions_file" $setup_dir/claude-md-block.md template_plugin_block plugin_block
  for file in docs/agents/domain.md docs/agents/triage-labels.md; do
    classify_source $file $setup_dir/matt-files.md "matt_tagged(\"$file\")" tagged_sections
  done
  for name in "${file_instructions[@]}" "${dropped_file_instructions[@]}"; do
    classify_source docs/agents/$name.md $setup_dir/$name.md 'whole_file("file")' 'whole_file("file")'
  done
  # Un plugin qui ne porte pas le défaut ne porte pas la déclaration ; une consigne dont
  # le plugin a supprimé le fichier, elle, est obsolète.
  if [ -f "$plugin/skills/grid-review/default-grids.md" ]; then
    classify_source docs/agents/grids.md skills/grid-review/default-grids.md 'whole_file("declaration")' 'whole_file("declaration")'
  fi
} >"$work/entries"

next=null
if resolve_head && [ -n "$pushed" ]; then next=$pushed; fi
j -sc --arg next "$next" --argjson placement "$placement" \
  '{setupVersion: (if $next == "null" then null else $next end), placement: $placement,
    entries: map(if .action == "none" then .texts = null else . end)}' "$work/entries"
