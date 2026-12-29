# Les grilles jugent un enchaînement une fois, à sa fin

Dans un enchaînement, un ticket passe par la revue de ticket, Standards et Spec, sans grille, avant d'être poussé. Les grilles ne jugent qu'une fois, en revue d'enchaînement, le diff de tous les tickets livrés, et un seul correcteur d'enchaînement fond leurs corrections dans les commits fautifs. Les passer à chaque ticket coûte trop pour ce qu'elles y trouvent. Mesurées ainsi sur deux enchaînements de 9 et 11 tickets, elles pesaient 26 % et 21 % du coût, pour des bugs que Standards ou Spec voyaient aussi et des remarques souvent rendues avec le conseil de ne rien changer. Leur seul apport net par ticket, les noms tenus face au glossaire, passe à l'axe Standards : un nom faux coûte plus cher à chaque ticket posé dessus. Un essai a rejoué ce Standards renforcé sur deux tickets, et il y a trouvé les deux défauts de nom qu'il manque sans ce renfort. Le prix accepté est de voir un défaut de structure plus tard, une fois d'autres tickets posés dessus. Sa correction ne se voit pas dans l'historique : la PR est encore en draft.

## Considered Options

- **Une revue rapide de toutes les grilles par un seul sous-agent à chaque ticket, puis la revue d'enchaînement** : une dépense de plus à chaque ticket, pour un contrôle que Standards et Spec font déjà en bonne partie.
- **Les grilles sur Sonnet** : un essai a montré un défaut manqué (#106).
- **Des sous-agents de revue aux outils réduits** : environ 20 k tokens pondérés gagnés par sous-agent à l'essai, avec plusieurs remarques manquées et des ADR non lues.
- **Des commits de corrections au sommet** : l'historique raconterait le développement, et non le changement.
- **Un correcteur d'enchaînement par ticket** : il faudrait un démarrage et une revue des corrections par ticket, ce qui reprendrait l'essentiel du gain.

## Consequences

- Hors d'un enchaînement et d'une reprise, `grid-review` accompagne toujours `code-review` (ADR 0001) : c'est le seul passage des grilles. Les points d'accroche spec et conception ne changent pas.
- La revue d'enchaînement n'est pas la revue finale de Matt : ses corrections sont fondues dans les commits fautifs, au lieu de former des commits à part.
- Ce que les grilles trouvent sur un enchaînement qu'elles n'ont jamais jugé n'est pas mesuré : l'essai portait sur un enchaînement déjà corrigé après elles. Le premier enchaînement réel le dira. S'il ne trouve rien d'utile, c'est la place de chaque grille au point revue qui se rouvre, pas l'idée d'une revue par ticket.
