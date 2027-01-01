#!/usr/bin/env bats
# Tests du script de la revue guidée. Chaque test prépare dans son dossier
# temporaire un monde JSON que sert un `gh` simulé, placé en tête du PATH, qui
# garde ce qu'on lui poste : ni GitHub, ni réseau, ni modèle.
#
#   bats skills/guided-review/scripts/guided-review.bats

bats_require_minimum_version 1.5.0

source "$BATS_TEST_DIRNAME/../../../scripts/fake-gh/helpers.bash"

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/guided-review.sh"
  HEAD_COMMIT=1111111111111111111111111111111111111111
  fake_gh_setup
}

# Une PR ouverte par l'agent, sans revue ni échange. `gh pr view` donne le
# login d'une app préfixé de `app/`.
pr() { # numéro tête base
  world '.prs += [{
    number: $n, id: ("PR_" + ($n | tostring)), state: "OPEN", isDraft: false,
    title: ("Title of " + $head), author: {login: "app/charlouze-dev-agent"},
    headRefName: $head, baseRefName: $base, headRefOid: $commit, reviewDecision: "", latestReviews: [],
    body: "", threads: [], reviews: [], comments: []
  }]' --argjson n "$1" --arg head "$2" --arg base "$3" --arg commit "$HEAD_COMMIT"
}

# Lance le script par `run` : sa sortie va dans $output, son code dans $status.
guided() { run bash "$SCRIPT" "$@"; }

out() { j -c "$@" <<<"$output"; }

posted() { j -c "$@" "$FAKE_GH_LOG"; }

# Les identifiants des fils à juger.
note_ids() { out -r '.notes | map(.id) | join(" ")'; }

@test "notes gives the PR: its number, title, branches, author, draft and approval, and where its points live" {
  pr 1 work main

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '{"number":1,"title":"Title of work","head":"work","trunk":"main","author":{"login":"charlouze-dev-agent","app":true},"draft":false,"approval":"none","source":"threads","notes":[]}' \
    "$(out .)" "pull request"
}

@test "notes gives the approval, by the review decision or, when empty, by the latest reviews, and skips no PR" {
  local case n approval
  for case in "${approval_cases[@]}"; do
    IFS='|' read -r n _ _ approval <<<"$case"
    pr "$n" "work-$n" main
    set_approval_case "$case"
    thread "$n" "T$n" false "charlouze-dev-agent:🤖 1/1 A point"

    guided notes "$n"
    assert_eq 0 "$status" "status of #$n"
    assert_eq "$approval" "$(out -r .approval)" "approval of #$n"
    assert_eq "T$n" "$(note_ids)" "notes of #$n"
  done
}

@test "notes says a PR is a draft, and still gives its approval and its points" {
  pr 1 work main
  set_pr 1 '.isDraft = true | .reviewDecision = "APPROVED"'
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 A point"

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '[true,"approved",["T1"]]' "$(out '[.draft, .approval, [.notes[].id]]')" "draft"
}

@test "notes reads the one PR it is given, whatever is under or above it" {
  pr 1 below main
  pr 2 work below
  pr 3 above work
  pr 4 beside work
  for n in 1 2 3 4; do thread "$n" "T$n" false "charlouze-dev-agent:🤖 1/1 A point"; done

  guided notes 2
  assert_eq 0 "$status" "status"
  assert_eq '[2,"below"]' "$(out '[.number, .trunk]')" "pull request"
  assert_eq "T2" "$(note_ids)" "notes"
}

@test "a failure of gh fails notes with code 1, whatever gh's own code, with nothing on its output" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 A point"

  # La PR, ses fils et son corps, tour à tour.
  for reading in isDraft graphql "--json body"; do
    export FAKE_GH_FAIL=$reading FAKE_GH_FAIL_CODE=5
    run --separate-stderr bash "$SCRIPT" notes 1
    assert_eq 1 "$status" "status with $reading failing"
    assert_eq "" "$output" "output with $reading failing"
  done
}

