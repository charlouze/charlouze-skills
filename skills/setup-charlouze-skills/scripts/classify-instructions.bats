#!/usr/bin/env bats
# Tests du script de classement des consignes. Chaque test fabrique dans son
# dossier temporaire un dépôt de plugin, son remote nu, qui tient lieu de
# GitHub, et un dépôt de projet, isolés de la configuration git du poste. Le
# plugin installé, sans checkout, est servi par le `gh` simulé, qui lit le
# remote nu : ni GitHub, ni réseau, ni modèle. Les tests ne vérifient que le
# JSON et le code de sortie, sauf celui qui lit le script lui-même.
#
#   bats skills/setup-charlouze-skills/scripts/classify-instructions.bats

bats_require_minimum_version 1.5.0

source "$BATS_TEST_DIRNAME/../../../scripts/fake-gh/helpers.bash"

TEMPLATE=skills/setup-charlouze-skills/claude-md-block.md

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/classify-instructions.sh"
  ROOT="$BATS_TEST_TMPDIR"

  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY \
    GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_NAMESPACE GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_CONFIG_GLOBAL="$ROOT/gitconfig"
  git config --file "$GIT_CONFIG_GLOBAL" init.defaultBranch main
  git config --file "$GIT_CONFIG_GLOBAL" user.name "Test"
  git config --file "$GIT_CONFIG_GLOBAL" user.email "test@example.invalid"
  git config --file "$GIT_CONFIG_GLOBAL" core.autocrlf false

  # Le plugin : un checkout cloné de son remote nu, qui tient lieu de GitHub.
  git init --quiet --bare "$ROOT/remote.git"
  git clone --quiet "$ROOT/remote.git" "$ROOT/plugin" 2>/dev/null
  PLUGIN="$ROOT/plugin"
  mkdir -p "$PLUGIN/.claude-plugin"
  echo '{"name": "charlouze-skills", "repository": "https://github.com/o/r"}' >"$PLUGIN/.claude-plugin/plugin.json"

  # Le projet, mis en place par Matt.
  PROJECT="$ROOT/project"
  git init --quiet "$PROJECT"
  printf '# Project\n\n## Agent skills\n\nMatt.\n' >"$PROJECT/CLAUDE.md"
  project_commit "Set up Matt"
}

# Une version du plugin : le gabarit du bloc du plugin, le bloc sur l'entrée.
# Rend son commit.
plugin_version() { # message
  mkdir -p "$PLUGIN/$(dirname "$TEMPLATE")"
  {
    printf '# The plugin block\n\nIntro.\n\n## The block\n\n```markdown\n'
    cat
    printf '```\n\n## Planning the change\n\n- Rules.\n'
  } >"$PLUGIN/$TEMPLATE"
  git -C "$PLUGIN" add -A
  git -C "$PLUGIN" commit --quiet -m "$1"
  git -C "$PLUGIN" rev-parse HEAD
}

publish() { git -C "$PLUGIN" push --quiet origin main; }

# Le bloc du plugin du projet, sur l'entrée, après la section de Matt.
project_block() { # message
  { printf '# Project\n\n## Agent skills\n\nMatt.\n\n'; cat; } >"$PROJECT/CLAUDE.md"
  project_commit "$1"
}

project_commit() { # message
  git -C "$PROJECT" add -A
  git -C "$PROJECT" commit --quiet -m "$1"
}

# Le plugin installé : les fichiers de son commit, sans historique, dans un
# dossier de cache nommé par son hash court ; GitHub est le remote nu.
install_plugin() {
  local dir
  dir="$ROOT/cache/$(git -C "$PLUGIN" rev-parse --short=12 HEAD)"
  mkdir -p "$dir"
  git -C "$PLUGIN" archive HEAD | tar -x -C "$dir"
  PLUGIN=$dir
  fake_gh_setup
  export FAKE_GH_GIT="$ROOT/remote.git"
}

classify() { run bash "$SCRIPT" "$PROJECT" "$PLUGIN"; }

out() { j -c "$@" <<<"$output"; }

# Un champ d'une entrée, par son nom.
entry() { # nom filtre
  out --arg name "$1" "[.entries[] | select(.name == \$name)] | if length == 1 then .[0] | $2 else \"\(length) entries\" end"
}

V1_BLOCK='## charlouze-skills

Language of produced documents: <language>

Grids: one.

Setup version: <commit>

### Slicing

Slice one.

### Triage

Triage one.
'

@test "a first install gives every instruction of the plugin as missing, to add, and the pushed head for Setup version" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish

  classify
  assert_eq 0 "$status" "status"
  assert_eq '"'"$v1"'"' "$(out .setupVersion)" "setup version"
  assert_eq '[["CLAUDE.md","line","Grids","missing","add"],["CLAUDE.md","section","Slicing","missing","add"],["CLAUDE.md","section","Triage","missing","add"]]' \
    "$(out '[.entries[] | [.file, .kind, .name, .state, .action]]')" "entries"
  assert_eq '"### Slicing\n\nSlice one."' "$(entry Slicing .texts.plugin)" "plugin text, heading included"
  assert_eq null "$(entry Slicing .range)" "no range"
  assert_eq null "$(entry Slicing .after)" "no place in a block that does not exist"
}

# Le bloc V1, tel qu'une mise en place l'a écrit dans un projet.
v1_in_project() { # setup-version (vide : sans la ligne)
  sed -e 's/<language>/French/' -e "s/<commit>/$1/" <<<"$V1_BLOCK" \
    | if [ -z "$1" ]; then grep -v '^Setup version'; else cat; fi | project_block "Set up charlouze"
}

V2_BLOCK=${V1_BLOCK/Grids: one./Grids: two.}
V2_BLOCK=${V2_BLOCK/Slice one./Slice two.}

@test "an instruction untouched since Setup version is stale when the plugin changed it, current otherwise, with the plugin commits that changed it" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Second" <<<"$V2_BLOCK")
  publish
  v1_in_project "$v1"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["Grids","stale","update"],["Slicing","stale","update"],["Triage","current","none"]]' \
    "$(out '[.entries[] | [.name, .state, .action]]')" "states"
  assert_eq '"'"$v1"'"' "$(entry Grids .from)" "base"
  assert_eq '["Grids: one.","Grids: one.","Grids: two."]' "$(entry Grids '[.texts.from, .texts.project, .texts.plugin]')" "texts"
  assert_eq '[{"sha":"'"$v2"'","subject":"Second"}]' "$(entry Slicing .commits)" "commits"
  assert_eq '[]' "$(entry Triage .commits)" "no commit for a current instruction"
  assert_eq null "$(entry Triage .texts)" "no text for a current instruction"
  # Le projet : 1 # Project, 3 ## Agent skills, 5 Matt., 7 ## charlouze-skills,
  # 9 Language, 11 Grids, 13 Setup version, 15 ### Slicing, 19 ### Triage.
  assert_eq '{"start":11,"end":11}' "$(entry Grids .range)" "line range"
  assert_eq '{"start":15,"end":17}' "$(entry Slicing .range)" "section range"
  assert_eq '{"start":19,"end":21}' "$(entry Triage .range)" "last section range"
  assert_eq '"'"$v2"'"' "$(out .setupVersion)" "setup version"
}

@test "without Setup version, an instruction is untouched when it equals the newest version of the plugin that carries the same text" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Second" <<<"$V2_BLOCK")
  publish
  v1_in_project ""

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["Grids","stale","'"$v1"'"],["Slicing","stale","'"$v1"'"],["Triage","current","'"$v2"'"]]' \
    "$(out '[.entries[] | [.name, .state, .from]]')" "states and bases"
}

@test "an instruction older than Setup version is stale from its own version" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Second" <<<"$V2_BLOCK")
  v3=$(plugin_version "Third" <<<"${V2_BLOCK/Triage one./Triage three.}")
  publish
  # Mis en place à v2, sauf Grids restée à v1.
  sed -e 's/<language>/French/' -e "s/<commit>/$v2/" -e 's/Grids: two./Grids: one./' <<<"$V2_BLOCK" | project_block "Set up"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["stale","'"$v1"'"]' "$(entry Grids '[.state, .from]')" "grids"
  assert_eq '["'"$v2"'"]' "$(entry Grids '[.commits[].sha]')" "grids commits"
  assert_eq '["current","'"$v2"'"]' "$(entry Slicing '[.state, .from]')" "slicing"
  assert_eq '["stale","'"$v2"'",["'"$v3"'"]]' "$(entry Triage '[.state, .from, [.commits[].sha]]')" "triage"
}

