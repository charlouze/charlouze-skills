#!/usr/bin/env bats
# Tests du script de la reprise. Chaque test prépare dans son dossier temporaire
# un monde JSON que sert un `gh` simulé, placé en tête du PATH, qui garde ce
# qu'on lui poste : ni GitHub, ni réseau, ni modèle.
#
#   bats skills/rework-pr/scripts/rework-pr.bats

bats_require_minimum_version 1.5.0

source "$BATS_TEST_DIRNAME/../../../scripts/fake-gh/helpers.bash"

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/rework-pr.sh"
  fake_gh_setup
}

# Une PR ouverte par l'agent, sans revue ni échange. `gh pr view` donne le
# login d'une app préfixé de `app/`.
pr() { # numéro tête base
  world '.prs += [{
    number: $n, id: ("PR_" + ($n | tostring)), state: "OPEN", isDraft: false,
    title: ("Title of " + $head), url: ("https://github.com/o/r/pull/" + ($n | tostring)),
    author: {login: "app/charlouze-dev-agent"},
    headRefName: $head, baseRefName: $base, reviewDecision: "", latestReviews: [],
    threads: [], reviews: [], comments: []
  }]' --argjson n "$1" --arg head "$2" --arg base "$3"
}

review() { # numéro id auteur corps date [état]
  world '(.prs[] | select(.number == $n) | .reviews) += [{id: $id, author: {login: $who}, body: $body, state: $state, url: ("https://github.com/o/r/pull/" + ($n | tostring) + "#" + $id), submittedAt: $at}]' \
    --argjson n "$1" --arg id "$2" --arg who "$3" --arg body "$4" --arg at "$5" --arg state "${6:-COMMENTED}"
}

comment() { # numéro id auteur corps date
  world '(.prs[] | select(.number == $n) | .comments) += [{id: $id, author: {login: $who}, body: $body, url: ("https://github.com/o/r/pull/" + ($n | tostring) + "#" + $id), createdAt: $at}]' \
    --argjson n "$1" --arg id "$2" --arg who "$3" --arg body "$4" --arg at "$5"
}

# Lance le script par `run` : sa sortie va dans $output, son code dans $status.
rework() { run bash "$SCRIPT" "$@"; }

# Lit la sortie JSON de `pending`.
out() { j -c "$@" <<<"$output"; }

# Les identifiants des éléments en attente.
pending_ids() { out -r '.pending | map(.id) | join(" ")'; }

posted() { j -c "$@" "$FAKE_GH_LOG"; }

@test "pending gives the PR: its number, title, branches, author, draft and approval" {
  pr 1 work main

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq '{"number":1,"title":"Title of work","head":"work","trunk":"main","author":{"login":"charlouze-dev-agent","app":true},"draft":false,"approval":"none","reviewers":[],"pending":[]}' \
    "$(out .)" "pull request"

  set_pr 1 '.author = {login: "alice", is_bot: false}'
  rework pending 1
  assert_eq '{"login":"alice","app":false}' "$(out .author)" "a human author"
}

@test "pending gives the approval, by the review decision or, when empty, by the latest reviews, and no element once approved" {
  local case n approval pending
  for case in "${approval_cases[@]}"; do
    IFS='|' read -r n _ _ approval <<<"$case"
    pr "$n" "work-$n" main
    set_approval_case "$case"
    comment "$n" "C$n" carol "Look" 2026-01-01T00:00:01Z

    rework pending "$n"
    assert_eq 0 "$status" "status of #$n"
    assert_eq "$approval" "$(out -r .approval)" "approval of #$n"
    pending="C$n"
    if [ "$approval" = approved ]; then pending=""; fi
    assert_eq "$pending" "$(pending_ids)" "pending on #$n"
  done
}

@test "a draft gives its pending elements, like any other PR" {
  pr 1 work main
  set_pr 1 '.isDraft = true'
  comment 1 C1 carol "Look" 2026-01-01T00:00:01Z

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq true "$(out .draft)" "draft"
  assert_eq "C1" "$(pending_ids)" "pending"
}

