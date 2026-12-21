#!/usr/bin/env bats
# Tests de la vérification des manifestes : chacun monte un plugin factice,
# deux skills dont une réservée à l'humain, dans son dossier temporaire.
#
#   bats .github/manifests.bats

bats_require_minimum_version 1.5.0

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/manifests.sh"
  cd "$BATS_TEST_TMPDIR"
  mkdir -p .claude-plugin .codex-plugin .agents/plugins
  cat > .claude-plugin/plugin.json <<'EOF'
{
  "name": "demo",
  "description": "Demo plugin.",
  "repository": "https://github.com/someone/demo",
  "skills": ["./skills/alpha", "./skills/beta"]
}
EOF
  cat > .codex-plugin/plugin.json <<'EOF'
{
  "name": "demo",
  "description": "Demo plugin.",
  "skills": "./skills/",
  "interface": { "displayName": "Demo" }
}
EOF
  cat > .agents/plugins/marketplace.json <<'EOF'
{
  "name": "demo",
  "plugins": [
    {
      "name": "demo",
      "source": { "source": "url", "url": "https://github.com/someone/demo.git", "ref": "main" },
      "policy": { "installation": "AVAILABLE" }
    }
  ]
}
EOF
  skill alpha false
  skill beta true
}

# skill <nom> <réservée : true|false> : une skill et son agents/openai.yaml.
skill() {
  mkdir -p "skills/$1/agents"
  {
    printf -- '---\nname: %s\ndescription: Skill %s.\n' "$1" "$1"
    if [ "$2" = true ]; then printf 'disable-model-invocation: true\n'; fi
    printf -- '---\n\n# %s\n' "$1"
  } > "skills/$1/SKILL.md"
  {
    printf 'interface:\n  display_name: "%s"\n  short_description: "Skill %s"\n' "$1" "$1"
    if [ "$2" = true ]; then printf 'policy:\n  allow_implicit_invocation: false\n'; fi
  } > "skills/$1/agents/openai.yaml"
}

# edit <fichier> <filtre jq> : réécrit un manifeste JSON.
edit() { jq "$2" "$1" > tmp.json && mv tmp.json "$1"; }

check() { run bash "$SCRIPT"; }

@test "a plugin whose manifests agree passes with code 0 and prints nothing" {
  check
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "manifests with different names fail, naming the Codex manifest" {
  edit .codex-plugin/plugin.json '.name = "other"'
  check
  [ "$status" -eq 1 ]
  [ "$output" = ".codex-plugin/plugin.json: name differs from .claude-plugin/plugin.json" ]
}

@test "manifests with different descriptions fail, naming the Codex manifest" {
  edit .codex-plugin/plugin.json '.description = "Other."'
  check
  [ "$status" -eq 1 ]
  [ "$output" = ".codex-plugin/plugin.json: description differs from .claude-plugin/plugin.json" ]
}

@test "a skill folder the Claude manifest does not declare fails, naming the manifest" {
  skill gamma false
  check
  [ "$status" -eq 1 ]
  [ "$output" = ".claude-plugin/plugin.json: skills/gamma is not declared" ]
}

@test "a declared skill whose folder does not exist fails, naming the manifest" {
  edit .claude-plugin/plugin.json '.skills += ["./skills/delta"]'
  check
  [ "$status" -eq 1 ]
  [ "$output" = ".claude-plugin/plugin.json: ./skills/delta does not exist" ]
}

@test "a skill without its agents/openai.yaml fails, naming the missing file" {
  rm skills/alpha/agents/openai.yaml
  check
  [ "$status" -eq 1 ]
  [ "$output" = "skills/alpha/agents/openai.yaml: missing" ]
}

@test "an openai.yaml without display_name fails, naming it" {
  sed -i '/display_name/d' skills/alpha/agents/openai.yaml
  check
  [ "$status" -eq 1 ]
  [ "$output" = "skills/alpha/agents/openai.yaml: no interface.display_name" ]
}

@test "an openai.yaml without short_description fails, naming it" {
  sed -i '/short_description/d' skills/alpha/agents/openai.yaml
  check
  [ "$status" -eq 1 ]
  [ "$output" = "skills/alpha/agents/openai.yaml: no interface.short_description" ]
}

@test "a skill reserved under Claude Code only fails, naming its openai.yaml" {
  sed -i '/policy/d; /allow_implicit_invocation/d' skills/beta/agents/openai.yaml
  check
  [ "$status" -eq 1 ]
  [ "$output" = "skills/beta/agents/openai.yaml: allow_implicit_invocation: false must go with disable-model-invocation: true in skills/beta/SKILL.md" ]
}

@test "a skill reserved under Codex only fails, naming its openai.yaml" {
  printf 'policy:\n  allow_implicit_invocation: false\n' >> skills/alpha/agents/openai.yaml
  check
  [ "$status" -eq 1 ]
  [ "$output" = "skills/alpha/agents/openai.yaml: allow_implicit_invocation: false must go with disable-model-invocation: true in skills/alpha/SKILL.md" ]
}

@test "disable-model-invocation outside the frontmatter does not reserve the skill" {
  printf 'disable-model-invocation: true\n' >> skills/alpha/SKILL.md
  check
  [ "$status" -eq 0 ]
}

@test "a Codex marketplace that does not name the plugin fails, naming the marketplace" {
  edit .agents/plugins/marketplace.json '.plugins[0].name = "other"'
  check
  [ "$status" -eq 1 ]
  [ "$output" = ".agents/plugins/marketplace.json: no plugin named demo" ]
}

@test "a Codex marketplace pointing at another repository fails, naming the marketplace" {
  edit .agents/plugins/marketplace.json '.plugins[0].source.url = "https://github.com/someone/fork.git"'
  check
  [ "$status" -eq 1 ]
  [ "$output" = ".agents/plugins/marketplace.json: demo does not point at the repository of .claude-plugin/plugin.json" ]
}

@test "a key under another block of openai.yaml does not count" {
  printf 'interface:\n  display_name: "alpha"\npolicy:\n  short_description: "Skill alpha"\n' > skills/alpha/agents/openai.yaml
  printf 'interface:\n  display_name: "beta"\n  short_description: "Skill beta"\n  allow_implicit_invocation: false\n' > skills/beta/agents/openai.yaml
  check
  [ "$status" -eq 1 ]
  [ "$output" = "$(printf '%s\n' 'skills/alpha/agents/openai.yaml: no interface.short_description' 'skills/beta/agents/openai.yaml: allow_implicit_invocation: false must go with disable-model-invocation: true in skills/beta/SKILL.md')" ]
}