@test "an edited instruction is kept when the plugin has not changed it since Setup version, asked when it has, each with the project commits that edited it" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  plugin_version "Second" <<<"$V2_BLOCK" >/dev/null
  publish
  v1_in_project "$v1"
  sed -i -e 's/Grids: one./Grids: mine./' -e 's/Triage one./Triage mine./' "$PROJECT/CLAUDE.md"
  project_commit "Edit grids and triage"
  edit=$(git -C "$PROJECT" rev-parse HEAD)
  sed -i -e 's/Triage mine./Triage really mine./' "$PROJECT/CLAUDE.md"
  project_commit "Edit triage again"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited-stale","ask","'"$v1"'","Grids: one.","Grids: mine.","Grids: two."]' \
    "$(entry Grids '[.state, .action, .from, .texts.from, .texts.project, .texts.plugin]')" "grids"
  assert_eq '[{"sha":"'"$edit"'","subject":"Edit grids and triage"}]' "$(entry Grids .projectCommits)" "grids edit"
  assert_eq '["edited","keep","'"$v1"'"]' "$(entry Triage '[.state, .action, .from]')" "triage"
  assert_eq '["Edit grids and triage","Edit triage again"]' "$(entry Triage '[.projectCommits[].subject]')" "triage edits, oldest first"
  assert_eq '[]' "$(entry Slicing .projectCommits)" "the setup commit is no edit"
}

@test "an edit kept by the human is not asked again once Setup version has moved, until the plugin changes it again" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Second" <<<"$V2_BLOCK")
  publish
  v1_in_project "$v1"
  sed -i -e 's/Grids: one./Grids: mine./' "$PROJECT/CLAUDE.md"
  project_commit "Edit grids"
  # La relance : Slicing mis à jour, Grids gardée, Setup version passée à v2.
  sed -i -e 's/Slice one./Slice two./' -e "s/$v1/$v2/" "$PROJECT/CLAUDE.md"
  project_commit "Rerun the setup"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited","keep","'"$v2"'",["Edit grids"]]' "$(entry Grids '[.state, .action, .from, [.projectCommits[].subject]]')" "kept"

  v3=$(plugin_version "Third" <<<"${V2_BLOCK/Grids: two./Grids: three.}")
  publish
  classify
  assert_eq '["edited-stale","ask","'"$v2"'",["'"$v3"'"]]' "$(entry Grids '[.state, .action, .from, [.commits[].sha]]')" "asked again"
}

# Un bloc dont la section a trois paragraphes, pour les fusions.
LONG_BLOCK='## charlouze-skills

Language of produced documents: <language>

Setup version: <commit>

### Slicing

Slice one.

Middle.

End one.
'

@test "an edit made at install, in the commit of the instruction, starts from the closest version, and merges without conflict" {
  v1=$(plugin_version "First" <<<"$LONG_BLOCK")
  v2=$(plugin_version "Second" <<<"${LONG_BLOCK/End one./End two.}")
  publish
  sed -e 's/<language>/French/' -e '/^Setup version/d' -e 's/Slice one./Slice mine./' <<<"$LONG_BLOCK" | project_block "Set up and edit"
  set_up=$(git -C "$PROJECT" rev-parse HEAD)

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited-stale","ask","'"$v1"'",["'"$v2"'"],["'"$set_up"'"]]' \
    "$(entry Slicing '[.state, .action, .from, [.commits[].sha], [.projectCommits[].sha]]')" "slicing"
  assert_eq '{"text":"### Slicing\n\nSlice mine.\n\nMiddle.\n\nEnd two.","conflicts":0}' "$(entry Slicing .merge)" "merge"
}

@test "an edit made after install, without Setup version, starts from the version the project first committed, and a conflicting merge is given as git merge-file marks it" {
  v1=$(plugin_version "First" <<<"$LONG_BLOCK")
  publish
  sed -e 's/<language>/French/' -e '/^Setup version/d' <<<"$LONG_BLOCK" | project_block "Set up"
  # La retouche ressemble plus à v2 qu'à v1.
  sed -i -e 's/Slice one./Slice mine./' -e 's/End one./End two./' "$PROJECT/CLAUDE.md"
  project_commit "Edit slicing"
  v2=$(plugin_version "Second" <<<"$(sed -e 's/Slice one./Slice two./' -e 's/End one./End two./' <<<"$LONG_BLOCK")")
  publish

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited-stale","'"$v1"'",["Edit slicing"]]' "$(entry Slicing '[.state, .from, [.projectCommits[].subject]]')" "slicing"
  assert_eq '{"text":"### Slicing\n\n<<<<<<< project\nSlice mine.\n=======\nSlice two.\n>>>>>>> plugin\n\nMiddle.\n\nEnd two.","conflicts":1}' \
    "$(entry Slicing .merge)" "merge"
}

@test "an instruction removed by a project commit is removed, asked, with that commit; one never set is missing" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Add run" <<<"${V1_BLOCK/Grids: one./Grids: one.

Run: new.}")
  publish
  v1_in_project "$v1"
  sed -i -e '/^### Triage/,$d' "$PROJECT/CLAUDE.md"
  project_commit "Drop triage"
  drop=$(git -C "$PROJECT" rev-parse HEAD)

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["removed","ask",[{"sha":"'"$drop"'","subject":"Drop triage"}]]' "$(entry Triage '[.state, .action, .projectCommits]')" "triage"
  assert_eq '["missing","add",[]]' "$(entry Run '[.state, .action, .projectCommits]')" "run"
  assert_eq null "$(entry Triage .merge)" "no merge for a removed instruction"

  # La relance : Run ajoutée, Triage laissée absente, Setup version passée à v2.
  sed -i -e 's/^Grids: one./Grids: one.\n\nRun: new./' -e "s/$v1/$v2/" "$PROJECT/CLAUDE.md"
  project_commit "Rerun the setup"
  classify
  assert_eq '["removed","keep"]' "$(entry Triage '[.state, .action]')" "a removal kept is not asked again"

  v3=$(plugin_version "Change triage" <<<"$(sed -e 's/^Grids: one./Grids: one.\n\nRun: new./' -e 's/Triage one./Triage three./' <<<"$V1_BLOCK")")
  publish
  classify
  assert_eq '["removed","ask",["'"$v3"'"]]' "$(entry Triage '[.state, .action, [.commits[].sha]]')" "asked again once the plugin changes it"
}

@test "a project whose instructions file was once deleted reads its history past the deletion" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"
  git -C "$PROJECT" rm --quiet CLAUDE.md
  project_commit "Delete CLAUDE.md"
  git -C "$PROJECT" checkout --quiet HEAD~1 -- CLAUDE.md
  sed -i -e 's/Grids: one./Grids: mine./' "$PROJECT/CLAUDE.md"
  project_commit "Bring CLAUDE.md back, edited"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited","keep",["Delete CLAUDE.md","Bring CLAUDE.md back, edited"]]' "$(entry Grids '[.state, .action, [.projectCommits[].subject]]')" "grids"
}

@test "a removal is found across a rename of the instructions file" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"
  sed -i -e '/^### Triage/,$d' "$PROJECT/CLAUDE.md"
  project_commit "Drop triage"
  git -C "$PROJECT" mv CLAUDE.md AGENTS.md
  project_commit "Move to AGENTS.md"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["AGENTS.md","removed",["Drop triage"]]' "$(entry Triage '[.file, .state, [.projectCommits[].subject]]')" "triage"
}

@test "an edit of a version copied by hand, without Setup version, starts from the last version the project held before the edit" {
  v1=$(plugin_version "First" <<<"$LONG_BLOCK")
  v2=$(plugin_version "Second" <<<"${LONG_BLOCK/End one./End two.}")
  publish
  sed -e 's/<language>/French/' -e '/^Setup version/d' <<<"$LONG_BLOCK" | project_block "Set up"
  sed -i -e 's/End one./End two./' "$PROJECT/CLAUDE.md"
  project_commit "Copy the plugin's slicing"
  sed -i -e 's/Slice one./Slice mine./' "$PROJECT/CLAUDE.md"
  project_commit "Edit slicing"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited","keep","'"$v2"'",["Edit slicing"]]' "$(entry Slicing '[.state, .action, .from, [.projectCommits[].subject]]')" "slicing"
}