@test "an answer gives the two commits of its 🔀 line, and none without the line" {
  local a=1111111111111111111111111111111111111111 b=2222222222222222222222222222222222222222 c=3333333333333333333333333333333333333333
  local first="🔀 [$a..$b](https://github.com/o/r/compare/$a..$b)" second="🔀 [$b..$c](https://github.com/o/r/compare/$b..$c)"
  pr 1 work main
  thread 1 T1 false "alice:Rename this" "charlouze-dev-agent:🤖 Renamed."$'\n\n'"$first"
  thread 1 T2 false "alice:Why?" "charlouze-dev-agent:🤖 Because."
  # Seule la dernière réponse compte : la reprise d'avant a déjà été relue.
  thread 1 T3 false "alice:Rename this" "charlouze-dev-agent:🤖 Renamed."$'\n\n'"$first" "alice:Again" "charlouze-dev-agent:🤖 Again."$'\n\n'"$second"
  thread 1 T4 false "alice:Rename this" "charlouze-dev-agent:🤖 Renamed."$'\n\n'"$first" "alice:Sure?" "charlouze-dev-agent:🤖 Yes."

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq "[[\"T1\",\"$a\",\"$b\"],[\"T2\",null,null],[\"T3\",\"$b\",\"$c\"],[\"T4\",null,null]]" \
    "$(out '[.notes[] | [.id, .before, .after]]')" "commits"
  assert_eq '[true,false,true,false]' "$(out '[.notes[] | has("before")]')" "before absent without the line"
}

@test "a point the human replied to and a rework answered is an answer, without rank nor tickets" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/2 #12 Fragile parsing" "alice:Parse it with jq." "charlouze-dev-agent:🤖 Done."
  thread 1 T2 false "charlouze-dev-agent:🤖 2/2 #12 Odd name" "charlouze-dev-agent:🤖 More on it."

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '[["note","T2",2,[12]],["answer","T1",null,null]]' "$(out '[.notes[] | [.kind, .id, .rank, .tickets]]')" "notes"
}

@test "gh never sees GH_TOKEN nor GITHUB_TOKEN, even set at launch" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 A point"
  echo '{"event": "COMMENT", "body": "Seen.", "resolve": ["T1"]}' >"$BATS_TEST_TMPDIR/submission.json"

  GH_TOKEN=agent-token GITHUB_TOKEN=agent-token guided notes 1
  assert_eq 0 "$status" "status of notes"
  GH_TOKEN=agent-token GITHUB_TOKEN=agent-token guided submit 1 "$BATS_TEST_TMPDIR/submission.json"
  assert_eq 0 "$status" "status of submit"
  assert_eq "" "$(cat "$FAKE_GH_TOKENS")" "tokens seen by gh"
}

@test "an identity that is not a user fails with code 4, posting nothing" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 A point"
  echo '{"event": "COMMENT", "body": "Seen.", "resolve": ["T1"]}' >"$BATS_TEST_TMPDIR/submission.json"

  export FAKE_GH_USER_TYPE=Bot
  guided notes 1
  assert_eq 4 "$status" "status of notes as an app"
  [[ "$output" != *notes* ]] || { echo "PR given: $output"; return 1; }
  guided submit 1 "$BATS_TEST_TMPDIR/submission.json"
  assert_eq 4 "$status" "status of submit as an app"

  unset FAKE_GH_USER_TYPE
  export FAKE_GH_FAIL="api user"
  guided notes 1
  assert_eq 4 "$status" "status of notes when api user is refused"
  guided submit 1 "$BATS_TEST_TMPDIR/submission.json"
  assert_eq 4 "$status" "status of submit when api user is refused"
  assert_eq "" "$(posted .)" "posted"
}

@test "the threads to judge are the unresolved threads whose last message starts with the mark" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/2 Fragile parsing"
  thread 1 T2 false "alice:Rename this" "charlouze-dev-agent:🤖 Renamed."
  # Un fil où l'humain a répondu en dernier attend la reprise, pas la revue guidée.
  thread 1 T3 false "charlouze-dev-agent:🤖 2/2 Odd name" "alice:Rename it"
  thread 1 T4 true "charlouze-dev-agent:🤖 3/3 Resolved already"
  thread 1 T5 false "alice:Why?"
  # Seule la marque compte, sous quelque identité que le message soit posté.
  thread 1 T6 false "alice:🤖 Point posted under the human's name"

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq "T1 T6 T2" "$(note_ids)" "threads to judge"
  assert_eq '{"kind":"note","id":"T1","url":"https://github.com/o/r/pull/1#discussion_T1_1","path":"a.txt","start":7,"line":7,"rank":1,"messages":[{"author":"charlouze-dev-agent","body":"🤖 1/2 Fragile parsing"}]}' \
    "$(out '.notes[0]')" "a point of attention"
  assert_eq '{"kind":"note","id":"T6","url":"https://github.com/o/r/pull/1#discussion_T6_1","path":"a.txt","start":7,"line":7,"messages":[{"author":"alice","body":"🤖 Point posted under the human'"'"'s name"}]}' \
    "$(out '.notes[1]')" "a point of attention without its rank"
  assert_eq '{"kind":"answer","id":"T2","url":"https://github.com/o/r/pull/1#discussion_T2_1","path":"a.txt","start":7,"line":7,"messages":[{"author":"alice","body":"Rename this"},{"author":"charlouze-dev-agent","body":"🤖 Renamed."}]}' \
    "$(out '.notes[2]')" "an answer of a rework"
}

