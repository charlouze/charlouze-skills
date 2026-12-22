#!/usr/bin/env bats
# Tests du garde-fou de taille du bloc du plugin : chacun écrit un gabarit
# factice dans son dossier temporaire.
#
#   bats .github/plugin-block-size.bats

bats_require_minimum_version 1.5.0

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/plugin-block-size.sh"
  cd "$BATS_TEST_TMPDIR"
  mkdir -p skills/setup-charlouze-skills
}

# template <octets du bloc> : un gabarit dont le premier bloc de code sous
# `## The block` pèse ce nombre d'octets, suivi d'un second bloc plus gros.
template() {
  {
    printf '%s\n' '# The plugin block' '' '```text' "$(head -c 9000 /dev/zero | tr '\0' 'y')" '```' '' '## The block' '' 'Texte.' '' '```markdown'
    head -c "$(($1 - 1))" /dev/zero | tr '\0' 'x'
    printf '\n%s\n' '```' '' '```text' "$(head -c 9000 /dev/zero | tr '\0' 'z')" '```'
  } > skills/setup-charlouze-skills/claude-md-block.md
}

check() { run bash "$SCRIPT"; }

@test "a block up to 4096 bytes passes with code 0 and prints nothing" {
  template 4096
  check
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "a block over 4096 bytes fails with code 1, giving its size and the limit" {
  template 4097
  check
  [ "$status" -eq 1 ]
  [ "$output" = "skills/setup-charlouze-skills/claude-md-block.md: the plugin block is 4097 bytes, over the 4096-byte limit" ]
}

@test "a template without a fence under its heading fails" {
  printf '%s\n' '## The block' '' 'Texte.' > skills/setup-charlouze-skills/claude-md-block.md
  check
  [ "$status" -eq 1 ]
  [ "$output" = "skills/setup-charlouze-skills/claude-md-block.md: no code fence under ## The block" ]
}