@test "an instruction the plugin dropped is obsolete when untouched, edited-obsolete when edited; a section the plugin never carried has no entry" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Drop triage and grids" <<<"$(sed -e '/^Grids/d' -e '/^### Triage/,$d' <<<"$V1_BLOCK")")
  publish
  { sed -e 's/<language>/French/' -e "s/<commit>/$v1/" -e 's/Triage one./Triage mine./' <<<"$V1_BLOCK"
    printf '\n### Mine\n\nMy own section.\n'; } | project_block "Set up, edit and add"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["Slicing","current","none"],["Grids","obsolete","remove"],["Triage","edited-obsolete","ask"]]' \
    "$(out '[.entries[] | [.name, .state, .action]]')" "entries"
  assert_eq '["'"$v2"'"]' "$(entry Grids '[.commits[].sha]')" "the commit that dropped it"
  assert_eq null "$(entry Grids .texts.plugin)" "no plugin text"

  # La relance : Grids retirée, Triage gardée, Setup version passée à v2.
  sed -i -e '/^Grids/,+1d' -e "s/$v1/$v2/" "$PROJECT/CLAUDE.md"
  project_commit "Rerun the setup"
  classify
  assert_eq '["edited-obsolete","keep"]' "$(entry Triage '[.state, .action]')" "a dropped edit kept is not asked again"
}

@test "a missing instruction gives the line after which it goes, in the order of the block, before Setup version" {
  plugin_version "First" <<<"$V1_BLOCK" >/dev/null
  v2=$(plugin_version "Add" <<<"$(sed -e 's/^Grids: one./Grids: one.\n\nRun: new./' -e 's/^### Triage/### Middle\n\nMiddle.\n\n### Triage/' <<<"$V1_BLOCK")")
  publish
  v1_in_project "$(git -C "$PLUGIN" rev-parse HEAD~1)"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["Grids","current"],["Run","missing"],["Slicing","current"],["Middle","missing"],["Triage","current"]]' \
    "$(out '[.entries[] | [.name, .state]]')" "entries in the order of the block"
  # Run va après Grids (11), avant Setup version ; Middle après Slicing (15-17).
  assert_eq '[11,17]' "$(out '[.entries[] | select(.state == "missing") | .after]')" "after"
  assert_eq '["add",["'"$v2"'"]]' "$(entry Middle '[.action, [.commits[].sha]]')" "middle"
}

# Un bloc de cinq consignes en ligne, dans l'ordre du gabarit.
LINES_BLOCK='## charlouze-skills

Language of produced documents: <language>

Grids: one.

History: one.

Delivery: one.

Run: one.

Models: one.

Setup version: <commit>
'

# Le projet mis en place sans les lignes nommées.
lines_in_project_without() { # setup-version libellé...
  local block=$LINES_BLOCK name
  block=${block/<commit>/$1}
  for name in "${@:2}"; do block=${block/"$name: one."$'\n\n'/}; done
  project_block "Set up without ${*:2}" <<<"$block"
}

@test "a missing line goes after the present line that precedes it in the template, not after the last one" {
  v1=$(plugin_version "First" <<<"$LINES_BLOCK")
  publish
  lines_in_project_without "$v1" Delivery

  classify
  assert_eq 0 "$status" "status"
  # Le projet : 9 Language, 11 Grids, 13 History, 15 Run, 17 Models, 19 Setup version.
  assert_eq '["missing",13]' "$(entry Delivery '[.state, .after]')" "after History, before Run"
}

@test "missing lines in a row share the same line after which they go, in the order of the template" {
  v1=$(plugin_version "First" <<<"$LINES_BLOCK")
  publish
  lines_in_project_without "$v1" History Delivery

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["History",11],["Delivery",11]]' \
    "$(out '[.entries[] | select(.state == "missing") | [.name, .after]]')" "both after Grids"
}

@test "a missing first instruction goes after the language line, which precedes it in the template" {
  v1=$(plugin_version "First" <<<"$LINES_BLOCK")
  publish
  lines_in_project_without "$v1" Grids

  classify
  assert_eq 0 "$status" "status"
  # Le projet : 9 Language, 11 History.
  assert_eq '["missing",9]' "$(entry Grids '[.state, .after]')" "after Language"
}

@test "a missing line that no present line precedes in the template goes after the last line, before Setup version" {
  v1=$(plugin_version "First" <<<"$LINES_BLOCK")
  publish
  lines_in_project_without "$v1" Grids
  sed -i '/^Language/,+1d' "$PROJECT/CLAUDE.md"
  project_commit "Remove the language"

  classify
  assert_eq 0 "$status" "status"
  # Le projet : 9 History, 11 Delivery, 13 Run, 15 Models, 17 Setup version.
  assert_eq '["missing",15]' "$(entry Grids '[.state, .after]')" "after Models"
}

@test "a removed line goes back after the nearest line of the template, even when the project reordered its lines" {
  v1=$(plugin_version "First" <<<"$LINES_BLOCK")
  publish
  lines_in_project_without "$v1"
  # Grids passe sous Models, et Delivery est retirée.
  sed -i -e '/^Grids/,+1d' -e '/^Delivery/,+1d' -e 's/^Setup version/Grids: one.\n\n&/' "$PROJECT/CLAUDE.md"
  project_commit "Reorder and remove"

  classify
  assert_eq 0 "$status" "status"
  # 9 Language, 11 History, 13 Run, 15 Models, 17 Grids, 19 Setup version.
  assert_eq '["removed",11]' "$(entry Delivery '[.state, .after]')" "after History, not after Grids"
}

@test "line endings, trailing spaces and blank lines around an instruction are no edit" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  sed -e 's/<language>/French/' -e "s/<commit>/$v1/" -e 's/$/  \r/' -e 's/^### Triage/\r\n\r\n### Triage/' <<<"$V1_BLOCK" \
    | project_block "Set up with CRLF"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["current","current","current"]' "$(out '[.entries[].state]')" "states"
}

@test "an unpushed head of a plugin checkout gives no commit for Setup version" {
  plugin_version "First" <<<"$V1_BLOCK" >/dev/null
  publish
  plugin_version "Local" <<<"$V2_BLOCK" >/dev/null

  classify
  assert_eq 0 "$status" "status"
  assert_eq null "$(out .setupVersion)" "setup version"
}

@test "the installed plugin, without a checkout, reads its history from GitHub through gh, following a renamed template" {
  # Le gabarit vivait ailleurs à v1.
  real=$TEMPLATE
  TEMPLATE=skills/old-setup/claude-md-block.md
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  mkdir -p "$PLUGIN/$(dirname "$real")"
  git -C "$PLUGIN" mv "$TEMPLATE" "$real"
  git -C "$PLUGIN" commit --quiet -m "Move the template"
  moved=$(git -C "$PLUGIN" rev-parse HEAD)
  TEMPLATE=$real
  v3=$(plugin_version "Third" <<<"$V2_BLOCK")
  publish
  # Sans Slicing, retirée : ses commits remontent à v1, sous l'ancien chemin.
  sed -e 's/<language>/French/' -e '/^Setup version/d' -e '/^### Slicing/,/^Slice one./d' <<<"$V1_BLOCK" | project_block "Set up"

  for origin in checkout installed; do
    if [ "$origin" = installed ]; then
      install_plugin
      export FAKE_GH_PAGE_SIZE=1
    fi
    classify
    assert_eq 0 "$status" "status from the $origin"
    # La version de départ est la plus récente identique : le renommage pour
    # Grids, v3 pour Triage.
    assert_eq '[["Grids","stale","'"$moved"'"],["Slicing","missing",null],["Triage","current","'"$v3"'"]]' \
      "$(out '[.entries[] | [.name, .state, .from]]')" "states and bases from the $origin"
    assert_eq '["'"$v1"'","'"$v3"'"]' "$(entry Slicing '[.commits[].sha]')" "commits under both paths from the $origin"
    assert_eq '["'"$v3"'"]' "$(entry Grids '[.commits[].sha]')" "commits from the $origin"
    assert_eq '"'"$v3"'"' "$(out .setupVersion)" "setup version from the $origin"
  done
}