@test "the points of attention come by rank, those without one after, then the answers" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this" "charlouze-dev-agent:🤖 Renamed."
  thread 1 T2 false "charlouze-dev-agent:🤖 3/12 Third"
  thread 1 T3 false "charlouze-dev-agent:🤖 Unranked"
  thread 1 T4 false "charlouze-dev-agent:🤖 12/12 Twelfth"
  thread 1 T5 false "charlouze-dev-agent:🤖 1/12 First"

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq "T5 T2 T4 T3 T1" "$(note_ids)" "order"
}

@test "a PR opened by the human holds its points of attention in its body, and gives only the answers" {
  pr 1 work main
  set_pr 1 '.author = {login: "alice"}'
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 A point"
  thread 1 T2 false "alice:Rename this" "alice:🤖 Renamed."

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '"body"' "$(out '.source')" "source"
  assert_eq "T2" "$(note_ids)" "threads to judge"
}

@test "an outdated thread gives its original line" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 A point"
  world '(.prs[].threads[] | select(.id == "T1")) |= (.line = null | .originalLine = 4)'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '["a.txt",4]' "$(out '.notes[0] | [.path, .line]')" "path and line"
}

@test "a thread gives the first line of its range, its line alone when it has one line" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/3 Many lines"
  world '(.prs[].threads[] | select(.id == "T1")) |= (.startLine = 3)'
  thread 1 T2 false "charlouze-dev-agent:🤖 2/3 One line"
  # Un fil périmé garde sa première ligne d'origine.
  thread 1 T3 false "charlouze-dev-agent:🤖 3/3 Outdated"
  world '(.prs[].threads[] | select(.id == "T3")) |= (.line = null | .originalLine = 9 | .originalStartLine = 5)'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '[[3,7],[7,7],[5,9]]' "$(out '[.notes[] | [.start, .line]]')" "start and line"
}

@test "an up-to-date thread never takes its first line from its original range" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 Now on one line"
  world '(.prs[].threads[] | select(.id == "T1")) |= (.originalStartLine = 12 | .originalLine = 15)'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '[7,7]' "$(out '.notes[0] | [.start, .line]')" "start and line"
}

@test "the points of attention of the body give a free point, or an anchored one with its permalink" {
  pr 1 work main
  set_pr 1 '.author = {login: "alice"}'
  set_pr 1 '.body = "## Points d'"'"'attention\r\n\r\n- 🤖 2/3 [src/a.txt:4-6](https://github.com/o/r/blob/abc/src/a.txt#L4-L6) Fragile parsing\r\n- 🤖 1/3 Do not merge without #12\r\n- 🤖 3/3 [b.txt:8](https://github.com/o/r/blob/abc/b.txt#L8) One line\r\n\r\n## Vérifications manuelles\r\n\r\n- [ ] Run it"'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '{"kind":"free","rank":1,"text":"Do not merge without #12"}' "$(out '.notes[0]')" "a free point"
  assert_eq '{"kind":"note","url":"https://github.com/o/r/blob/abc/src/a.txt#L4-L6","path":"src/a.txt","start":4,"line":6,"rank":2,"text":"Fragile parsing"}' \
    "$(out '.notes[1]')" "an anchored point written in the body"
  assert_eq '["b.txt",8,8]' "$(out '.notes[2] | [.path, .start, .line]')" "an anchored point on one line"
  assert_eq 3 "$(out '.notes | length')" "points"
}

