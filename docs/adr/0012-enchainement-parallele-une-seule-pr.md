# Un enchaînement développe ses tickets en parallèle et les livre dans une seule PR

Un enchaînement livre ses tickets dans une seule PR, portée par une branche d'intégration. Un ticket démarre dès que ses bloqueurs sont poussés, dans son propre worktree, en parallèle des autres. Une fois relu et corrigé, il rebase sur le sommet de la branche d'intégration, puis y pousse ses commits, un ticket à la fois, chaque commit nommant son ticket par `Refs #<ticket>`. La PR s'ouvre en draft au premier ticket et passe prête à relire en fin d'enchaînement. L'humain relit par la revue guidée, qui présente un enchaînement d'un bloc : une seule PR lui suffit, et une correction n'a qu'une branche à atteindre.

## Considered Options

- **Une pile, une PR par ticket** : elle donne de petits diffs à relire sur GitHub, ce dont la revue guidée dispense. Elle coûte la propagation de chaque correction d'une PR à l'autre, des approbations perdues, la dépendance à `gh stack` et une ligne par PR dans l'historique du tronc. La proposer au choix du projet garderait cette complexité pour un cas que personne n'emploie.
- **La branche d'intégration de Matt telle quelle, où un sous-agent fusionne chaque ticket** : elle ajoute un merge par ticket, et ses corrections de fin, regroupées, corrigent des commits de la même PR. Les nôtres sont fondues dans les commits qu'elles visent.
- **Un seuil de taille au-delà duquel un enchaînement se coupe en plusieurs PR** : la revue guidée lit le diff avec git, hors des limites d'affichage de GitHub. Un lot se coupe selon son thème.

## Consequences

- L'enchaînement passe d'un bloc : un ticket à corriger retient les autres, sauf si l'humain demande de le sortir.
- L'ordre des commits est l'ordre d'arrivée des tickets. Il reste topologique, puisqu'un ticket ne démarre qu'une fois ses bloqueurs poussés.
- Un conflit au rebase oblige à relancer les tests, à faire relire par un seul sous-agent ce que le conflit a changé, et à vérifier de nouveau les points qu'il touche. La revue du ticket n'est pas refaite : le reste de ses commits a déjà été relu. Sans conflit, seuls les tests sont relancés.
- Un ticket arrêté ne retient pas les autres : son travail partiel reste sur une branche à lui, hors de la PR.
- Un défaut trouvé dans un ticket déjà poussé se corrige aussitôt par un `fixup!`, d'un seul implémenteur que l'orchestrateur désigne, sans attendre la fin.
- Le nombre d'implémenteurs en même temps n'est pas réglé : c'est la frontière du graphe de tickets.
- Un projet déclare dans `docs/agents/run.md` les zones réservées au dépôt principal. Un ticket qui en touche une s'exécute seul dans le dépôt principal.
- Un enchaînement lancé par `/implement` déduit ses bloqueurs des tickets et du code : un ticket qui a besoin d'un autre, ou qui touche le même module, se pose dessus.