@test "the installed plugin with Setup version reads the history from it" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Second" <<<"$V2_BLOCK")
  publish
  v1_in_project "$v1"
  install_plugin

  # Appelé comme la skill l'appelle, depuis son dossier.
  run bash "$SCRIPT" "$PROJECT" "$PLUGIN/skills/setup-charlouze-skills/../.."
  assert_eq 0 "$status" "status"
  assert_eq '[["Grids","stale","'"$v1"'"],["Slicing","stale","'"$v1"'"],["Triage","current","'"$v1"'"]]' \
    "$(out '[.entries[] | [.name, .state, .from]]')" "states and bases"
  assert_eq '"'"$v2"'"' "$(out .setupVersion)" "setup version"
}

# Une version de la déclaration des grilles par défaut, à son chemin.
grids_version() { # message texte [chemin]
  local path=${3:-skills/grid-review/default-grids.md}
  mkdir -p "$PLUGIN/$(dirname "$path")"
  printf '# Grids\n\n%s\n' "$2" >"$PLUGIN/$path"
  git -C "$PLUGIN" add -A
  git -C "$PLUGIN" commit --quiet -m "$1"
  git -C "$PLUGIN" rev-parse HEAD
}

# Le grids.md du plugin d'abord sous son ancien chemin, puis déplacé, puis changé ;
# le projet mis en place à v1, avec le texte donné pour son grids.md.
grids_world() { # texte du grids.md du projet
  plugin_version "First" <<<"$V1_BLOCK" >/dev/null
  v1=$(grids_version "Grids one" "- one" docs/agents/grids.md)
  mkdir -p "$PLUGIN/skills/grid-review"
  git -C "$PLUGIN" mv docs/agents/grids.md skills/grid-review/default-grids.md
  git -C "$PLUGIN" commit --quiet -m "Move the default grids"
  v3=$(grids_version "Grids two" "- two")
  publish
  mkdir -p "$PROJECT/docs/agents"
  printf '# Grids\n\n%s\n' "$1" >"$PROJECT/docs/agents/grids.md"
  v1_in_project "$v1"
}

grids_file_entry() { out "[.entries[] | select(.file == \"docs/agents/grids.md\")] | if length == 1 then .[0] | $1 else \"\(length) entries\" end"; }

@test "a grids.md identical to an old default is stale and follows the default, through its old path" {
  grids_world "- one"

  for origin in checkout installed; do
    [ "$origin" = checkout ] || install_plugin
    classify
    assert_eq 0 "$status" "status from the $origin"
    assert_eq '["declaration","stale","update","'"$v1"'"]' "$(grids_file_entry '[.kind, .state, .action, .from]')" "entry from the $origin"
    assert_eq '["# Grids\n\n- one","# Grids\n\n- two"]' "$(grids_file_entry '[.texts.project, .texts.plugin]')" "texts from the $origin"
    assert_eq '[{"sha":"'"$v3"'","subject":"Grids two"}]' "$(grids_file_entry .commits)" "commits from the $origin"
    assert_eq '{"start":1,"end":3}' "$(grids_file_entry .range)" "the whole file from the $origin"
  done
}

@test "an adapted grids.md is kept, edited-stale, with the plugin commits that changed the default" {
  grids_world "- mine"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited-stale","keep","'"$v1"'","# Grids\n\n- one"]' "$(grids_file_entry '[.state, .action, .from, .texts.from]')" "entry"
  assert_eq '["'"$v3"'"]' "$(grids_file_entry '[.commits[].sha]')" "commits"
}

@test "an unreadable history stops with its own code and nothing on the output when the project has instructions" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"
  install_plugin
  export FAKE_GH_FAIL=repos/

  run --separate-stderr bash "$SCRIPT" "$PROJECT" "$PLUGIN"
  assert_eq 3 "$status" "status"
  assert_eq "" "$output" "output"
}

@test "a first install needs no history: an unreadable one gives every instruction to add, and no Setup version" {
  plugin_version "First" <<<"$V1_BLOCK" >/dev/null
  publish
  install_plugin
  export FAKE_GH_FAIL=repos/

  classify
  assert_eq 0 "$status" "status"
  assert_eq null "$(out .setupVersion)" "setup version"
  assert_eq '["add","add","add"]' "$(out '[.entries[].action]')" "actions"
}

@test "a wrong call is a usage error" {
  run bash "$SCRIPT" "$PROJECT"
  assert_eq 2 "$status" "one argument"
  run bash "$SCRIPT" "$PROJECT" "$ROOT/nowhere"
  assert_eq 2 "$status" "no plugin dir"
}

@test "a template out of the format the script reads stops with its file named, and nothing on the output" {
  plugin_version "First" <<<"$V1_BLOCK" >/dev/null
  sed -i 's/^## The block$/## Block/' "$PLUGIN/$TEMPLATE"
  run --separate-stderr bash "$SCRIPT" "$PROJECT" "$PLUGIN"
  [ "$status" -ne 0 ] && [ "$status" -ne 3 ] || { echo "status $status"; false; }
  assert_eq "" "$output" "output"
  [[ "$stderr" == *'claude-md-block.md: no "## The block" heading'* ]] || { echo "stderr: $stderr"; false; }

  printf '# The plugin block\n\n## The block\n\n```markdown\n## charlouze-skills\n' >"$PLUGIN/$TEMPLATE"
  run --separate-stderr bash "$SCRIPT" "$PROJECT" "$PLUGIN"
  [[ "$stderr" == *"claude-md-block.md: unclosed code fence at line 5"* ]] || { echo "stderr: $stderr"; false; }
}

# --- Les sections taguées des fichiers de Matt ---------------------------------

MATT=skills/setup-charlouze-skills/matt-files.md

# Une section taguée, son corps en une ligne.
tagged() { printf '## %s\n\n<!-- charlouze-skills -->\n\n%s\n' "$1" "$2"; }

# Une version de la consigne des fichiers de Matt : sa table, puis une section
# par consigne. Chaque argument est "fichier|titre|corps". Rend son commit.
matt_version() { # message (fichier|titre|corps)...
  local msg=$1 spec file name body
  shift
  mkdir -p "$PLUGIN/$(dirname "$MATT")"
  {
    printf "# Matt's files\n\n## Planning the change\n\n| File | Change | Done when |\n|---|---|---|\n"
    for spec in "$@"; do
      IFS='|' read -r file name body <<<"$spec"
      printf '| `%s` | Append [%s](#x) at the end of the file | tagged |\n' "$file" "$name"
    done
    printf '| The instructions file | Replace the line with [Domain docs line](#domain-docs-line) | done |\n'
    for spec in "$@"; do
      IFS='|' read -r file name body <<<"$spec"
      printf '\n## %s\n\n````markdown\n' "$name"
      tagged "$name" "$body"
      printf '````\n'
    done
    printf '\n## Domain docs line\n\n```markdown\nMulti-context.\n```\n'
  } >"$PLUGIN/$MATT"
  git -C "$PLUGIN" add -A
  git -C "$PLUGIN" commit --quiet -m "$msg"
  git -C "$PLUGIN" rev-parse HEAD
}

# Un fichier de Matt dans le projet : son texte, puis les sections sur l'entrée.
matt_in_project() { # fichier
  mkdir -p "$PROJECT/docs/agents"
  { printf "# Matt's %s\n\n## File structure\n\nMatt's layout.\n\n" "$1"; cat; } >"$PROJECT/$1"
}

DOMAIN=docs/agents/domain.md
TRIAGE=docs/agents/triage-labels.md

