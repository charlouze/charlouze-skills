# Les aides communes des tests qui préparent un monde JSON pour le `gh` simulé :
# `scripts/stack.bats`, `scripts/pull-request.bats`,
# `skills/rework-pr/scripts/rework-pr.bats`,
# `skills/guided-review/scripts/guided-review.bats` et
# `skills/setup-charlouze-skills/scripts/classify-instructions.bats`, qui les
# chargent par `source`.

# Place le `gh` simulé en tête du PATH, avec un monde vide, rien de posté et
# aucun jeton vu.
fake_gh_setup() {
  export FAKE_GH_WORLD="$BATS_TEST_TMPDIR/world.json"
  export FAKE_GH_LOG="$BATS_TEST_TMPDIR/posted.jsonl"
  # Le dossier du gh simulé, sous la forme que lit le PATH : sous Windows, le
  # dossier du test peut s'écrire `C:/…`, dont le `:` couperait le PATH.
  local fake
  fake=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
  export PATH="$fake:$PATH"
  # Aucun test ne doit atteindre le vrai gh, ni GitHub.
  if [ "$(command -v gh)" != "$fake/gh" ]; then
    echo "the fake gh is not first on PATH" >&2
    return 1
  fi
  export FAKE_GH_TOKENS="$BATS_TEST_TMPDIR/tokens"
  unset FAKE_GH_USER FAKE_GH_USER_TYPE FAKE_GH_PAGE_SIZE FAKE_GH_FAIL FAKE_GH_FAIL_CODE FAKE_GH_GIT
  echo '{"prs": []}' >"$FAKE_GH_WORLD"
  : >"$FAKE_GH_LOG"
  : >"$FAKE_GH_TOKENS"
}

# jq natif sous Windows écrit ses fins de ligne en CRLF.
j() { jq "$@" | tr -d '\r'; }

assert_eq() { # attendu obtenu message
  if [ "$1" != "$2" ]; then
    echo "$3: expected \"$1\", got \"$2\""
    return 1
  fi
}

world() { # filtre jq, arguments jq…
  local filter=$1 next
  shift
  next=$(j "$@" "$filter" "$FAKE_GH_WORLD")
  printf '%s\n' "$next" >"$FAKE_GH_WORLD"
}

set_pr() { world "(.prs[] | select(.number == $1)) |= ($2)"; } # numéro mise-à-jour

# La dernière revue d'un relecteur sur une PR.
latest_review() { # numéro auteur état
  world '(.prs[] | select(.number == $n) | .latestReviews) += [{author: {login: $who}, state: $state}]' \
    --argjson n "$1" --arg who "$2" --arg state "$3"
}

# Un fil de revue sur a.txt, ligne 7 ; ses messages sont donnés « auteur:corps ».
thread() { # numéro id résolu message…
  local n=$1 id=$2 resolved=$3 message i=0
  shift 3
  world '(.prs[] | select(.number == $n) | .threads) += [{id: $id, isResolved: $resolved, path: "a.txt", line: 7, originalLine: 7, comments: []}]' \
    --argjson n "$n" --arg id "$id" --argjson resolved "$resolved"
  for message in "$@"; do
    i=$((i + 1))
    world '(.prs[].threads[] | select(.id == $id) | .comments) += [{author: {login: $who}, body: $body, url: ("https://github.com/o/r/pull/" + $n + "#discussion_" + $id + "_" + $i), createdAt: ("2026-01-01T00:00:0" + $i + "Z")}]' \
      --arg n "$n" --arg id "$id" --arg i "$i" --arg who "${message%%:*}" --arg body "${message#*:}"
  done
}

# Chaque cas de la règle d'approbation que porte `scripts/pull-request.sh` : PR,
# décision de revue, dernières revues, approbation attendue. Les tests de chaque
# script qui rend l'approbation les passent tous, par lui.
approval_cases=(
  "1|APPROVED||approved"
  "2|CHANGES_REQUESTED||changes requested"
  "3|REVIEW_REQUIRED||none"
  "4||alice:APPROVED|approved"
  "5||alice:APPROVED bob:CHANGES_REQUESTED|changes requested"
  "6||alice:COMMENTED|none"
  "7|REVIEW_REQUIRED|alice:APPROVED|none"
  "8|||none"
)

# Donne à la PR d'un cas, déjà dans le monde, sa décision et ses dernières revues.
set_approval_case() { # cas
  local n decision reviews review
  IFS='|' read -r n decision reviews _ <<<"$1"
  set_pr "$n" ".reviewDecision = \"$decision\""
  for review in $reviews; do latest_review "$n" "${review%%:*}" "${review#*:}"; done
}
