# Le plugin complète les skills de Matt par des consignes, même contre l'une de leurs étapes

Une skill de Matt est complétée par des consignes que pointe le fichier de consignes du projet (des fichiers de `docs/agents/`, ou une section du bloc), le mécanisme de préférences qu'il prévoit. Une consigne peut même contredire une étape de la skill : un essai a montré qu'elle est suivie ([charlouze/gh-stack-merge-lab#33](https://github.com/charlouze/gh-stack-merge-lab/issues/33)). Celle qui fait nommer à chaque ticket de `/to-tickets` les blocs qu'il transcrit, et ouvrir l'issue d'adoption d'un contexte, sans rien contredire, l'est aussi ([charlouze/gh-stack-merge-lab#42](https://github.com/charlouze/gh-stack-merge-lab/issues/42)). Ainsi `/to-spec` gagne l'écart en blocs et `Risks`, et `/to-tickets` garde son modèle d'issue. `/implement-spec` garde son graphe de tickets, ses implémenteurs en parallèle et `tdd`, alors que la consigne remplace cinq de ses neuf étapes. Une skill ne serait remplacée par une copie à nous que si un essai montrait que la consigne n'est pas suivie. Copier les skills donnerait la maîtrise complète, mais couperait le plugin des évolutions de Matt et doublerait le contexte de chaque skill.

## Consequences

- **Complétées** :
  - `wayfinder` par `docs/agents/wayfinder.md`, qui donne à la carte un ticket par spec de changement à écrire, hors de sa frontière ;
  - `to-spec` par `docs/agents/change-spec.md`, encart `ADRs` compris, qui la fait aussi partir d'un de ces tickets et publier dedans ;
  - `to-tickets` par `docs/agents/slicing.md`, la consigne de découpage, qui confie aussi chaque ADR à un ticket ;
  - `implement-spec` par `docs/agents/delivery.md`, la consigne de livraison (ADR « Un enchaînement développe ses tickets en parallèle et les livre dans une seule PR »), que suit l'orchestrateur, et par `docs/agents/ticket-work.md`, que suit celui qui écrit le code d'un ticket ;
  - `implement`, lancée avec plusieurs tickets, par la même consigne, dont une partie la fait livrer comme `implement-spec` ;
  - `implement`, lancée hors d'un enchaînement, par `docs/agents/agent-check.md`, qui lui fait vérifier son changement dans le produit lancé avant de le livrer ;
  - `code-review` par la ligne `Code review` du bloc `CLAUDE.md`, qui renforce l'axe Standards sur les noms et les ADR, et joint `grid-review` à toute revue que son appelant ne demande pas sans grilles (ADR 0001) ; `docs/agents/ticket-work.md` demande les revues de ticket sans grilles, et la consigne de livraison lance `grid-review` une fois par enchaînement ;
  - `domain-modeling` par `docs/agents/domain.md`, et par `docs/agents/domain-docs.md`, qui lui fait garder pour la spec de changement les termes et les ADR qu'elle tranche pendant un grilling ;
  - `grilling` par `docs/agents/question-rounds.md`, qui fige les questions posées en tours, quel que soit le skill qui les pose ;
  - `triage` par `docs/agents/triage-labels.md`, et par `docs/agents/autonomous-triage.md`, qui la fait trier seule, sans attendre l'humain ni le cuisiner ;
  - `pr` par ce que `docs/agents/delivery.md` et `docs/agents/ticket-work.md` demandent au corps de la PR.
- **Ajoutées** : `grid-review` (les trois points d'accroche), `rework-pr`, `guided-review` et `writing-functional-specs`. Aucune ne reprend un nom court de Matt : entre deux plugins, ce nom va au premier activé.
- Le ticket reste celui de Matt. La conception vit dans la spec de changement, que `/implement-spec` donne à chaque implémenteur. Un ticket plus riche obligerait à remplacer `/to-tickets`.
- Une consigne qui contredit une skill de Matt se vérifie par un spike, ou à son premier usage réel quand un échec s'y verrait tout de suite et ne coûterait qu'à défaire. La vérification est à refaire quand Matt fait évoluer la skill : une nouvelle version peut la défaire sans prévenir (ADR 0006).
- Les fichiers de `docs/agents/` que le plugin lit portent des noms anglais fixes : `grids.md`, `run.md`, `models.md`, `git-history.md`, `wayfinder.md`, `change-spec.md`, `delivery.md`, `ticket-work.md`, `agent-check.md`, `slicing.md`, `autonomous-triage.md`, `domain-docs.md`, `question-rounds.md`, `subagent-models.md`, `design-choices.md`.
- Une consigne qui complète une skill par un long texte vit dans un fichier de `docs/agents/`, et sa ligne du bloc dit quand le lire (ADR « Le bloc du plugin ne porte que des lignes, et le long texte d'une consigne vit dans `docs/agents/` »).
- Le fichier de consignes est `AGENTS.md`, que `CLAUDE.md` importe, et le « bloc `CLAUDE.md` » ci-dessus est le bloc du plugin, où qu'il vive (ADR « Les consignes du projet vivent dans `AGENTS.md`, que `CLAUDE.md` importe »).