@test "a tagged section is current, stale, edited, edited-stale or missing, never removed, and a tagged section the plugin never carried has no entry" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(matt_version "Matt one" "$DOMAIN|Glossary format|Glossary one." "$DOMAIN|Context map|Map one." \
    "$TRIAGE|Drift|Drift one." "$TRIAGE|Labels|Labels one.")
  v2=$(matt_version "Matt two" "$DOMAIN|Glossary format|Glossary two." "$DOMAIN|Context map|Map one." \
    "$TRIAGE|Drift|Drift one." "$TRIAGE|Labels|Labels two.")
  publish
  v1_in_project "$v1"
  { tagged "Glossary format" "Glossary one."; echo; tagged "Mine" "My own."; } | matt_in_project "$DOMAIN"
  { tagged "Drift" "Drift mine."; echo; tagged "Labels" "Labels mine."; } | matt_in_project "$TRIAGE"
  project_commit "Set up Matt's files"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["docs/agents/domain.md","tagged","Glossary format","stale","update"],["docs/agents/domain.md","tagged","Context map","missing","add"],["docs/agents/triage-labels.md","tagged","Drift","edited","keep"],["docs/agents/triage-labels.md","tagged","Labels","edited-stale","ask"]]' \
    "$(out '[.entries[] | select(.file != "CLAUDE.md") | [.file, .kind, .name, .state, .action]]')" "entries"
  assert_eq '["'"$v1"'","## Glossary format\n\n<!-- charlouze-skills -->\n\nGlossary two.",["'"$v2"'"]]' \
    "$(entry "Glossary format" '[.from, .texts.plugin, [.commits[].sha]]')" "glossary"
  # domain.md : 1 # Matt's, 3 ## File structure, 5 Matt's layout., 7 ## Glossary format, 11 Glossary one., 13 ## Mine, 17 My own.
  assert_eq '{"start":7,"end":11}' "$(entry "Glossary format" .range)" "range"
  assert_eq 11 "$(entry "Context map" .after)" "after the section before it in the plugin"
}

@test "a table row of Matt's files linking a section it lacks stops with its file named, and nothing on the output" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  matt_version "Matt one" "$DOMAIN|Glossary format|Glossary one." >/dev/null
  sed -i 's/^## Glossary format$/## Glossary/' "$PLUGIN/$MATT"
  run --separate-stderr bash "$SCRIPT" "$PROJECT" "$PLUGIN"
  [ "$status" -ne 0 ] && [ "$status" -ne 3 ] || { echo "status $status"; false; }
  assert_eq "" "$output" "output"
  [[ "$stderr" == *'matt-files.md: no "## Glossary format" section for its table row'* ]] || { echo "stderr: $stderr"; false; }
}

@test "a tagged section the plugin dropped is obsolete when untouched, edited-obsolete when edited" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(matt_version "Matt one" "$DOMAIN|Glossary format|Glossary one." "$DOMAIN|Context map|Map one." "$TRIAGE|Drift|Drift one.")
  v2=$(matt_version "Drop the map and the drift" "$DOMAIN|Glossary format|Glossary one.")
  publish
  v1_in_project "$v1"
  { tagged "Glossary format" "Glossary one."; echo; tagged "Context map" "Map one."; } | matt_in_project "$DOMAIN"
  tagged "Drift" "Drift mine." | matt_in_project "$TRIAGE"
  project_commit "Set up Matt's files"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["Glossary format","current","none"],["Context map","obsolete","remove"],["Drift","edited-obsolete","ask"]]' \
    "$(out '[.entries[] | select(.file != "CLAUDE.md") | [.name, .state, .action]]')" "entries"
  assert_eq '["'"$v2"'"]' "$(entry "Context map" '[.commits[].sha]')" "the commit that dropped it"
}

@test "after a rerun of Matt's setup, which drops the tagged sections, every tagged section is missing, never removed, to add at the end of its file" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(matt_version "Matt one" "$DOMAIN|Glossary format|Glossary one." "$DOMAIN|Context map|Map one." "$TRIAGE|Drift|Drift one.")
  publish
  v1_in_project "$v1"
  { tagged "Glossary format" "Glossary one."; echo; tagged "Context map" "Map one."; } | matt_in_project "$DOMAIN"
  tagged "Drift" "Drift mine." | matt_in_project "$TRIAGE"
  project_commit "Set up Matt's files"
  # Un titre ## dans un bloc de code n'ouvre pas de section.
  printf '## Example\n\n```md\n## Drift\n\n<!-- charlouze-skills -->\n```\n' | matt_in_project "$DOMAIN"
  : | matt_in_project "$TRIAGE"
  project_commit "Rerun Matt's setup"

  classify
  assert_eq 0 "$status" "status"
  # domain.md : 7 ## Example, 9-13 le bloc de code ; triage-labels.md : 5 Matt's layout.
  assert_eq '[["docs/agents/domain.md","Glossary format","missing","add",13],["docs/agents/domain.md","Context map","missing","add",13],["docs/agents/triage-labels.md","Drift","missing","add",5]]' \
    "$(out '[.entries[] | select(.file != "CLAUDE.md") | [.file, .name, .state, .action, .after]]')" "entries"
}

@test "a rerun on a project set up before the closing reasons adds their section, after Kinds, without a question" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(matt_version "Before the closing reasons" "$TRIAGE|Kinds|Kinds one.")
  # La vraie consigne : sa ligne de table et sa section sont ce que lit le script.
  cp "$BATS_TEST_DIRNAME/../matt-files.md" "$PLUGIN/$MATT"
  git -C "$PLUGIN" commit --quiet -am "Closing reasons"
  publish
  v1_in_project "$v1"
  tagged "Kinds" "Kinds one." | matt_in_project "$TRIAGE"
  project_commit "Set up Matt's files"

  classify
  assert_eq 0 "$status" "status"
  # triage-labels.md : 7 ## Kinds, 11 Kinds one.
  assert_eq '["docs/agents/triage-labels.md","tagged","missing","add",11]' \
    "$(entry "Closing reasons" '[.file, .kind, .state, .action, .after]')" "section absent"
  assert_eq 0 "$(out '[.entries[] | select(.action == "ask")] | length')" "no question"

  { tagged "Kinds" "Kinds one."; echo; entry "Closing reasons" .texts.plugin | jq -r .; } | matt_in_project "$TRIAGE"
  project_commit "Rerun the setup"
  classify
  assert_eq '["current","none"]' "$(entry "Closing reasons" '[.state, .action]')" "section written as the plugin gives it"
}

# --- Les fichiers de consignes entiers -----------------------------------------

CHANGE_SPEC_FILE=docs/agents/change-spec.md
GIT_HISTORY_FILE=docs/agents/git-history.md

# Une version des fichiers entiers du plugin, chaque argument "fichier|texte",
# un texte vide supprimant le fichier. Rend son commit.
files_version() { # message (fichier|texte)...
  local msg=$1 spec name text
  shift
  for spec in "$@"; do
    IFS='|' read -r name text <<<"$spec"
    if [ -z "$text" ]; then
      git -C "$PLUGIN" rm --quiet "skills/setup-charlouze-skills/$name"
    else
      mkdir -p "$PLUGIN/skills/setup-charlouze-skills"
      printf '# %s\n\n%s\n' "$name" "$text" >"$PLUGIN/skills/setup-charlouze-skills/$name"
    fi
  done
  git -C "$PLUGIN" add -A
  git -C "$PLUGIN" commit --quiet -m "$msg"
  git -C "$PLUGIN" rev-parse HEAD
}

file_in_project() { # fichier texte
  mkdir -p "$PROJECT/docs/agents"
  printf '# %s\n\n%s\n' "$(basename "$1")" "$2" >"$PROJECT/$1"
}

# Un champ de l'entrée d'un fichier entier.
file_entry() { # fichier filtre
  out --arg file "$1" "[.entries[] | select(.file == \$file)] | if length == 1 then .[0] | $2 else \"\(length) entries\" end"
}

# Le classement en cours ajoute une consigne neuve sans question : son fichier,
# et sa ligne du bloc, après Grids.
assert_line_and_file_added() { # libellé fichier ligne
  assert_eq 0 "$status" "status"
  assert_eq '["missing","add"]' "$(file_entry "$2" '[.state, .action]')" "file absent"
  assert_eq '["missing","add","'"$3"'"]' "$(entry "$1" '[.state, .action, .texts.plugin]')" "new line"
  assert_eq "$(entry Grids '.range.end')" "$(entry "$1" .after)" "placed after Grids"
  assert_eq 0 "$(out '[.entries[] | select(.action == "ask")] | length')" "no question"
}

# Le fichier ajouté au projet avec le texte du plugin, un nouveau classement le dit à jour.
assert_file_current_once_added() { # fichier texte
  file_in_project "$1" "$2"
  project_commit "Add the file"
  classify
  assert_eq 0 "$status" "status"
  assert_eq '["current","none"]' "$(file_entry "$1" '[.state, .action]')" "file identical to the plugin's"
}