@test "a point of the body without its rank comes after the ranked ones" {
  pr 1 work main
  set_pr 1 '.body = "- 🤖 Do not merge without #12\n- 🤖 [a.txt:7](https://github.com/o/r/blob/abc/a.txt#L7) Fragile parsing\n- 🤖 1/1 Odd name\n- Not a point\n- About 🤖 1/1"'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '[{"kind":"free","rank":1,"text":"Odd name"},{"kind":"free","text":"Do not merge without #12"},{"kind":"note","url":"https://github.com/o/r/blob/abc/a.txt#L7","path":"a.txt","start":7,"line":7,"text":"Fragile parsing"}]' \
    "$(out '.notes')" "points"
}

@test "a point of the body is read from any list line, numbered, starred or indented" {
  pr 1 work main
  set_pr 1 '.body = "1. 🤖 1/4 Numbered\n2. 🤖 2/4 [a.txt:4-6](https://github.com/o/r/blob/abc/a.txt#L4-L6) Numbered and anchored\n\n* 🤖 3/4 Starred\n  - 🤖 4/4 Indented"'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '[[1,"Numbered"],[2,"Numbered and anchored"],[3,"Starred"],[4,"Indented"]]' \
    "$(out '[.notes[] | [.rank, .text]]')" "points"
}

@test "an unchecked box that submit can check gives its check, taken as it stands; a checked one is left out" {
  pr 1 work main
  set_pr 1 '.body = "- [ ] 🤖 2/5 [a.txt:4-6](https://github.com/o/r/blob/abc/a.txt#L4-L6) Fragile parsing\r\n- [ ] 🤖 1/5 Do not merge without #12\r\n- [x] 🤖 3/5 Accepted\r\n* [X] 🤖 Accepted too\r\n- 🤖 4/5 No box\r\n  - [ ] 🤖 5/5 Indented box\r\n- [ ] Run it"'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '{"kind":"free","rank":1,"text":"Do not merge without #12","check":"🤖 1/5 Do not merge without #12"}' \
    "$(out '.notes[0]')" "a free point"
  assert_eq '{"kind":"note","url":"https://github.com/o/r/blob/abc/a.txt#L4-L6","path":"a.txt","start":4,"line":6,"rank":2,"text":"Fragile parsing","check":"🤖 2/5 [a.txt:4-6](https://github.com/o/r/blob/abc/a.txt#L4-L6) Fragile parsing"}' \
    "$(out '.notes[1]')" "an anchored point"
  # `submit` ne coche que `- [ ] ` en début de ligne : une autre case ne donne pas `check`.
  assert_eq '[["No box",false],["Indented box",false]]' \
    "$(out '[.notes[2:][] | [.text, has("check")]]')" "points without a box to check"

  # `check` se donne tel quel à `submit`, et le point accepté ne revient pas.
  out '{event: "COMMENT", body: "Fine.", checks: [.notes[].check // empty]}' >"$BATS_TEST_TMPDIR/submission.json"
  guided submit 1 "$BATS_TEST_TMPDIR/submission.json"
  assert_eq 0 "$status" "status of submit"
  guided notes 1
  assert_eq '["No box","Indented box"]' "$(out '[.notes[].text]')" "points left"
}

@test "a thread's point gives the tickets its form names after its rank, never one its text cites" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/6 #12 Fragile parsing"
  thread 1 T2 false $'charlouze-dev-agent:🤖 2/6 #12 #14 Shared table\n\n#15 reads it too.'
  thread 1 T3 false "charlouze-dev-agent:🤖 3/6 Odd name, as #12 has it"
  thread 1 T4 false "charlouze-dev-agent:🤖 4/6 #12 Do not merge without #14 #15"
  # Une ligne suivante n'est plus la forme du point, même quand elle s'ouvre sur un ticket.
  thread 1 T6 false $'charlouze-dev-agent:🤖 5/6 #12\r\n\r\n#15 reads it too.'
  thread 1 T7 false $'charlouze-dev-agent:🤖 6/6\n#15 reads it too.'
  # Une réponse n'est pas un point : elle n'a pas de tickets.
  thread 1 T5 false "alice:Rename this" "charlouze-dev-agent:🤖 1/1 #12 Renamed."

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '[["T1",1,[12]],["T2",2,[12,14]],["T3",3,null],["T4",4,[12]],["T6",5,[12]],["T7",6,null],["T5",null,null]]' \
    "$(out '[.notes[] | [.id, .rank, .tickets]]')" "tickets"
  assert_eq '"🤖 1/6 #12 Fragile parsing"' "$(out '.notes[0].messages[0].body')" "message"
}

