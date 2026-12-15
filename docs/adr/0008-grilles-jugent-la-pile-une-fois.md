# Les grilles jugent la pile une fois, en fin d'enchaînement

Dans un enchaînement, une couche passe par la revue de couche, Standards et Spec, sans grille, avant d'être prête à relire. Les grilles ne jugent qu'une fois, en revue de pile, le diff de toutes les couches prêtes à relire, et un seul correcteur de pile porte leurs corrections dans les couches fautives. Les grilles tournaient jusque-là à chaque couche. Sur deux enchaînements de 9 et 11 couches, elles pesaient 26 % et 21 % du coût, pour des bugs que Standards ou Spec voyaient aussi et des remarques souvent rendues avec le conseil de ne rien changer. Leur seul apport net par couche, les noms tenus face au glossaire, passe à l'axe Standards : un nom faux coûte plus cher à chaque couche posée dessus. Un essai a rejoué ce Standards renforcé sur deux couches, et il y a trouvé les deux défauts de nom que l'ancien avait manqués. Le prix accepté est de voir un défaut de structure plus tard, une fois l'historique figé : sa correction devient un `fixup!` qui se propage par merge.

## Considered Options

- **Une revue rapide de toutes les grilles par un seul sous-agent à chaque couche, puis la revue de pile** : une dépense de plus à chaque couche, pour un contrôle que Standards et Spec font déjà en bonne partie.
- **Les grilles sur Sonnet** : un essai a montré un défaut manqué (#106).
- **Des sous-agents de revue aux outils réduits** : environ 20 k tokens pondérés gagnés par sous-agent à l'essai, avec plusieurs remarques manquées et des ADR non lues.
- **Une couche de corrections au sommet** : le relecteur commenterait en bas de la pile un défaut déjà corrigé en haut.
- **Un correcteur de pile par couche** : il faudrait un démarrage et une revue des corrections par couche, ce qui reprendrait l'essentiel du gain.

## Consequences

- Hors d'un enchaînement et d'une reprise, `grid-review` accompagne toujours `code-review` (ADR 0001) : c'est le seul passage des grilles. Les points d'accroche spec et conception ne changent pas.
- La revue de pile n'est pas la revue finale de Matt que l'ADR 0003 écarte : ses corrections vont dans les couches fautives, et la finalisation les y fond.
- Ce que les grilles trouvent sur une pile qu'elles n'ont jamais jugée n'est pas mesuré : l'essai portait sur une pile déjà corrigée après elles. Le premier enchaînement réel le dira. S'il ne trouve rien d'utile, c'est la place de chaque grille au point revue qui se rouvre, pas le retour à une revue par couche.