@test "a whole file identical to an old version of the plugin is stale, from that version; one equal to the plugin is current" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(files_version "Files one" "change-spec.md|Spec one." "git-history.md|History one.")
  v2=$(files_version "Spec two" "change-spec.md|Spec two.")
  publish
  v1_in_project ""
  file_in_project "$CHANGE_SPEC_FILE" "Spec one."
  file_in_project "$GIT_HISTORY_FILE" "History one."
  project_commit "Set up the files"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["docs/agents/change-spec.md","file",null,"stale","update"],["docs/agents/git-history.md","file",null,"current","none"]]' \
    "$(out '[.entries[] | select(.kind == "file") | [.file, .kind, .name, .state, .action]]')" "entries"
  assert_eq '["'"$v1"'","# change-spec.md\n\nSpec two.",["'"$v2"'"],{"start":1,"end":3},null]' \
    "$(file_entry "$CHANGE_SPEC_FILE" '[.from, .texts.plugin, [.commits[].sha], .range, .after]')" "change spec"
}

@test "a whole file is edited when the plugin has not changed it since Setup version, edited-stale when it has" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(files_version "Files one" "change-spec.md|Spec one." "git-history.md|History one.")
  files_version "Spec two" "change-spec.md|Spec two." >/dev/null
  publish
  v1_in_project "$v1"
  file_in_project "$CHANGE_SPEC_FILE" "Spec mine."
  file_in_project "$GIT_HISTORY_FILE" "History mine."
  project_commit "Set up and edit the files"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited-stale","ask","'"$v1"'","# change-spec.md\n\nSpec one."]' \
    "$(file_entry "$CHANGE_SPEC_FILE" '[.state, .action, .from, .texts.from]')" "change spec"
  assert_eq '["edited","keep","'"$v1"'"]' "$(file_entry "$GIT_HISTORY_FILE" '[.state, .action, .from]')" "git history"
}

@test "a whole file absent from the project is missing, with no place in it; one the plugin dropped is obsolete, or edited-obsolete when edited" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(files_version "Files one" "change-spec.md|Spec one." "git-history.md|History one.")
  v2=$(files_version "Drop the change spec" "change-spec.md|")
  publish
  v1_in_project "$v1"
  file_in_project "$CHANGE_SPEC_FILE" "Spec one."
  project_commit "Set up the change spec only"

  # Le fichier supprimé ne se lit pas au commit qui le supprime, d'aucune source.
  for origin in checkout installed; do
    [ "$origin" = checkout ] || install_plugin
    classify
    assert_eq 0 "$status" "status from the $origin"
    assert_eq '["obsolete","remove",null,["'"$v2"'"]]' \
      "$(file_entry "$CHANGE_SPEC_FILE" '[.state, .action, .texts.plugin, [.commits[].sha]]')" "change spec from the $origin"
    assert_eq '["missing","add",null,null]' "$(file_entry "$GIT_HISTORY_FILE" '[.state, .action, .range, .after]')" "git history from the $origin"
  done

  file_in_project "$CHANGE_SPEC_FILE" "Spec mine."
  project_commit "Edit the change spec"
  classify
  assert_eq 0 "$status" "status"
  assert_eq '"edited-obsolete"' "$(file_entry "$CHANGE_SPEC_FILE" .state)" "edited change spec"
}

@test "a project with instructions but no plugin block still needs the history; Matt's files without tagged sections do not" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  matt_version "Matt one" "$DOMAIN|Glossary format|Glossary one." >/dev/null
  files_version "Files one" "change-spec.md|Spec one." "git-history.md|History one." >/dev/null
  files_version "Spec two" "change-spec.md|Spec two." >/dev/null
  publish
  : | matt_in_project "$DOMAIN"
  file_in_project "$CHANGE_SPEC_FILE" "Spec one."
  project_commit "Keep the change spec only"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '"stale"' "$(file_entry "$CHANGE_SPEC_FILE" .state)" "an old change spec, without the block"

  install_plugin
  export FAKE_GH_FAIL=repos/
  run --separate-stderr bash "$SCRIPT" "$PROJECT" "$PLUGIN"
  assert_eq 3 "$status" "status with an unreadable history"
  assert_eq "" "$output" "output"

  rm "$PROJECT/$CHANGE_SPEC_FILE"
  classify
  assert_eq 0 "$status" "status of Matt's files alone, with an unreadable history"
}

@test "a whole file deleted by a project commit is removed, asked, with that commit" {
  plugin_version "Block" <<<"$V1_BLOCK" >/dev/null
  v1=$(files_version "Files one" "change-spec.md|Spec one." "git-history.md|History one.")
  publish
  v1_in_project "$v1"
  file_in_project "$CHANGE_SPEC_FILE" "Spec one."
  file_in_project "$GIT_HISTORY_FILE" "History one."
  project_commit "Set up the files"
  git -C "$PROJECT" rm --quiet "$CHANGE_SPEC_FILE"
  project_commit "Drop the change spec"
  drop=$(git -C "$PROJECT" rev-parse HEAD)

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["removed","ask",[{"sha":"'"$drop"'","subject":"Drop the change spec"}],null]' \
    "$(file_entry "$CHANGE_SPEC_FILE" '[.state, .action, .projectCommits, .range]')" "change spec"
  assert_eq '"current"' "$(file_entry "$GIT_HISTORY_FILE" .state)" "git history"
}

STACKED_FILE=docs/agents/stacked-delivery.md

@test "the stacked delivery moved from the block's sections to its file: the file is added, then current; the old section is removed when untouched, asked when edited" {
  local sections="$V1_BLOCK
### Stacked delivery with \`implement-spec\`

Stack one.

### Stacked delivery with \`implement\`

Stack many.
"
  v1=$(plugin_version "Sections" <<<"$sections")
  plugin_version "Lines only" <<<"$(sed -e 's/^Grids: one./Grids: one.\n\nStacked delivery: follow the file./' <<<"$V1_BLOCK")" >/dev/null
  files_version "Stacked delivery file" "stacked-delivery.md|Stack one. Stack many." >/dev/null
  publish
  sed -e 's/<language>/French/' -e "s/<commit>/$v1/" <<<"$sections" | project_block "Set up the sections"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["missing","add"]' "$(file_entry "$STACKED_FILE" '[.state, .action]')" "file absent"
  assert_eq '["obsolete","remove"]' "$(entry 'Stacked delivery with `implement-spec`' '[.state, .action]')" "intact section"
  assert_eq '["missing","add"]' "$(entry 'Stacked delivery' '[.state, .action]')" "new line"

  file_in_project "$STACKED_FILE" "Stack one. Stack many."
  sed -i -e 's/^Stack one./Stack mine./' "$PROJECT/CLAUDE.md"
  project_commit "Add the file, edit the section"
  classify
  assert_eq 0 "$status" "status"
  assert_eq '["current","none"]' "$(file_entry "$STACKED_FILE" '[.state, .action]')" "file identical to the plugin's"
  assert_eq '["edited-obsolete","ask"]' "$(entry 'Stacked delivery with `implement-spec`' '[.state, .action]')" "edited section"
}

