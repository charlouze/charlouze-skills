# Ce que les scripts des skills partagent pour lire une PR sur GitHub : la PR
# elle-même et son approbation, la marque de l'agent, la lecture paginée de ses
# échanges, ses fils de revue en tête, et la forme de la ligne `🔀`, qui dit
# quels commits entourent un changement fait en réponse à un commentaire. Le
# script de la reprise, `rework-stack.sh`, et celui de la revue guidée,
# `guided-review.sh`, le chargent par `source` ; `stack.sh` aussi, pour la
# lecture d'une PR. Ces règles ne vivent qu'ici. `thread_comments` y reste
# interne : `threads` l'appelle.
#
# Il donne :
#   mark         la marque de l'agent, `🤖`, au début de chacun de ses messages
#   jq_by_agent  la définition jq de `by_agent`, vrai d'un message de l'agent :
#                à placer en tête d'un filtre qui reçoit `--arg mark "$mark"`
#   jq_plain     la définition jq de `plain`, un login normalisé : sans le
#                préfixe `app/` ni le suffixe `[bot]` que `gh` donne à une app
#   pull_request <numéro>
#                une PR, en JSON : {number, title, head, trunk, author: {login,
#                app}, draft, approval}. `login` est normalisé, `app` dit si
#                l'auteur est une app. `approval` est son approbation :
#                  approved           `reviewDecision` à APPROVED ou, quand il
#                                     est vide, une approbation sans demande de
#                                     changement dans `latestReviews`
#                  changes requested  `reviewDecision` à CHANGES_REQUESTED ou,
#                                     quand il est vide, une demande de
#                                     changement dans `latestReviews`
#                  none               sinon : revue requise, ou personne n'a relu
#   threads <numéro>
#                les fils de revue d'une PR, un objet JSON par ligne, chacun
#                {id, isResolved, path, startLine, line, originalStartLine,
#                originalLine, comments: {totalCount, nodes: [{author: {login},
#                body, url, createdAt}, …]}}, tous ses messages compris,
#                pagination comprise
#   pr_connection <numéro> <opération> <connexion> <champs>
#                les nœuds d'une connexion d'une PR (`reviewThreads`, `reviews`,
#                `comments`…), un objet JSON par ligne, toutes les pages lues ;
#                `opération` nomme la requête, que le `gh` simulé des tests
#                reconnaît
#   change_line <lien de la PR> <avant> <après>
#                la ligne `🔀`, la dernière d'une réponse qui a changé le code :
#                `🔀 [<avant>..<après>](https://github.com/<owner>/<repo>/compare/<avant>..<après>)`,
#                les deux commits par leur hash entier, le seul par lequel git
#                va chercher un commit qu'aucune branche ne porte plus
#   jq_change    la définition jq de `change` : d'un message qui finit par cette
#                ligne, {before, after} ; rien d'un autre
#
# Il attend du script qui le charge la fonction `j`, jq sans CRLF, et `gh`, sous
# l'identité que ce script a choisie.

# La marque de l'agent, au début de chacun de ses messages.
mark='🤖'

# Le message de l'agent, en jq.
jq_by_agent='def by_agent: (.body // "") | startswith($mark);'

# Le login d'une app ou d'un utilisateur, normalisé, en jq.
jq_plain='def plain: sub("^app/"; "") | sub("\\[bot\\]$"; "");'

# La ligne `🔀`, écrite puis lue : les deux doivent s'accorder.
change_line() { # lien-de-la-PR avant après
  printf '🔀 [%s..%s](%s/compare/%s..%s)\n' "$2" "$3" "${1%/pull/*}" "$2" "$3"
}
jq_change='
  def change:
    (.body // "")
    | capture("(^|\\n)🔀 \\[(?<before>[0-9a-f]{40})\\.\\.(?<after>[0-9a-f]{40})\\]\\(https://github\\.com/[^/\\s]+/[^/\\s]+/compare/\\k<before>\\.\\.\\k<after>\\)\\s*\\z")
    | {before, after};'

pull_request() { # numéro
  gh pr view "$1" --json number,title,headRefName,baseRefName,author,isDraft,reviewDecision,latestReviews | j -c "$jq_plain"'
    def approval:
      if .reviewDecision == "APPROVED" then "approved"
      elif .reviewDecision == "CHANGES_REQUESTED" then "changes requested"
      elif (.reviewDecision // "") != "" then "none"
      else [.latestReviews[].state] as $states
        | if $states | index("CHANGES_REQUESTED") then "changes requested"
          elif $states | index("APPROVED") then "approved"
          else "none" end
      end;
    {number, title, head: .headRefName, trunk: .baseRefName,
     author: (.author.login // "ghost" | {login: plain, app: (startswith("app/") or endswith("[bot]"))}),
     draft: .isDraft, approval: approval}'
}

# Les nœuds d'une connexion d'une PR (fils, revues, commentaires), tous lus.
pr_connection() { # numéro opération connexion champs
  gh api graphql --paginate -F owner='{owner}' -F repo='{repo}' -F number="$1" -f query="
    query $2(\$owner: String!, \$repo: String!, \$number: Int!, \$endCursor: String) {
      repository(owner: \$owner, name: \$repo) {
        pullRequest(number: \$number) {
          $3(first: 100, after: \$endCursor) {
            pageInfo { hasNextPage endCursor }
            nodes { $4 }
          }
        }
      }
    }" | j -c --arg connection "$3" '.data.repository.pullRequest[$connection].nodes[]'
}

# Les fils de revue d'une PR, chacun avec tous ses messages.
threads() { # numéro
  local thread longer
  pr_connection "$1" PrThreads reviewThreads '
    id isResolved path startLine line originalStartLine originalLine
    comments(first: 100) { totalCount nodes { author { login } body url createdAt } }' \
    | while IFS= read -r thread; do
      # Un fil plus long qu'une page : ses messages sont relus, tous.
      longer=$(j '.comments.totalCount > (.comments.nodes | length)' <<<"$thread")
      if [ "$longer" = true ]; then
        thread=$({ echo "$thread" && thread_comments "$(j -r .id <<<"$thread")"; } \
          | j -sc '.[0].comments.nodes = .[1:] | .[0]')
      fi
      echo "$thread"
    done
}

thread_comments() { # identifiant
  gh api graphql --paginate -f id="$1" -f query='
    query ThreadComments($id: ID!, $endCursor: String) {
      node(id: $id) {
        ... on PullRequestReviewThread {
          comments(first: 100, after: $endCursor) {
            pageInfo { hasNextPage endCursor }
            nodes { author { login } body url createdAt }
          }
        }
      }
    }' | j -c '.data.node.comments.nodes[]'
}