@test "pending reads the one PR it is given, whatever is under or above it" {
  pr 1 below main
  pr 2 work below
  pr 3 above work
  pr 4 beside work
  for n in 1 2 3 4; do comment "$n" "C$n" carol "Look" 2026-01-01T00:00:01Z; done

  rework pending 2
  assert_eq 0 "$status" "status"
  assert_eq '[2,"below"]' "$(out '[.number, .trunk]')" "pull request"
  assert_eq "C2" "$(pending_ids)" "pending"
}

@test "pending gives the past reviewers, the PR's author left out, whatever the form of their login" {
  pr 1 work main
  latest_review 1 alice CHANGES_REQUESTED
  latest_review 1 bob COMMENTED
  latest_review 1 charlouze-dev-agent COMMENTED
  latest_review 1 'charlouze-dev-agent[bot]' COMMENTED

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq '["alice","bob"]' "$(out .reviewers)" "reviewers of an app's PR"

  set_pr 1 '.author = {login: "alice"}'
  rework pending 1
  assert_eq '["bob","charlouze-dev-agent","charlouze-dev-agent[bot]"]' "$(out .reviewers)" "reviewers of a human's PR"
}

@test "an unresolved thread whose last message comes from a human is pending, with all its messages" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this" "charlouze-dev-agent:🤖 Done" "alice:Not quite"

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq '[{"kind":"thread","id":"T1","url":"https://github.com/o/r/pull/1#discussion_T1_1","path":"a.txt","line":7,"messages":[{"author":"alice","body":"Rename this"},{"author":"charlouze-dev-agent","body":"🤖 Done"},{"author":"alice","body":"Not quite"}]}]' \
    "$(out '.pending')" "pending"
}

@test "a thread whose last message starts with the mark is not pending, whoever posted it, nor a resolved thread" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this" "charlouze-dev-agent:🤖 Done"
  thread 1 T2 false "alice:Rename that" "alice:🤖 Done"
  thread 1 T3 true "alice:And this"
  thread 1 T4 false "alice:Why?"
  # Le login de l'agent ne compte pas : seule la marque fait son message.
  thread 1 T5 false "alice:Rename those" "charlouze-dev-agent:Done"
  thread 1 T6 false "alice:Rename these" "alice:Done 🤖"

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq "T4 T5 T6" "$(pending_ids)" "pending"
}

@test "a review body or a PR comment is pending until a PR comment of the agent's answers it, by its link" {
  pr 1 work main
  review 1 R1 alice "Overall, split this" 2026-01-01T00:00:01Z
  comment 1 C1 bob "And the README?" 2026-01-01T00:00:02Z
  comment 1 C10 bob "And the docs?" 2026-01-01T00:00:03Z
  comment 1 A1 charlouze-dev-agent $'🤖 https://github.com/o/r/pull/1#R1\n\n> Overall, split this\n\nSplit.' 2026-01-01T00:00:04Z
  # Une réponse à C10 ne répond pas à C1, dont le lien commence le sien.
  comment 1 A2 charlouze-dev-agent $'🤖 https://github.com/o/r/pull/1#C10\n\n> And the docs?\n\nUpdated.' 2026-01-01T00:00:05Z
  # Un commentaire de l'agent qui ne répond à aucun élément ne répond à rien.
  comment 1 A3 charlouze-dev-agent "🤖 Corrected for #3 by abc123." 2026-01-01T00:00:06Z
  review 1 R2 alice "One more thing" 2026-01-01T00:00:07Z CHANGES_REQUESTED
  # Un lien sans la marque n'est pas une réponse de l'agent.
  comment 1 C2 bob $'https://github.com/o/r/pull/1#R2\n\nSame here' 2026-01-01T00:00:08Z
  review 1 R3 alice "" 2026-01-01T00:00:09Z
  review 1 R4 alice "  " 2026-01-01T00:00:10Z APPROVED
  # Une revue en cours, que seul son auteur voit, n'a pas été postée.
  review 1 R6 alice "Not submitted yet" 2026-01-01T00:00:11Z PENDING

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq "R2 C1 C2" "$(pending_ids)" "pending"
  assert_eq '[{"kind":"review","id":"R2","url":"https://github.com/o/r/pull/1#R2","messages":[{"author":"alice","body":"One more thing"}]},{"kind":"comment","id":"C1","url":"https://github.com/o/r/pull/1#C1","messages":[{"author":"bob","body":"And the README?"}]}]' \
    "$(out '.pending[0:2]')" "elements"
}