@test "slicing, triage and the domain docs moved from the block's sections to their files: each file is added, then current; each old section is removed when untouched, asked when edited" {
  # Sans les sections de V1_BLOCK, nommées comme les nouvelles lignes.
  local base="${V1_BLOCK%%### Slicing*}"
  local sections="$base### Slicing with \`to-tickets\`

Slice many.

### Autonomous triage with \`triage\`

Triage alone.

### Domain docs through the change spec

Docs in specs.
"
  v1=$(plugin_version "Sections" <<<"$sections")
  plugin_version "Lines only" <<<"$(sed -e 's/^Grids: one./Grids: one.\n\nSlicing: follow its file.\n\nTriage: follow its file.\n\nDomain docs in change specs: follow its file./' <<<"$base")" >/dev/null
  files_version "Their files" "slicing.md|Slice many." "autonomous-triage.md|Triage alone." "domain-docs.md|Docs in specs." >/dev/null
  publish
  sed -e 's/<language>/French/' -e "s/<commit>/$v1/" <<<"$sections" | project_block "Set up the sections"

  classify
  assert_eq 0 "$status" "status"
  local file section
  for file in slicing autonomous-triage domain-docs; do
    assert_eq '["missing","add"]' "$(file_entry "docs/agents/$file.md" '[.state, .action]')" "$file absent"
  done
  for section in 'Slicing with `to-tickets`' 'Autonomous triage with `triage`' 'Domain docs through the change spec'; do
    assert_eq '["obsolete","remove"]' "$(entry "$section" '[.state, .action]')" "$section intact"
  done
  for line in Slicing Triage 'Domain docs in change specs'; do
    assert_eq '["missing","add"]' "$(entry "$line" '[.state, .action]')" "$line line"
  done

  file_in_project docs/agents/slicing.md "Slice many."
  file_in_project docs/agents/autonomous-triage.md "Triage alone."
  file_in_project docs/agents/domain-docs.md "Docs in specs."
  sed -i -e 's/^Triage alone./Triage mine./' "$PROJECT/CLAUDE.md"
  project_commit "Add the files, edit the triage section"
  classify
  assert_eq 0 "$status" "status"
  for file in slicing autonomous-triage domain-docs; do
    assert_eq '["current","none"]' "$(file_entry "docs/agents/$file.md" '[.state, .action]')" "$file identical to the plugin's"
  done
  assert_eq '["edited-obsolete","ask"]' "$(entry 'Autonomous triage with `triage`' '[.state, .action]')" "edited section"
  for section in 'Slicing with `to-tickets`' 'Domain docs through the change spec'; do
    assert_eq '["obsolete","remove"]' "$(entry "$section" '[.state, .action]')" "$section untouched"
  done
}

@test "the models rule moved from the block's Models line to its file: the file is added, then current; the old Models line, untouched, is updated without a question" {
  local long="${V1_BLOCK/Grids: one./Grids: one.

Models: the whole rule.}"
  v1=$(plugin_version "Long Models line" <<<"$long")
  plugin_version "Short Models line" <<<"${V1_BLOCK/Grids: one./Grids: one.

Models: follow the file.}" >/dev/null
  files_version "Models rule file" "subagent-models.md|The whole rule." >/dev/null
  publish
  sed -e 's/<language>/French/' -e "s/<commit>/$v1/" <<<"$long" | project_block "Set up the long line"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["missing","add"]' "$(file_entry docs/agents/subagent-models.md '[.state, .action]')" "file absent"
  assert_eq '["stale","update"]' "$(entry Models '[.state, .action]')" "old Models line intact"
  assert_eq '"Models: follow the file."' "$(entry Models .texts.plugin)" "plugin text"

  file_in_project docs/agents/subagent-models.md "The whole rule."
  project_commit "Add the file"
  classify
  assert_eq 0 "$status" "status"
  assert_eq '["current","none"]' "$(file_entry docs/agents/subagent-models.md '[.state, .action]')" "file identical to the plugin's"
}

@test "a rerun on a project set up before the question rounds adds their file and their line, after Grids" {
  v1=$(plugin_version "No question rounds" <<<"$V1_BLOCK")
  plugin_version "Question rounds line" <<<"${V1_BLOCK/Grids: one./Grids: one.

Question rounds: follow the file.}" >/dev/null
  files_version "Question rounds file" "question-rounds.md|Frozen questions." >/dev/null
  publish
  v1_in_project "$v1"

  classify
  assert_line_and_file_added "Question rounds" docs/agents/question-rounds.md "Question rounds: follow the file."

  assert_file_current_once_added docs/agents/question-rounds.md "Frozen questions."
}

@test "a rerun on a project set up before the block lost its Grids and Run lines removes them when untouched, without a question" {
  v1=$(plugin_version "Grids and Run lines" <<<"$LINES_BLOCK")
  v2=$(plugin_version "Drop Grids and Run" <<<"$(sed -e '/^Grids: /,+1d' -e '/^Run: /,+1d' <<<"$LINES_BLOCK")")
  publish
  lines_in_project_without "$v1"

  classify
  assert_eq 0 "$status" "status"
  # Le projet : 9 Language, 11 Grids, 13 History, 15 Delivery, 17 Run, 19 Models.
  assert_eq '[["Grids","obsolete","remove",{"start":11,"end":11}],["Run","obsolete","remove",{"start":17,"end":17}]]' \
    "$(out '[.entries[] | select(.action != "none") | [.name, .state, .action, .range]]')" "only the two dropped lines change"
  assert_eq '["'"$v2"'"]' "$(entry Grids '[.commits[].sha]')" "the commit that dropped them"
}

@test "a rerun on a project set up before the layer file adds it, without a question, beside the stacked delivery file it completes" {
  v1=$(plugin_version "Lines" <<<"$V1_BLOCK")
  files_version "Stacked delivery file" "stacked-delivery.md|Stack and layer." >/dev/null
  v2=$(files_version "Split the layer file" "stacked-delivery.md|Stack." "layer.md|Layer.")
  publish
  v1_in_project "$v1"
  file_in_project "$STACKED_FILE" "Stack and layer."
  project_commit "Add the stacked delivery file"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["missing","add",null]' "$(file_entry docs/agents/layer.md '[.state, .action, .range]')" "layer file absent"
  assert_eq '["stale","update",["'"$v2"'"]]' "$(file_entry "$STACKED_FILE" '[.state, .action, [.commits[].sha]]')" "stacked delivery file"

  file_in_project docs/agents/layer.md "Layer."
  project_commit "Add the file"
  classify
  assert_eq 0 "$status" "status"
  assert_eq '["current","none"]' "$(file_entry docs/agents/layer.md '[.state, .action]')" "file identical to the plugin's"
}

@test "a rerun on a project set up before the single pull request removes the stacked delivery files and line, asks when edited, and adds the ones that replace them" {
  local base="${V1_BLOCK/Grids: one./Grids: one.

Stacked delivery: follow the file.}"
  plugin_version "Stack" <<<"$base" >/dev/null
  v1=$(files_version "Stack files" "stacked-delivery.md|Stack." "layer.md|Layer.")
  plugin_version "Single pull request" <<<"${base/Stacked delivery: follow the file./Delivery: follow the file.}" >/dev/null
  files_version "Delivery files" "stacked-delivery.md|" "layer.md|" "delivery.md|Deliver." "ticket-work.md|Work." >/dev/null
  publish
  sed -e 's/<language>/French/' -e "s/<commit>/$v1/" <<<"$base" | project_block "Set up the stack"
  file_in_project "$STACKED_FILE" "Stack."
  file_in_project docs/agents/layer.md "Layer."
  project_commit "Add the stack files"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["obsolete","remove"]' "$(file_entry "$STACKED_FILE" '[.state, .action]')" "stacked delivery file"
  assert_eq '["obsolete","remove"]' "$(file_entry docs/agents/layer.md '[.state, .action]')" "layer file"
  assert_eq '["obsolete","remove"]' "$(entry 'Stacked delivery' '[.state, .action]')" "old line"
  assert_eq '["missing","add"]' "$(file_entry docs/agents/delivery.md '[.state, .action]')" "delivery file"
  assert_eq '["missing","add"]' "$(file_entry docs/agents/ticket-work.md '[.state, .action]')" "ticket work file"
  assert_eq '["missing","add"]' "$(entry 'Delivery' '[.state, .action]')" "new line"

  file_in_project docs/agents/layer.md "Layer mine."
  project_commit "Edit the layer file"
  classify
  assert_eq 0 "$status" "status"
  assert_eq '["edited-obsolete","ask"]' "$(file_entry docs/agents/layer.md '[.state, .action]')" "edited layer file"
}

@test "a rerun on a project set up before the agent check adds its file and its line, after Grids, without a question" {
  v1=$(plugin_version "No agent check" <<<"$V1_BLOCK")
  plugin_version "Agent check line" <<<"${V1_BLOCK/Grids: one./Grids: one.

Agent check: follow the file.}" >/dev/null
  files_version "Agent check file" "agent-check.md|Run the product." >/dev/null
  publish
  v1_in_project "$v1"

  classify
  assert_line_and_file_added "Agent check" docs/agents/agent-check.md "Agent check: follow the file."

  assert_file_current_once_added docs/agents/agent-check.md "Run the product."
}

