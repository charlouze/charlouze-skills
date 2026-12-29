# La revue guidée tient un format strict, lisible par une machine, sans dépendre de bb

La revue guidée présente ses éléments, reçoit les verdicts et montre sa soumission dans un format strict, écrit dans la skill elle-même : des éléments numérotés sur toute la PR, les triviaux en une ligne chacun, les autres avec leurs champs dans un ordre fixe, des messages de l'humain aux préfixes fixes, une soumission en markdown à marques fixes. Ce format se lit à l'œil dans Claude Code, et le plugin bb le lit pour montrer la revue, sans outil ni consigne qui change la skill. Le framework ne porte ainsi aucun besoin propre à bb au-delà de ce format, qui sert aussi en natif.

## Considered Options

- Un format injecté par le plugin bb, comme pour le grilling de Matt (ADR 0004) : la revue guidée est une skill de charlouze-skills, le format peut y vivre, et valoir en natif.
- Un fichier d'état porté par le framework : il chargerait le framework d'un besoin propre à bb.
- Pas de format, le plugin relisant les corps de PR : un second lecteur du format du framework, à maintenir à côté de la skill.

## Consequences

Changer le format casse le plugin bb. Le format peut changer sans attendre la version du plugin qui le lit : l'humain, leur seul utilisateur, accepte l'écart, et la spec de changement donne le nouveau format mot pour mot, dont part celle du plugin.