@test "a review body or a PR comment that starts with the mark is the agent's, whoever posted it" {
  pr 1 work main
  comment 1 C1 alice "🤖 Done" 2026-01-01T00:00:01Z
  review 1 R1 charlouze-dev-agent "🤖 Points of attention" 2026-01-01T00:00:02Z
  review 1 R2 charlouze-dev-agent "Points of attention" 2026-01-01T00:00:03Z
  comment 1 C2 bob "Thanks 🤖" 2026-01-01T00:00:04Z

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq "R2 C2" "$(pending_ids)" "pending"
}

@test "everything is read across pages: threads, their messages, review bodies and PR comments" {
  export FAKE_GH_PAGE_SIZE=2
  pr 1 work main
  thread 1 T1 false "alice:One"
  thread 1 T2 false "alice:Two"
  thread 1 T3 false "alice:Three" "bob:Indeed" "alice:Four"
  # Le dernier message, sur la seconde page du fil, vient de l'agent.
  thread 1 T4 false "alice:Five" "bob:Indeed" "charlouze-dev-agent:🤖 Done"
  review 1 R1 alice "First" 2026-01-01T00:00:01Z
  review 1 R2 alice "Second" 2026-01-01T00:00:02Z
  review 1 R3 alice "Third" 2026-01-01T00:00:03Z
  comment 1 C1 bob "First" 2026-01-01T00:00:01Z
  comment 1 C2 bob "Second" 2026-01-01T00:00:02Z
  comment 1 C3 bob "Third" 2026-01-01T00:00:03Z

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq "T1 T2 T3 R1 R2 R3 C1 C2 C3" "$(pending_ids)" "pending"
  assert_eq '["Three","Indeed","Four"]' "$(out '.pending[2].messages | map(.body)')" "messages of T3"
}

@test "an outdated thread gives its original line" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this"
  world '(.prs[].threads[] | select(.id == "T1")) |= (.line = null | .originalLine = 4)'

  rework pending 1
  assert_eq 0 "$status" "status"
  assert_eq '["a.txt",4]' "$(out '.pending[0] | [.path, .line]')" "path and line"
}

@test "reply answers a thread in the thread, starting with the mark" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this"

  rework reply T1 "Renamed, in a fixup! of abc123."
  assert_eq 0 "$status" "status"
  assert_eq '[{"on":"thread","id":"T1","body":"🤖 Renamed, in a fixup! of abc123."}]' "$(posted -s .)" "posted"
}

@test "reply answers a review body or a PR comment by a PR comment that quotes it, starting with the mark" {
  pr 1 work main
  review 1 R1 alice $'Split this.\nAnd test it.' 2026-01-01T00:00:01Z
  comment 1 C1 bob "And the README?" 2026-01-01T00:00:02Z

  rework reply R1 "Split, in two commits."
  assert_eq 0 "$status" "status of the review's reply"
  rework reply C1 "Updated."
  assert_eq 0 "$status" "status of the comment's reply"

  assert_eq "$(printf '%s\n' \
    '{"on":"pr","id":"PR_1","body":"🤖 https://github.com/o/r/pull/1#R1\n\n> Split this.\n> And test it.\n\nSplit, in two commits."}' \
    '{"on":"pr","id":"PR_1","body":"🤖 https://github.com/o/r/pull/1#C1\n\n> And the README?\n\nUpdated."}')" \
    "$(posted .)" "posted"
}