@test "a rerun on a project set up before the design choices adds their file, without a question, and no line" {
  v1=$(plugin_version "No design choices" <<<"$V1_BLOCK")
  files_version "Design choices file" "design-choices.md|What a design choice is." >/dev/null
  publish
  v1_in_project "$v1"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["docs/agents/design-choices.md","missing","add"]]' \
    "$(out '[.entries[] | select(.action != "none") | [.file, .state, .action]]')" "only the file changes"

  file_in_project docs/agents/design-choices.md "What a design choice is."
  project_commit "Add the file"
  classify
  assert_eq 0 "$status" "status"
  assert_eq '["current","none"]' "$(file_entry docs/agents/design-choices.md '[.state, .action]')" "file identical to the plugin's"
}

@test "a rerun on a project set up before the roadmap adds its file, its line, after Grids, and the closing reasons, without a question" {
  v1=$(plugin_version "No roadmap" <<<"$V1_BLOCK")
  matt_version "Kinds" "$TRIAGE|Kinds|Kinds one." >/dev/null
  plugin_version "Roadmap line" <<<"${V1_BLOCK/Grids: one./Grids: one.

Roadmap: follow the file.}" >/dev/null
  matt_version "Closing reasons" "$TRIAGE|Kinds|Kinds one." "$TRIAGE|Closing reasons|Three reasons." >/dev/null
  files_version "Roadmap file" "roadmap.md|Objective, then path." >/dev/null
  publish
  v1_in_project "$v1"
  tagged "Kinds" "Kinds one." | matt_in_project "$TRIAGE"
  project_commit "Set up Matt's files"

  classify
  assert_line_and_file_added "Roadmap" docs/agents/roadmap.md "Roadmap: follow the file."
  assert_eq '["missing","add"]' "$(entry 'Closing reasons' '[.state, .action]')" "new tagged section"

  assert_file_current_once_added docs/agents/roadmap.md "Objective, then path."
}

# --- Le placement de la section de Matt et du bloc du plugin ----------------------------------------------------

# Le déplacement des consignes : CLAUDE.md passe dans AGENTS.md, et n'en garde que l'import.
move_to_agents_md() { # message
  git -C "$PROJECT" mv CLAUDE.md AGENTS.md
  echo '@AGENTS.md' >"$PROJECT/CLAUDE.md"
  project_commit "$1"
}

# Le placement de la section de Matt ou du bloc du plugin : [action, [[fichier, début, fin]...]].
placed() { out ".placement.$1 | [.action, [.files[] | [.file, .range.start, .range.end]]]"; }

@test "with everything in CLAUDE.md and no AGENTS.md, Matt's block and the plugin block move to AGENTS.md, which CLAUDE.md must import" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '"AGENTS.md"' "$(out .placement.file)" "file once placed"
  assert_eq '["move",[["CLAUDE.md",3,5]]]' "$(placed agentSkills)" "Matt's block"
  assert_eq '["move",[["CLAUDE.md",7,21]]]' "$(placed pluginBlock)" "plugin block"
  assert_eq '"add"' "$(out .placement.import)" "import"
  assert_eq '"CLAUDE.md"' "$(entry Grids .file)" "the entries still read CLAUDE.md"
}

@test "with everything in AGENTS.md, imported by CLAUDE.md, nothing moves, and the entries read AGENTS.md" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"
  move_to_agents_md "Move to AGENTS.md"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '"AGENTS.md"' "$(out .placement.file)" "file"
  assert_eq '["none",[["AGENTS.md",3,5]]]' "$(placed agentSkills)" "Matt's block"
  assert_eq '["none",[["AGENTS.md",7,21]]]' "$(placed pluginBlock)" "plugin block"
  assert_eq '"none"' "$(out .placement.import)" "import"
  assert_eq '"AGENTS.md"' "$(entry Grids .file)" "AGENTS.md first, whatever CLAUDE.md holds"
  assert_eq '["AGENTS.md","current"]' "$(entry Grids '[.file, .state]')" "entries"
}

@test "Matt's block in both files is replaced by the one of CLAUDE.md" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"
  move_to_agents_md "Move to AGENTS.md"
  printf '@AGENTS.md\n\n## Agent skills\n\nMatt again.\n' >"$PROJECT/CLAUDE.md"
  project_commit "Rerun Matt"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["replace",[["AGENTS.md",3,5],["CLAUDE.md",3,5]]]' "$(placed agentSkills)" "Matt's block"
  assert_eq '["none",[["AGENTS.md",7,21]]]' "$(placed pluginBlock)" "plugin block"
  assert_eq '"none"' "$(out .placement.import)" "import"
  assert_eq '"AGENTS.md"' "$(entry Grids .file)" "AGENTS.md first, whatever CLAUDE.md holds"
}

@test "a plugin block in both files is removed from CLAUDE.md" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"
  git -C "$PROJECT" show HEAD:CLAUDE.md >"$ROOT/claude"
  move_to_agents_md "Move to AGENTS.md"
  sed -n '7,$p' "$ROOT/claude" >>"$PROJECT/CLAUDE.md"
  project_commit "Paste the block back"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["none",[["AGENTS.md",3,5]]]' "$(placed agentSkills)" "Matt's block"
  assert_eq '["remove",[["AGENTS.md",7,21],["CLAUDE.md",2,16]]]' "$(placed pluginBlock)" "plugin block"
}

@test "an AGENTS.md alone, without CLAUDE.md, stays, and CLAUDE.md must import it" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  git -C "$PROJECT" mv CLAUDE.md AGENTS.md
  project_commit "Matt in AGENTS.md"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '"AGENTS.md"' "$(out .placement.file)" "file"
  assert_eq '["none",[["AGENTS.md",3,5]]]' "$(placed agentSkills)" "Matt's block"
  assert_eq '["none",[]]' "$(placed pluginBlock)" "no plugin block yet"
  assert_eq '"add"' "$(out .placement.import)" "import"
}

@test "moved instructions keep their state: the move is no edit, and the edits made in CLAUDE.md keep their commits" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  v2=$(plugin_version "Second" <<<"$V2_BLOCK")
  publish
  printf '# Agents\n\nNotes for Codex.\n' >"$PROJECT/AGENTS.md"
  v1_in_project "$v1"
  sed -i -e 's/Grids: one./Grids: mine./' "$PROJECT/CLAUDE.md"
  project_commit "Edit grids"
  edit=$(git -C "$PROJECT" rev-parse HEAD)
  # La section de Matt et le bloc du plugin arrivent dans un AGENTS.md qui existait : git ne les suit pas d'un fichier à l'autre.
  sed -n '2,$p' "$PROJECT/CLAUDE.md" >>"$PROJECT/AGENTS.md"
  echo '@AGENTS.md' >"$PROJECT/CLAUDE.md"
  project_commit "Move the blocks to AGENTS.md"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '[["Grids","edited-stale",["'"$edit"'"]],["Slicing","stale",[]],["Triage","current",[]]]' \
    "$(out '[.entries[] | select(.file == "AGENTS.md") | [.name, .state, [.projectCommits[].sha]]]')" "states"
}

@test "with Matt's block in AGENTS.md and the plugin block left in CLAUDE.md, the entries read CLAUDE.md, where the block is" {
  v1=$(plugin_version "First" <<<"$V1_BLOCK")
  publish
  v1_in_project "$v1"
  # La section de Matt a seule quitté CLAUDE.md : le déplacement du bloc du plugin a été refusé.
  printf '## Agent skills\n\nMatt.\n' >"$PROJECT/AGENTS.md"
  sed -i -e '3,6d' "$PROJECT/CLAUDE.md"
  project_commit "Matt in AGENTS.md"

  classify
  assert_eq 0 "$status" "status"
  assert_eq '["move",[["CLAUDE.md",3,17]]]' "$(placed pluginBlock)" "plugin block"
  assert_eq '["CLAUDE.md","current"]' "$(entry Grids '[.file, .state]')" "the entries read the plugin block where it is"
}

@test "the script classifies exactly the whole-file instructions that instruction-files.md lists" {
  listed=$(sed -n 's/^- `docs\/agents\/\([a-z-]*\)\.md`.*/\1/p' "$BATS_TEST_DIRNAME/../instruction-files.md" | sort)
  # Le tableau tient sur une ligne : un autre format le laisse vide, et le test échoue.
  classified=$(sed -n 's/^file_instructions=(\(.*\))$/\1/p' "$SCRIPT" | tr ' ' '\n' | sort)
  [ -n "$listed" ] && [ -n "$classified" ]
  assert_eq "$listed" "$classified" "whole-file instructions"
}
