#!/usr/bin/env bash
# Le script de la revue guidée : il lit une PR et ses points d'attention, y
# poste les verdicts de l'humain et fusionne la PR que l'humain vient d'approuver.
# Il est le seul à lire les points d'attention de la revue guidée et le seul à
# poster ses verdicts. La PR et son approbation, la
# marque de l'agent, la lecture des fils de revue et la ligne `🔀`, il les tient de
# `scripts/pull-request.sh`, à la racine du plugin, qu'il partage avec
# `rework-pr.sh`, le script de la reprise.
#
#   guided-review.sh notes <PR>
#   guided-review.sh submit <PR> <fichier>
#   guided-review.sh merge <PR> <commit> [<ticket>…]
#
# Il agit toujours sous l'identité de l'humain : il retire `GH_TOKEN` et
# `GITHUB_TOKEN` de son environnement avant tout `gh`, si bien que `gh` retombe
# sur le compte que l'humain y a enregistré, qu'un wrapper d'identité le lance ou
# non. Il refuse d'agir quand cette identité n'est pas un utilisateur : une app,
# ou `gh api user` refusé.
#
# Un point d'attention est reconnu à la marque de l'agent, `🤖` au début d'un
# message, sous quelque identité qu'il soit posté, comme `rework-pr.sh`
# reconnaît un message de l'agent. Ce que ce script poste, sous le nom de
# l'humain, ne la porte jamais.
#
# `notes` lit la PR, en draft, approuvée ou non : l'appelant décide de ce qu'il en
# fait. Il lit ses fils, pagination comprise, et rend un document JSON :
#   {number, title, head, trunk, author: {login, app}, draft, approval, source,
#    notes: [<note>, …]}
# Les premiers champs sont ceux que donne `pull-request.sh`. `source` dit où
# l'agent a dû écrire ses points d'attention ancrés, ceux qui portent sur une plage
# d'un fichier :
#   threads  l'auteur de la PR est une app (l'agent a son identité) :
#            dans des fils de revue
#   body     sinon : dans le corps de la PR
# Les points libres vivent toujours dans le corps.
#
# Un point d'attention nomme ses tickets juste après son rang :
# `🤖 <n>/<m> #<ticket> <texte>`, avec autant de `#<ticket>`, séparés par une
# espace, que de tickets concernés, ou aucun. Un ticket cité plus loin dans le
# texte, ou après une marque sans rang, n'est pas rattaché au point.
#
# `notes` donne tous les points d'attention de la PR, puis les réponses d'une
# reprise aux commentaires de l'humain. Des fils, il prend les fils à juger,
# les fils non résolus dont le dernier message porte la marque, chacun {kind, id,
# url, path, start, line, [rank,] [tickets,] [before, after,] messages: [{author, body}, …]},
# `start` et `line` la première et la dernière ligne de sa plage, celle d'origine
# quand le fil est périmé, de l'un de ces genres :
#   note     un point d'attention : tous ses messages portent la marque ;
#            `rank` est le n de son `🤖 n/m`, absent quand il manque ; `tickets`,
#            les numéros des tickets que sa forme nomme, absent quand il n'y en a pas
#   answer   un fil où l'humain a écrit, qu'il l'ait ouvert ou qu'il y ait répondu à
#            un point d'attention, et où une reprise a répondu ; `before` et `after`,
#            les commits qui entourent ce que cette réponse a changé, tirés de la
#            ligne `🔀` du dernier message, absents quand il ne finit pas par elle
# Les `note` des fils ne comptent que quand `source` est `threads`. Du corps, il
# prend chaque ligne de liste qui s'ouvre sur la marque,
# `- [ ] 🤖 <n>/<m> #<ticket> <texte>`, avec ou sans case, rang, ticket ou
# retrait, quelle que soit sa puce (`-`, `*`, `+`, `1.`, `1)`), sauf quand sa case
# est cochée : le point est alors déjà accepté.
#   free     un point libre, {kind, [rank,] [tickets,] text, [check]}
#   note     un point ancré, quand ce qui suit les tickets s'ouvre sur son permalien,
#            `[<chemin>:<début>-<fin>](<permalien>) <texte>` (ou `<chemin>:<ligne>`) :
#            {kind, url, path, start, line, [rank,] [tickets,] text, [check]}, sans `id`
# `text` ne reprend ni le rang ni les tickets, que `check` garde.
# `check` est le texte exact de la ligne après `- [ ] `, à donner tel quel dans les
# `checks` de `submit` ; absent quand la ligne ne s'ouvre pas sur `- [ ] `.
# `source` n'écarte aucun point du corps : un point ancré du corps peut donc redire
# un fil, ce que seul le texte dit, et que l'appelant juge.
# Il les classe ainsi : les points des fils et du corps par rang, ceux sans rang
# ensuite, puis les `answer`.
#
# `submit` soumet la revue de la PR, d'après un fichier JSON :
#   {"event": "COMMENT" | "REQUEST_CHANGES" | "APPROVE", "body": "…",
#    "replies": [{"thread": "<id>", "body": "…"}],
#    "resolve": ["<id de fil>"],
#    "checks": ["<texte exact d'une case du corps de la PR>"]}
# Il refuse, sans rien poster : un texte (`body` ou réponse) qui commence par la
# marque ; `APPROVE` avec des réponses ; `COMMENT` avec des réponses, sauf quand
# l'humain est l'auteur de la PR ; un fil (réponse ou `resolve`) qui n'est pas un
# fil à juger de cette PR ; une case dont la ligne non cochée `- [ ] <texte>` est
# introuvable dans le corps de la PR. Il rabat `APPROVE` et `REQUEST_CHANGES` sur
# `COMMENT` quand l'humain est l'auteur de la PR, ce que GitHub refuse sinon.
# Puis il crée la revue en attente, y pose les réponses dans leurs fils, la
# soumet, résout les fils de `resolve`, et coche les cases de `checks` dans le
# corps de la PR, sans rien y changer d'autre. Une erreur avant la soumission
# supprime la revue en attente : rien n'est à moitié posté. Après la soumission,
# il va jusqu'au bout. Il écrit un document JSON :
#   {"review": "<lien>", "event": "<événement soumis>", "failed": ["resolve <id>" | "checks", …]}
#
# `merge` fusionne la PR en commit de fusion, au commit donné, par son hash entier,
# et à lui seul : celui que l'humain a relu, que l'appelant a noté en lisant la PR.
# Le commit auquel GitHub rattache la revue ne suffirait pas : c'est le dernier au
# moment de la poster, que l'humain n'a peut-être pas lu. L'appelant ne lance
# `merge` qu'après une revue soumise avec `APPROVE`, et donne les tickets que la PR
# attend, ceux que nomment ses points « ne pas fusionner sans <ticket> » : eux se
# lisent dans la langue des documents, ce que ce script ne sait pas faire. Il attend la fin d'une CI en
# cours, sans limite de durée. Il refuse de fusionner, avec la raison : une PR qui
# a un autre dernier commit ; une PR qui n'est pas approuvée dans son ensemble ; un
# ticket attendu encore ouvert ; une CI en échec, annulée comprise. Une PR sans CI
# n'attend rien. Il ne cherche pas de conflit avec le tronc : GitHub refuse alors
# la fusion. Il écrit un document JSON :
#   {"merged": true | false}
# false : GitHub a pris la demande sans fusionner encore (une file de fusion).
#
# Code : 0 fait, 1 échec de `gh` (pour `submit`, après la soumission : ce qui a
# échoué est dans `failed` ; pour `merge`, la PR est peut-être déjà fusionnée, quand
# seule la lecture de son état, après la fusion, a échoué), 2 usage, 4 identité qui
# n'est pas un utilisateur, 5 soumission ou fusion refusée (la raison sur la sortie
# d'erreur). En échec, `notes` n'écrit rien sur sa sortie.
#
# Demande bash 4.4 ou plus récent, gh et jq.