@test "a point of the body gives its tickets, free or anchored, and keeps the exact text of its box" {
  pr 1 work main
  set_pr 1 '.body = "- [ ] 🤖 1/6 #12 Do not merge without #15\r\n- [ ] 🤖 2/6 #12 #14 [a.txt:4-6](https://github.com/o/r/blob/abc/a.txt#L4-L6) Shared table, see #15\r\n- [ ] 🤖 3/6 #14 [b.txt:8](https://github.com/o/r/blob/abc/b.txt#L8) One line\r\n- [ ] 🤖 4/6 [a.txt:7](https://github.com/o/r/blob/abc/a.txt#L7) No ticket, unlike #12\r\n- [ ] 🤖 5/6 No ticket either, #12\r\n- [ ] 🤖 6/6 #12 #14 Two tickets\r\n- 🤖 #12 No rank"'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '{"kind":"free","rank":1,"tickets":[12],"text":"Do not merge without #15","check":"🤖 1/6 #12 Do not merge without #15"}' \
    "$(out '.notes[0]')" "a free point"
  assert_eq '{"kind":"note","url":"https://github.com/o/r/blob/abc/a.txt#L4-L6","path":"a.txt","start":4,"line":6,"rank":2,"tickets":[12,14],"text":"Shared table, see #15","check":"🤖 2/6 #12 #14 [a.txt:4-6](https://github.com/o/r/blob/abc/a.txt#L4-L6) Shared table, see #15"}' \
    "$(out '.notes[1]')" "an anchored point"
  assert_eq '[["b.txt",8,8,[14]],["a.txt",7,7,null],[null,null,null,null],[null,null,null,[12,14]],[null,null,null,null]]' \
    "$(out '[.notes[2:][] | [.path, .start, .line, .tickets]]')" "the other points"
  assert_eq '"#12 No rank"' "$(out '.notes[6].text')" "a point without its rank"

  # `check` se donne tel quel à `submit`.
  out '{event: "COMMENT", body: "Fine.", checks: [.notes[].check // empty]}' >"$BATS_TEST_TMPDIR/submission.json"
  guided submit 1 "$BATS_TEST_TMPDIR/submission.json"
  assert_eq 0 "$status" "status of submit"
  guided notes 1
  assert_eq '["#12 No rank"]' "$(out '[.notes[].text]')" "points left"
}

@test "the threads and the points of the body come in one ranking, then the answers" {
  pr 1 work main
  thread 1 T1 false "alice:Rename this" "charlouze-dev-agent:🤖 Renamed."
  thread 1 T2 false "charlouze-dev-agent:🤖 3/4 Third"
  thread 1 T3 false "charlouze-dev-agent:🤖 Unranked"
  thread 1 T4 false "charlouze-dev-agent:🤖 1/4 First"
  # Un point ancré du corps est rendu aussi : s'il redit un fil se juge sur le texte, pas ici.
  set_pr 1 '.body = "## Points d'"'"'attention\n\n- 🤖 4/4 Fourth\n- 🤖 2/4 Second\n- 🤖 3/4 [a.txt:7](https://github.com/o/r/blob/abc/a.txt#L7) Third again"'

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq '["T4","Second","T2","Third again","Fourth","T3","T1"]' \
    "$(out '[.notes[] | .id // .text]')" "order"
}

@test "the threads and their messages are read across pages" {
  export FAKE_GH_PAGE_SIZE=2
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/3 One"
  thread 1 T2 false "charlouze-dev-agent:🤖 2/3 Two"
  # Le dernier message, sur la seconde page du fil, porte la marque.
  thread 1 T3 false "alice:Rename" "bob:Indeed" "charlouze-dev-agent:🤖 Renamed."
  # Le dernier message, sur la seconde page du fil, vient de l'humain.
  thread 1 T4 false "charlouze-dev-agent:🤖 3/3 Three" "charlouze-dev-agent:🤖 More" "alice:No"

  guided notes 1
  assert_eq 0 "$status" "status"
  assert_eq "T1 T2 T3" "$(note_ids)" "threads to judge"
  assert_eq '["Rename","Indeed","🤖 Renamed."]' "$(out '.notes[2].messages | map(.body)')" "messages of T3"
}

# Le fichier de soumission donné en JSON.
submission() { # json
  echo "$1" >"$BATS_TEST_TMPDIR/submission.json"
}

submit() { guided submit "$1" "$BATS_TEST_TMPDIR/submission.json"; }