@test "reply given the two commits around a change ends on the line that links their comparison" {
  local before=1111111111111111111111111111111111111111 after=abcdefabcdefabcdefabcdefabcdefabcdefabcd
  local line="🔀 [$before..$after](https://github.com/o/r/compare/$before..$after)"
  pr 1 work main
  thread 1 T1 false "alice:Rename this"
  comment 1 C1 bob "And the README?" 2026-01-01T00:00:02Z

  rework reply T1 "Renamed." "$before" "$after"
  assert_eq 0 "$status" "status of the thread's reply"
  assert_eq "🤖 Renamed.

$line" "$(posted -r .body)" "posted in the thread"

  : >"$FAKE_GH_LOG"
  rework reply C1 "Updated." "$before" "$after"
  assert_eq 0 "$status" "status of the comment's reply"
  assert_eq "🤖 https://github.com/o/r/pull/1#C1

> And the README?

Updated.

$line" "$(posted -r .body)" "posted on the PR"
}

@test "an element answered by reply is no longer pending, under any identity, and the others still are" {
  for user in charlouze-dev-agent alice; do
    echo '{"prs": []}' >"$FAKE_GH_WORLD"
    : >"$FAKE_GH_LOG"
    export FAKE_GH_USER=$user
    pr 1 work main
    thread 1 T1 false "alice:Rename this"
    review 1 R1 alice "Split this" 2026-01-01T00:00:01Z
    comment 1 C1 alice "And the README?" 2026-01-01T00:00:02Z
    comment 1 C2 alice "And the docs?" 2026-01-01T00:00:03Z

    # Une reprise arrêtée après deux réponses : les autres restent en attente.
    rework reply T1 "Renamed."
    assert_eq 0 "$status" "status of the thread's reply as $user"
    rework reply C1 "Updated."
    assert_eq 0 "$status" "status of the comment's reply as $user"

    rework pending 1
    assert_eq 0 "$status" "status of pending as $user"
    assert_eq "R1 C2" "$(pending_ids)" "pending as $user"
  done
}

@test "reply takes a body that starts with dashes" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this"

  rework reply T1 "--- a rule, then text"
  assert_eq 0 "$status" "status of a body that starts with dashes"
  rework reply T1 "--login"
  assert_eq 0 "$status" "status of a body that looks like an option"
  assert_eq '["🤖 --- a rule, then text","🤖 --login"]' "$(posted -s 'map(.body)')" "posted"
}

@test "reply to an id that is no element fails with code 2, posting nothing" {
  pr 1 work main

  rework reply PR_1 "Renamed."
  assert_eq 2 "$status" "status"
  assert_eq "" "$(posted .)" "posted"
}

@test "a failure of gh fails with code 1, whatever gh's own code, and gives no partial output" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this"

  # Chaque lecture échoue tour à tour : la PR, puis ses échanges.
  for reading in "pr view" PrThreads PrReviews PrComments; do
    export FAKE_GH_FAIL=$reading FAKE_GH_FAIL_CODE=4
    run --separate-stderr bash "$SCRIPT" pending 1
    assert_eq 1 "$status" "status with $reading failing"
    assert_eq "" "$output" "output with $reading failing"
    [[ "$stderr" == *"simulated failure"* ]] || { echo "not a failure of gh: $stderr"; return 1; }
  done

  export FAKE_GH_FAIL=ReplyInThread FAKE_GH_FAIL_CODE=2
  rework reply T1 "Renamed."
  assert_eq 1 "$status" "status of reply"
  [[ "$output" == *"simulated failure"* ]] || { echo "not a failure of gh: $output"; return 1; }
  assert_eq "" "$(posted .)" "posted"
}

@test "a wrong usage fails with code 2" {
  local sha=1111111111111111111111111111111111111111
  pr 1 work main
  thread 1 T1 false "alice:Rename this"
  for usage in "" "merge 1" "pending" "pending one" "pending 1 2" "pending --login 1" "pending --verbose 1" \
    "reply T1" "reply T1 ''" "reply T1 body $sha" "reply T1 body $sha $sha extra" \
    "reply T1 body ${sha:0:7} $sha" "reply T1 body $sha main" "comment 1 body"; do
    eval "rework $usage"
    assert_eq 2 "$status" "status of \"$usage\""
  done
  assert_eq "" "$(posted .)" "posted"
}