set -euo pipefail
# Une commande en échec arrête aussi le script depuis une substitution `$(…)`.
shopt -s inherit_errexit

# L'identité de l'humain : le compte enregistré de `gh`, jamais un jeton reçu.
unset GH_TOKEN GITHUB_TOKEN

# Tout arrêt que le script ne décide pas lui-même, sur une commande en échec
# (`gh` le plus souvent), sort avec le code 1, quel que soit celui de la commande.
decided=""
trap 'code=$?; if [ "$code" -ne 0 ] && [ -z "$decided" ]; then exit 1; fi' EXIT

leave() { # code message
  decided=yes
  echo "$2" >&2
  exit "$1"
}

usage() {
  leave 2 "usage: guided-review.sh notes <PR>
       guided-review.sh submit <PR> <file>
       guided-review.sh merge <PR> <commit> [<ticket>...]"
}

# jq natif sous Windows écrit ses fins de ligne en CRLF.
j() { jq "$@" | tr -d '\r'; }

j -n 1 >/dev/null 2>&1 || leave 1 "guided-review.sh: jq not found"

# La lecture d'une PR et de ses échanges, partagée avec la reprise.
# shellcheck source=../../../scripts/pull-request.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../../scripts/pull-request.sh"

# Le login de l'humain, dans `human`. Toute autre identité arrête tout, code 4.
identify() {
  local user
  user=$(gh api user 2>/dev/null) || leave 4 "guided-review.sh: gh api user refused: log in with gh auth login"
  [ "$(j -r .type <<<"$user")" = User ] || leave 4 "guided-review.sh: $(j -r .login <<<"$user") is not a user"
  human=$(j -r .login <<<"$user")
}