@test "submit creates the review, replies in its threads within it, then submits it with its event" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/2 Fragile parsing"
  thread 1 T2 false "alice:Rename this" "charlouze-dev-agent:🤖 Renamed."
  submission '{"event": "REQUEST_CHANGES", "body": "Two things to change.",
    "replies": [{"thread": "T1", "body": "Parse it with jq."}, {"thread": "T2", "body": "Not quite, rename it again."}]}'

  submit 1
  assert_eq 0 "$status" "status"
  assert_eq '{"review":"https://github.com/o/r/posted/1","event":"REQUEST_CHANGES","failed":[]}' "$(out .)" "output"
  assert_eq "$(printf '%s\n' \
    '{"on":"review","action":"create","pr":"PR_1","review":"PRR_posted_1"}' \
    '{"on":"thread","id":"T1","review":"PRR_posted_1","body":"Parse it with jq."}' \
    '{"on":"thread","id":"T2","review":"PRR_posted_1","body":"Not quite, rename it again."}' \
    '{"on":"review","action":"submit","review":"PRR_posted_1","event":"REQUEST_CHANGES","body":"Two things to change."}')" \
    "$(posted .)" "posted"
}

@test "submit resolves the threads accepted, after the review" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/2 Fragile parsing"
  thread 1 T2 false "charlouze-dev-agent:🤖 2/2 Odd name"
  submission '{"event": "COMMENT", "body": "Both fine.", "resolve": ["T1", "T2"]}'

  submit 1
  assert_eq 0 "$status" "status"
  assert_eq '["submit","T1","T2"]' "$(posted -s 'map(.action // .id) | .[1:]')" "posted"
  assert_eq '[true,true]' "$(j -c '[.prs[0].threads[].isResolved]' "$FAKE_GH_WORLD")" "resolved"
}

@test "submit checks the boxes named, rulings and checks alike, and changes nothing else of the body" {
  pr 1 work main
  world '.prs[0].body = $body' --arg body $'Intro.\n\n## À trancher\n\n- [ ] Keep the cache\n- [ ] Keep the cache longer\n- [x] Already settled\n\n## Vérifications manuelles\n\n- [ ] Run the wizard\r\n- [ ] Open the page\n'
  submission '{"event": "COMMENT", "body": "Checked.", "checks": ["Keep the cache", "Run the wizard"]}'

  submit 1
  assert_eq 0 "$status" "status"
  # Hors d'une substitution `$(…)`, où le bash de Git pour Windows perd les CR.
  local expected=$'Intro.\n\n## À trancher\n\n- [x] Keep the cache\n- [ ] Keep the cache longer\n- [x] Already settled\n\n## Vérifications manuelles\n\n- [x] Run the wizard\r\n- [ ] Open the page\n'
  assert_eq "$(j -n --arg body "$expected" '$body')" "$(j '.prs[0].body' "$FAKE_GH_WORLD")" "body"
}

@test "submit falls back to COMMENT when the human is the PR's author" {
  for event in APPROVE REQUEST_CHANGES; do
    echo '{"prs": []}' >"$FAKE_GH_WORLD"
    : >"$FAKE_GH_LOG"
    pr 1 work main
    set_pr 1 '.author = {login: "human"}'
    thread 1 T1 false "human:Rename this" "human:🤖 Renamed."
    submission '{"event": "'"$event"'", "body": "Seen."}'

    submit 1
    assert_eq 0 "$status" "status of $event"
    assert_eq '"COMMENT"' "$(out .event)" "event of $event"
    assert_eq '"COMMENT"' "$(posted -s '.[-1].event')" "event submitted for $event"
  done
}

@test "the human who is the PR's author may reply in threads with a COMMENT" {
  pr 1 work main
  set_pr 1 '.author = {login: "human"}'
  thread 1 T1 false "human:Rename this" "human:🤖 Renamed."
  submission '{"event": "COMMENT", "body": "One thing.", "replies": [{"thread": "T1", "body": "Rename it again."}]}'

  submit 1
  assert_eq 0 "$status" "status"
  assert_eq '"Rename it again."' "$(posted -s '.[1].body')" "reply"
}

