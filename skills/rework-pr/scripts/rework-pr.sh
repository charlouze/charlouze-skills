#!/usr/bin/env bash
# Le script de la reprise : il lit une PR et ses éléments en attente, et y
# répond. Il est le seul à lire les éléments en attente d'une PR sur GitHub, et
# le seul à y répondre : la règle de ce qui est en attente ne vit qu'ici. La PR et
# son approbation, la marque de l'agent, la lecture des fils de revue et la ligne
# `🔀`, il les tient de `scripts/pull-request.sh`, à la racine du plugin, qu'il
# partage avec `guided-review.sh`, le script de la revue guidée.
#
#   rework-pr.sh pending <PR>
#   rework-pr.sh reply <element> <body> [<before> <after>]
#
# Un message de l'agent est un message dont le corps commence par `🤖`, sous
# quelque identité qu'il soit posté : le script ne lit aucun auteur pour le
# reconnaître. Tout ce que l'agent poste sur une PR porte donc cette marque, ses
# réponses comme ses points d'attention ; ce que le script poste la porte déjà.
#
# `pending` lit la PR, en draft ou non, et tous ses échanges, pagination comprise,
# et rend un document JSON :
#   {number, title, head, trunk, author: {login, app}, draft, approval,
#    reviewers: [<login>, …], pending: [<élément>, …]}
# Les premiers champs sont ceux que donne `pull-request.sh`. `reviewers` donne ses
# relecteurs passés, hors l'auteur de la PR. `pending` donne ses éléments en
# attente, aucun quand la PR est approuvée, chacun
#   {kind, id, url, [path, line,] messages: [{author, body}, …]}
# de l'un de ces genres :
#   thread   un fil de revue non résolu dont le dernier message ne vient pas de
#            l'agent ; seul il donne `path` et `line`
#   review   un corps de revue non vide qui ne vient pas de l'agent
#   comment  un commentaire de PR qui ne vient pas de l'agent
# Un corps de revue ou un commentaire de PR n'est plus en attente dès qu'un
# commentaire de PR de l'agent, sur la même PR, lui répond : sa première ligne
# est `🤖 <lien de l'élément>`, la forme que lui donne `reply`. Les autres
# commentaires de l'agent ne répondent à rien.
#
# `reply` répond à un élément par son `id` : dans le fil pour un fil ; pour un
# corps de revue ou un commentaire, par un commentaire de PR qui le cite (son
# lien, puis son corps). Il fait commencer la réponse par `🤖`, et écrit le lien
# de la réponse postée. Le corps est pris tel quel, même quand il commence par
# des tirets. Avec `before` et `after`, les hash entiers des deux commits qui
# entourent ce que la réponse a changé dans le code, il la finit par la ligne
# `🔀`, qui lie leur comparaison ; sans eux, il n'ajoute rien.
#
# Code : 0 fait, 1 échec de `gh`, 2 usage. En échec, `pending` n'écrit rien sur sa
# sortie.
#
# Le script n'a pas d'identité à lui : ses `gh` agissent sous celle de
# l'environnement qui le lance. Lancé par un wrapper d'identité, ils prennent
# son jeton ; sinon, celui de l'humain.
#
# Demande bash 4.4 ou plus récent, gh et jq.

set -euo pipefail
# Une commande en échec arrête aussi le script depuis une substitution `$(…)`.
shopt -s inherit_errexit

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
  leave 2 "usage: rework-pr.sh pending <PR>
       rework-pr.sh reply <element> <body> [<before> <after>]"
}

# jq natif sous Windows écrit ses fins de ligne en CRLF.
j() { jq "$@" | tr -d '\r'; }

j -n 1 >/dev/null 2>&1 || leave 1 "rework-pr.sh: jq not found"

# La lecture d'une PR et de ses échanges, partagée avec la revue guidée.
# shellcheck source=../../../scripts/pull-request.sh
source "$(dirname "${BASH_SOURCE[0]}")/../../../scripts/pull-request.sh"