# La forme d'un point d'attention, en jq : d'un texte qui s'ouvre sur la marque,
# {[rank,] [tickets,] text}, `text` la suite de sa première ligne.
jq_point='
  def point:
    capture("^" + $mark + "[ \\t]*((?<rank>[0-9]+)/[0-9]+\\b[ \\t]*(?<tickets>(#[0-9]+(?!\\S)[ \\t]*)*))?(?<text>.*)")
    | (if .rank then {rank: (.rank | tonumber)} else {} end)
      + ([.tickets // "" | scan("[0-9]+") | tonumber] | if length > 0 then {tickets: .} else {} end)
      + {text};'

# Les fils à juger d'une PR, en JSON.
to_judge() { # numéro source
  threads "$1" | j -sc --arg mark "$mark" --arg source "$2" "$jq_by_agent$jq_change$jq_point"'
    [.[] | select((.isResolved | not) and (.comments.nodes | last | by_agent)) | .comments.nodes as $messages
      | (if all($messages[]; by_agent) then "note" else "answer" end) as $kind
      | {kind: $kind,
         id, url: $messages[0].url, path,
         start: (if .line then .startLine // .line else .originalStartLine // .originalLine end),
         line: (.line // .originalLine)}
      + (if $kind == "note" then $messages[0].body | point | del(.text)
         else ([$messages | last | change] | first // {}) end)
      + {messages: [$messages[] | {author: (.author.login // "ghost"), body}]}]
    | map(select(.kind == "answer" or $source == "threads"))'
}

# Une PR et la source de ses points d'attention, en JSON.
pull_request_with_source() { # numéro
  pull_request "$1" | j -c '. + {source: (if .author.app then "threads" else "body" end)}'
}

# Les points d'attention du corps d'une PR, en JSON, dans l'ordre du corps, sans
# ceux dont la case est cochée. `check` ne va qu'à une case que `submit` sait cocher.
body_points() { # numéro
  gh pr view "$1" --json body | j -c --arg mark "$mark" "$jq_point"'
    [.body // "" | split("\n")[] | rtrimstr("\r") | . as $line
     | capture("^\\s*([-*+]|[0-9]+[.)])\\s+(\\[(?<box>[ xX])\\]\\s+)?(?<marked>" + $mark + ".*)$")
     | select(.box | IN("x", "X") | not)
     | .marked | point
     | ([.text | capture("^\\[(?<path>[^\\]]+):(?<start>[0-9]+)(-(?<line>[0-9]+))?\\]\\((?<url>[^)]+)\\) *(?<text>.*)$")] | first) as $anchor
     | if $anchor then
         {kind: "note", url: $anchor.url, path: $anchor.path, start: ($anchor.start | tonumber),
          line: ($anchor.line // $anchor.start | tonumber)} + . + {text: $anchor.text}
       else {kind: "free"} + . end
     | if $line | startswith("- [ ] ") then .check = ($line | ltrimstr("- [ ] ")) else . end]'
}

notes() { # PR
  local human info threads body
  identify
  info=$(pull_request_with_source "$1")
  threads=$(to_judge "$1" "$(j -r .source <<<"$info")")
  body=$(body_points "$1")
  # Les points par rang, ceux sans rang ensuite, puis les réponses des reprises.
  j -sc '
    def ranked: (map(select(.rank)) | sort_by(.rank)) + map(select(.kind != "answer" and (.rank | not)))
      + map(select(.kind == "answer"));
    .[0] + {notes: (.[1] + .[2] | ranked)}' <<<"$info"$'\n'"$threads"$'\n'"$body"
}

# Coche dans un corps de PR, en JSON, la première ligne non cochée de chaque
# texte, sans toucher au reste, fins de ligne CRLF comprises.
jq_check='
  def check($text):
    (split("\n")) as $lines
    | ([$lines | to_entries[] | select(.value | rtrimstr("\r") == "- [ ] " + $text) | .key] | first) as $at
    | if $at == null then . else $lines | .[$at] |= sub("^- \\[ \\]"; "- [x]") | join("\n") end;
  reduce $checks[] as $text (.; check($text))'

# La raison de refuser une soumission, vide pour une soumission acceptée.
refusal() { # soumission corps-de-la-PR fils-à-juger auteur-humain
  j -r --arg mark "$mark" --argjson body "$2" --argjson judged "$3" --argjson human_author "$4" '
    def text: . // "" | tostring;
    (.replies // []) as $replies
    | ($judged | map(.id)) as $ids
    | ($body // "" | split("\n") | map(rtrimstr("\r"))) as $lines
    | [ if (.event | IN("COMMENT", "REQUEST_CHANGES", "APPROVE") | not) then "unknown event: \(.event)" else empty end,
        if (.body | text | startswith($mark)) then "the body starts with the agent'"'"'s mark" else empty end,
        ($replies[] | select(.body | text | startswith($mark)) | "the reply in \(.thread) starts with the agent'"'"'s mark"),
        if .event == "APPROVE" and ($replies | length) > 0 then "APPROVE with replies" else empty end,
        if .event == "COMMENT" and ($replies | length) > 0 and ($human_author | not) then "COMMENT with replies" else empty end,
        (($replies | map(.thread)) + (.resolve // []) | .[] | select(IN($ids[]) | not) | "not a thread to judge of this PR: \(.)"),
        ((.checks // [])[] | select(("- [ ] " + .) | IN($lines[]) | not) | "no unchecked box: \(.)")
      ] | first // ""' <<<"$1"
}

# Un appel GraphQL ; sa réponse sur la sortie.
graphql() { # requête variables…
  local query=$1
  shift
  gh api graphql "$@" -f query="$query"
}

# Supprime la revue en attente puis arrête tout, code 1 : rien n'est à moitié posté.
abandon() { # revue
  graphql 'mutation DeleteReview($review: ID!) {
    deletePullRequestReview(input: {pullRequestReviewId: $review}) { clientMutationId }
  }' -f review="$1" >/dev/null || true
  exit 1
}

# Crée la revue en attente, y pose les réponses dans leurs fils et la soumet ;
# le lien de la revue sur la sortie. Une erreur l'abandonne.
post_review() { # identifiant-de-la-PR soumission événement
  local review reply response
  review=$(graphql 'mutation CreateReview($pr: ID!) {
    addPullRequestReview(input: {pullRequestId: $pr}) { pullRequestReview { id } }
  }' -f pr="$1" | j -r .data.addPullRequestReview.pullRequestReview.id)
  while IFS= read -r reply; do
    graphql 'mutation ReplyInReview($review: ID!, $thread: ID!, $body: String!) {
      addPullRequestReviewThreadReply(input: {pullRequestReviewId: $review, pullRequestReviewThreadId: $thread, body: $body}) {
        comment { url }
      }
    }' -f review="$review" -f thread="$(j -r .thread <<<"$reply")" -f body="$(j -r .body <<<"$reply")" >/dev/null \
      || abandon "$review"
  done < <(j -c '.replies // [] | .[]' <<<"$2")
  response=$(graphql 'mutation SubmitReview($review: ID!, $event: PullRequestReviewEvent!, $body: String) {
    submitPullRequestReview(input: {pullRequestReviewId: $review, event: $event, body: $body}) {
      pullRequestReview { url }
    }
  }' -f review="$review" -f event="$3" -f body="$(j -r '.body // ""' <<<"$2")") \
    || abandon "$review"
  j -r .data.submitPullRequestReview.pullRequestReview.url <<<"$response"
}

# Après la soumission : résout les fils et coche les cases, en tentant tout ;
# ce qui échoue s'ajoute à `failed`.
finish_review() { # PR soumission
  local thread checked
  while IFS= read -r thread; do
    graphql 'mutation ResolveThread($thread: ID!) {
      resolveReviewThread(input: {threadId: $thread}) { thread { isResolved } }
    }' -f thread="$thread" >/dev/null || failed+=("resolve $thread")
  done < <(j -r '.resolve // [] | .[]' <<<"$2")
  [ "$(j '.checks // [] | length' <<<"$2")" -gt 0 ] || return 0
  # Le corps relu juste avant d'être réécrit. `-b` garde ses fins de ligne sous
  # Windows, et le point final ses sauts de ligne finaux.
  {
    checked=$(gh pr view "$1" --json body | jq -jb --argjson checks "$(j -c .checks <<<"$2")" \
      "(.body // \"\") | $jq_check | . + \".\"") && gh pr edit "$1" --body "${checked%.}" >/dev/null
  } || failed+=(checks)
}

submit() { # PR fichier
  local human submission info pr human_author reason event url failed=()
  identify
  submission=$(j -c . "$2" 2>/dev/null) && [ "$(j -r type <<<"$submission")" = object ] \
    || leave 5 "the submission is not a JSON object"
  info=$(pull_request_with_source "$1")
  pr=$(gh pr view "$1" --json body,id)
  human_author=$(j --arg human "$human" '(.author.app | not) and (.author.login | ascii_downcase) == ($human | ascii_downcase)' <<<"$info")
  reason=$(refusal "$submission" "$(j -c .body <<<"$pr")" "$(to_judge "$1" "$(j -r .source <<<"$info")")" "$human_author")
  [ -z "$reason" ] || leave 5 "submission refused: $reason"

  event=$(j -r .event <<<"$submission")
  [ "$human_author" = false ] || event=COMMENT
  url=$(post_review "$(j -r .id <<<"$pr")" "$submission" "$event")
  finish_review "$1" "$submission"

  j -nc --arg review "$url" --arg event "$event" '{review: $review, event: $event, failed: $ARGS.positional}' \
    --args ${failed[@]+"${failed[@]}"}
  [ ${#failed[@]} -eq 0 ] || { decided=yes && exit 1; }
}

# La raison de ne pas fusionner, vide quand rien ne s'y oppose ; `ci-pending` quand
# seule une CI en cours reste à attendre.
merge_hold() { # PR commit ticket…
  local number=$1 commit=$2 head approval ticket state ci
  shift 2
  head=$(gh pr view "$number" --json headRefOid,statusCheckRollup)
  [ "$(j -r .headRefOid <<<"$head")" = "$commit" ] || { echo "the PR's last commit is no longer $commit" && return; }
  approval=$(pull_request "$number" | j -r .approval)
  [ "$approval" = approved ] || { echo "the PR is not approved: $approval" && return; }
  for ticket in "$@"; do
    state=$(gh issue view "$ticket" --json state | j -r .state)
    [ "$state" != OPEN ] || { echo "#$ticket is still open" && return; }
  done
  # `gh pr checks` sort en erreur pour une PR sans CI : elle se reconnaît avant.
  [ "$(j '.statusCheckRollup // [] | length' <<<"$head")" -gt 0 ] || return 0
  ci=$(gh pr checks "$number" --json name,bucket)
  j -r '
    (map(select(.bucket | IN("fail", "cancel")) | .name) | unique) as $failed
    | if ($failed | length) > 0 then "the CI failed: \($failed | join(", "))"
      elif any(.[]; .bucket == "pending") then "ci-pending"
      else "" end' <<<"$ci"
}

merge() { # PR commit ticket…
  local human hold state
  identify
  # Tout est relu après l'attente : l'approbation ou le dernier commit ont pu changer.
  # `hold` se lit hors de toute condition, où `set -e` ne vaudrait plus.
  hold=$(merge_hold "$@")
  while [ "$hold" = ci-pending ]; do
    gh pr checks "$1" --watch --fail-fast >/dev/null || true
    hold=$(merge_hold "$@")
  done
  [ -z "$hold" ] || leave 5 "merge refused: $hold"
  gh pr merge "$1" --merge --match-head-commit "$2" >&2
  state=$(gh pr view "$1" --json state)
  j -c '{merged: (.state == "MERGED")}' <<<"$state"
}

[ $# -ge 1 ] || usage
command=$1
shift
case $command in
  notes)
    [ $# -eq 1 ] && [[ "$1" =~ ^[0-9]+$ ]] || usage
    notes "$1"
    ;;
  submit)
    [ $# -eq 2 ] && [[ "$1" =~ ^[0-9]+$ ]] && [ -f "$2" ] || usage
    submit "$1" "$2"
    ;;
  merge)
    [ $# -ge 2 ] && [[ "$2" =~ ^[0-9a-f]{40}$ ]] || usage
    for number in "$1" "${@:3}"; do [[ "$number" =~ ^[0-9]+$ ]] || usage; done
    merge "$@"
    ;;
  *) usage ;;
esac
