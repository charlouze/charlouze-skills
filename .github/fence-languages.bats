#!/usr/bin/env bats
# Tests de la vérification des blocs de code : chacun écrit ses fichiers
# Markdown dans son dossier temporaire.
#
#   bats .github/fence-languages.bats

bats_require_minimum_version 1.5.0

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/fence-languages.sh"
  cd "$BATS_TEST_TMPDIR"
}

check() { run bash "$SCRIPT" "$@"; }

@test "a fence without a language is reported by its file and line, with code 1" {
  printf 'Texte\n\n```\nls\n```\n' > a.md
  check a.md
  [ "$status" -eq 1 ]
  [ "$output" = "a.md:3" ]
}

@test "fences that name their language pass with code 0 and print nothing" {
  printf '```bash\nls\n```\n\n```text\nx\n```\n' > a.md
  check a.md
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a fence nested in a longer one is content: neither reported nor closing it" {
  printf '%s\n' '````markdown' '```' 'tree' '```' '```bash' '````' '' '```' 'ls' '```' > a.md
  check a.md
  [ "$status" -eq 1 ]
  [ "$output" = "a.md:8" ]
}

@test "tilde fences follow the same rule, and a backtick run does not close them" {
  printf '%s\n' '~~~' '```' '~~~' '' '~~~text' 'x' '~~~' > a.md
  check a.md
  [ "$status" -eq 1 ]
  [ "$output" = "a.md:1" ]
}

@test "each file is checked on its own: a fence left open does not swallow the next file" {
  printf '%s\n' '```bash' 'ls' > a.md
  printf '%s\n' '```' 'ls' '```' > b.md
  check a.md b.md
  [ "$status" -eq 1 ]
  [ "$output" = "$(printf '%s\n' 'a.md:1: unclosed' 'b.md:1')" ]
}

@test "a fence left open at the end of its file is reported, since it hides the fences after it" {
  printf '%s\n' '```bash' 'ls' '' '```' 'ls' > a.md
  check a.md
  [ "$status" -eq 0 ]
  printf '%s\n' 'Texte' '````text' 'ls' '```' > a.md
  check a.md
  [ "$status" -eq 1 ]
  [ "$output" = "a.md:2: unclosed" ]
}