@test "submit refuses with code 5, posting nothing, each submission the spec forbids" {
  pr 1 work main
  pr 2 other main
  world '.prs[0].body = "- [ ] Keep the cache\n- [x] Already settled"'
  thread 1 T1 false "charlouze-dev-agent:🤖 1/1 A point"
  thread 1 T2 false "alice:Why?"
  thread 1 T3 true "charlouze-dev-agent:🤖 2/2 Resolved"
  thread 2 T4 false "charlouze-dev-agent:🤖 1/1 Another PR's"
  local reply='"replies": [{"thread": "T1", "body": "Change it."}]'

  for refused in \
    '{"event": "COMMENT", "body": "🤖 Seen."}' \
    '{"event": "REQUEST_CHANGES", "body": "Seen.", "replies": [{"thread": "T1", "body": "🤖 Change it."}]}' \
    '{"event": "APPROVE", "body": "Fine.", '"$reply"'}' \
    '{"event": "COMMENT", "body": "Seen.", '"$reply"'}' \
    '{"event": "REQUEST_CHANGES", "body": "Seen.", "replies": [{"thread": "T2", "body": "Change it."}]}' \
    '{"event": "COMMENT", "body": "Seen.", "resolve": ["T3"]}' \
    '{"event": "COMMENT", "body": "Seen.", "resolve": ["T4"]}' \
    '{"event": "COMMENT", "body": "Seen.", "checks": ["Already settled"]}' \
    '{"event": "COMMENT", "body": "Seen.", "checks": ["Keep the"]}' \
    '{"event": "DISMISS", "body": "Seen."}' \
    'not json'; do
    submission "$refused"
    submit 1
    assert_eq 5 "$status" "status of $refused"
    [ -n "$output" ] || { echo "no reason given for $refused"; return 1; }
  done
  assert_eq "" "$(posted .)" "posted"
}

@test "an error before the submission deletes the pending review: nothing is half posted" {
  pr 1 work main
  thread 1 T1 false "charlouze-dev-agent:🤖 1/2 Fragile parsing"
  thread 1 T2 false "charlouze-dev-agent:🤖 2/2 Odd name"
  submission '{"event": "REQUEST_CHANGES", "body": "Change both.",
    "replies": [{"thread": "T1", "body": "Parse it with jq."}, {"thread": "T2", "body": "Rename it."}]}'

  for failing in ReplyInReview SubmitReview; do
    export FAKE_GH_FAIL=$failing
    submit 1
    assert_eq 1 "$status" "status when $failing fails"
    assert_eq '[]' "$(j -c '.prs[0].reviews' "$FAKE_GH_WORLD")" "reviews left when $failing fails"
    assert_eq '[1,1]' "$(j -c '[.prs[0].threads[].comments | length]' "$FAKE_GH_WORLD")" "replies left when $failing fails"
  done
}

@test "a failure after the submission is reported, and the rest still done" {
  pr 1 work main
  world '.prs[0].body = "- [ ] Keep the cache"'
  thread 1 T1 false "charlouze-dev-agent:🤖 1/2 Fragile parsing"
  thread 1 T2 false "charlouze-dev-agent:🤖 2/2 Odd name"
  submission '{"event": "COMMENT", "body": "Fine.", "resolve": ["T1", "T2"], "checks": ["Keep the cache"]}'

  export FAKE_GH_FAIL="thread=T1"
  submit 1
  assert_eq 1 "$status" "status"
  # La sortie d'erreur du `gh` simulé précède le document.
  assert_eq '{"review":"https://github.com/o/r/posted/1","event":"COMMENT","failed":["resolve T1"]}' \
    "$(j -c . <<<"${lines[-1]}")" "output"
  assert_eq '[false,true]' "$(j -c '[.prs[0].threads[].isResolved]' "$FAKE_GH_WORLD")" "resolved"
  assert_eq '"- [x] Keep the cache"' "$(j '.prs[0].body' "$FAKE_GH_WORLD")" "body"
}

# Une PR approuvée, au commit approuvé, et les tickets qu'un point peut attendre.
approved_pr() {
  pr 1 work main
  set_pr 1 '.reviewDecision = "APPROVED"'
  world '.issues = [{number: 12, state: "OPEN"}, {number: 14, state: "CLOSED"}]'
}

merged() { posted 'select(.on == "merge")'; }

# La fusion refusée, avec sa raison, sans que rien ne soit fusionné.
assert_held() { # raison ticket…
  local reason=$1
  shift
  guided merge 1 "$HEAD_COMMIT" "$@"
  assert_eq 5 "$status" "status"
  assert_eq "merge refused: $reason" "$output" "reason"
  assert_eq "" "$(merged)" "merged"
}