# Les relecteurs passés d'une PR, hors son auteur, en JSON.
reviewers() { # numéro login-normalisé-de-l'auteur
  gh pr view "$1" --json latestReviews | j -c --arg author "$2" "$jq_plain"'
    [.latestReviews[].author.login // empty | select(plain != $author)] | unique'
}

# Les éléments en attente d'une PR, d'après tous ses échanges.
pending_elements() { # numéro
  {
    threads "$1" | j -c '{thread: .}'
    pr_connection "$1" PrReviews reviews 'id author { login } body state url submittedAt' | j -c '{review: .}'
    pr_connection "$1" PrComments comments 'id author { login } body url createdAt' | j -c '{comment: .}'
  } | j -sc --arg mark "$mark" "$jq_by_agent"'
    def messages: [.[] | {author: (.author.login // "ghost"), body}];
    [.[].thread // empty] as $threads
    | [.[].review // empty] as $reviews
    | [.[].comment // empty] as $comments
    # Les liens des éléments auxquels un commentaire de PR de l’agent répond.
    | [$comments[] | select(by_agent) | .body | split("\n")[0] | ltrimstr($mark + " ")] as $answered
    | def answered: .url | IN($answered[]);
    [
        $threads[] | select((.isResolved | not) and (.comments.nodes | last | by_agent | not)) | {
          kind: "thread", id, url: .comments.nodes[0].url, path, line: (.line // .originalLine),
          messages: (.comments.nodes | messages)
        }
      ] + [
        $reviews[] | select(.state != "PENDING" and (.body // "" | test("\\S")) and (by_agent | not)
          and (answered | not))
        | {kind: "review", id, url, messages: ([.] | messages)}
      ] + [
        $comments[] | select((by_agent | not) and (answered | not))
        | {kind: "comment", id, url, messages: ([.] | messages)}
      ]'
}

pending() { # PR
  local info reviewers elements='[]'
  info=$(pull_request "$1")
  reviewers=$(reviewers "$1" "$(j -r .author.login <<<"$info")")
  if [ "$(j -r .approval <<<"$info")" != approved ]; then
    elements=$(pending_elements "$1")
  fi
  j -sc '.[0] + {reviewers: .[1], pending: .[2]}' <<<"$info"$'\n'"$reviewers"$'\n'"$elements"
}

# La marque fait reconnaître une réponse comme celle de l'agent.
marked() { # corps
  printf '%s %s\n' "$mark" "$1"
}

reply_in_thread() { # fil corps
  local body
  body=$(marked "$2")
  gh api graphql -f thread="$1" -f body="$body" -f query='
    mutation ReplyInThread($thread: ID!, $body: String!) {
      addPullRequestReviewThreadReply(input: {pullRequestReviewThreadId: $thread, body: $body}) {
        comment { url }
      }
    }' | j -r .data.addPullRequestReviewThreadReply.comment.url
}

# Un commentaire de PR qui cite l'élément : son lien, puis son corps. La
# première ligne, `🤖 <lien>`, est celle que lit `pending`.
reply_on_pr() { # élément-lu corps
  local subject url quote body
  subject=$(j -r '.pullRequest.id // ""' <<<"$1")
  [ -n "$subject" ] || leave 2 "not an element of a PR"
  url=$(j -r .url <<<"$1")
  quote=$(j -r .body <<<"$1" | sed 's/^/> /; s/^> $/>/')
  body=$(marked "$url

$quote

$2")
  gh api graphql -f subject="$subject" -f body="$body" -f query='
    mutation CommentOnPr($subject: ID!, $body: String!) {
      addComment(input: {subjectId: $subject, body: $body}) { commentEdge { node { url } } }
    }' | j -r .data.addComment.commentEdge.node.url
}

reply() { # élément corps [avant après]
  local node kind url body=$2
  node=$(gh api graphql -f id="$1" -f query='
    query Element($id: ID!) {
      node(id: $id) {
        __typename
        ... on PullRequestReviewThread { pullRequest { id url } }
        ... on PullRequestReview { body url pullRequest { id url } }
        ... on IssueComment { body url pullRequest { id url } }
      }
    }' | j -c .data.node)
  kind=$(j -r .__typename <<<"$node")
  if [ $# -eq 4 ]; then
    url=$(j -r '.pullRequest.url // ""' <<<"$node")
    body+=$'\n\n'$(change_line "$url" "$3" "$4")
  fi
  case $kind in
    PullRequestReviewThread) reply_in_thread "$1" "$body" ;;
    PullRequestReview | IssueComment) reply_on_pr "$node" "$body" ;;
    *) leave 2 "not an element: $1 ($kind)" ;;
  esac
}

commit_hash() { [[ "$1" =~ ^[0-9a-f]{40}$ ]]; }

[ $# -ge 1 ] || usage
command=$1
shift
case $command in
  pending)
    [ $# -eq 1 ] && [[ "$1" =~ ^[0-9]+$ ]] || usage
    pending "$1"
    ;;
  reply)
    [ $# -eq 2 ] || [ $# -eq 4 ] || usage
    [ -n "$1" ] && [ -n "$2" ] || usage
    [ $# -eq 2 ] || { commit_hash "$3" && commit_hash "$4"; } || usage
    reply "$@"
    ;;
  *) usage ;;
esac
