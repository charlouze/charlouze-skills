# Une PR en draft appartient à l'agent, et une PR approuvée se fusionne telle quelle

L'historique du tronc raconte le changement, pas le développement : une PR garde autant de commits qu'elle fait de modifications distinctes, et aucun commit n'y corrige un commit de la même PR. Tant qu'une PR est en draft, elle appartient à l'agent, qui en réécrit l'historique comme il veut, même après une première relecture. Prête à relire, elle appartient au relecteur, et rien n'y est réécrit. La reprise la repasse donc en draft, fond ses corrections dans les commits qu'elles visent, vérifie que fondre n'a changé le contenu d'aucun fichier, force-pousse et la rend prête à relire. Une PR approuvée a déjà son historique final : elle se fusionne telle quelle, en merge commit. L'humain relit par la revue guidée, élément par élément et non commit par commit : réécrire l'historique entre deux relectures ne lui coûte rien, alors que le réécrire après l'approbation risque de la perdre.

## Considered Options

- **Garder les `fixup!` visibles pendant la relecture, et ne les fondre qu'après l'approbation** : une étape de plus, qui réécrit un historique déjà approuvé et peut s'arrêter sur un conflit.
- **Garder figés les commits déjà relus, même en draft** : il faudrait suivre ce qui a été relu, pour une relecture par commits que personne ne fait.
- **Le squash** : il réduit chaque PR à un seul commit.

## Consequences

- Le relecteur n'a pas de liste des commits ajoutés depuis sa dernière passe. Chaque réponse de la reprise donne le lien qui compare l'avant et l'après, et la revue guidée montre ce changement.
- Un conflit avec le tronc se règle par un rebase de la reprise, même sur une PR approuvée, que l'humain approuve de nouveau.
- Un ticket que l'humain fait sortir de la PR est retiré de l'historique, sans trace dans le tronc.
- `git log --first-parent` montre une ligne par PR, donc une par enchaînement.