@test "merge merges the approved commit, as a merge commit, under the human's identity" {
  approved_pr
  set_pr 1 '.ci = [{name: "test", bucket: "pass"}, {name: "deploy", bucket: "skipping"}]'

  GH_TOKEN=agent-token GITHUB_TOKEN=agent-token guided merge 1 "$HEAD_COMMIT" 14
  assert_eq 0 "$status" "status"
  assert_eq '{"merged":true}' "$output" "output"
  assert_eq '{"on":"merge","pr":1,"commit":"'"$HEAD_COMMIT"'","by":"human"}' "$(merged)" "merged"
  assert_eq "" "$(cat "$FAKE_GH_TOKENS")" "tokens seen by gh"
}

@test "merge merges a PR without CI, and never as an identity that is not a user" {
  approved_pr
  FAKE_GH_USER_TYPE=Bot guided merge 1 "$HEAD_COMMIT"
  assert_eq 4 "$status" "status as an app"
  assert_eq "" "$(merged)" "merged as an app"

  guided merge 1 "$HEAD_COMMIT"
  assert_eq 0 "$status" "status"
  assert_eq '{"merged":true}' "$output" "output"
}

@test "merge waits for a CI under way, then reads everything again" {
  local case after reason
  for case in \
    '.ci[0].bucket = "pass"|' \
    '.ci[0].bucket = "fail"|the CI failed: test' \
    '.reviewDecision = "CHANGES_REQUESTED"|the PR is not approved: changes requested' \
    ".headRefOid = \"new\"|the PR's last commit is no longer $HEAD_COMMIT"; do
    after=${case%|*} reason=${case##*|}
    echo '{"prs": []}' >"$FAKE_GH_WORLD"
    : >"$FAKE_GH_LOG"
    approved_pr
    set_pr 1 '.ci = [{name: "test", bucket: "pending"}, {name: "lint", bucket: "pass"}]'
    world '.prs[0].afterWatch = $after' --arg after "$after"

    if [ -n "$reason" ]; then
      assert_held "$reason"
    else
      guided merge 1 "$HEAD_COMMIT"
      assert_eq 0 "$status" "status after $after"
      assert_eq '{"merged":true}' "$output" "output after $after"
    fi
  done
}

@test "merge refuses with code 5 a CI that failed or was cancelled, even with a check under way" {
  approved_pr
  set_pr 1 '.ci = [{name: "test", bucket: "fail"}, {name: "lint", bucket: "cancel"}, {name: "slow", bucket: "pending"}]'
  assert_held "the CI failed: lint, test"
}

@test "merge refuses with code 5 an awaited ticket still open, a PR not approved, and another last commit" {
  approved_pr
  assert_held "#12 is still open" 14 12
  set_pr 1 '.reviewDecision = "REVIEW_REQUIRED"'
  assert_held "the PR is not approved: none"
  set_pr 1 '.headRefOid = "new"'
  assert_held "the PR's last commit is no longer $HEAD_COMMIT"
}

@test "a failure of gh fails merge with code 1, merging nothing" {
  approved_pr
  set_pr 1 '.ci = [{name: "test", bucket: "pass"}]'
  for failing in headRefOid reviewDecision "issue view" "pr checks" "pr merge"; do
    export FAKE_GH_FAIL=$failing FAKE_GH_FAIL_CODE=5
    guided merge 1 "$HEAD_COMMIT" 14
    assert_eq 1 "$status" "status with $failing failing"
    assert_eq "gh: simulated failure" "$output" "error with $failing failing"
    assert_eq "" "$(merged)" "merged with $failing failing"
  done
}

@test "merge says when GitHub took the merge without doing it yet" {
  approved_pr
  set_pr 1 '.mergeQueue = true'
  guided merge 1 "$HEAD_COMMIT"
  assert_eq 0 "$status" "status"
  assert_eq '{"merged":false}' "$output" "output"
}

@test "a wrong usage fails with code 2" {
  pr 1 work main
  for usage in "" "merge 1" "merge one $HEAD_COMMIT" "merge 1 1111111" "merge 1 $HEAD_COMMIT '#12'" "notes" "notes one" "notes 1 2" "submit 1" "submit one file" \
    "submit 1 $BATS_TEST_TMPDIR/missing.json" "submit 1 file extra"; do
    eval "guided $usage"
    assert_eq 2 "$status" "status of \"$usage\""
  done
  assert_eq "" "$(posted .)" "posted"
}
