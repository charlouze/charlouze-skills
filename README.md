# charlouze-skills

Plugin de skills d'ingénierie pour Claude Code et Codex, qui se pose par-dessus [`mattpocock-skills`](https://github.com/mattpocock/skills) pour des projets produit et jeu vidéo. Il complète le flux de Matt par des consignes, sans le remplacer (voir [l'ADR 0004](docs/adr/0004-completer-matt-par-consignes.md)). Le dépôt est à la fois le plugin et sa marketplace.

## Le flux

```mermaid
flowchart TD
    idee(["Une idée de changement"]) --> taille{"Tient-il en une session ?"}
    taille -- oui --> grill["/grill-with-docs"]
    taille -- non --> wayfinder["/wayfinder"]
    grill --> spec["/to-spec"]
    wayfinder --> spec
    spec --> blocs(["Relire les blocs"])
    blocs --> tickets["/to-tickets"]
    tickets --> enchainement["/implement-spec"]
    enchainement --> relecture(["Relire la PR"])
    triage["/triage"] --> issues(["Des issues prêtes pour l'agent"])
    issues --> implement["/implement"]
    implement --> relecture
    existant(["Un projet qui a déjà du code"]) --> adoption["/adopt-context"]
    adoption --> relecture
    relecture --> guidee["/guided-review"]
    guidee -- "des demandes" --> reprise["/rework-pr"]
    guidee -- "approuvée" --> fusionnee(["PR fusionnée"])
    relecture -- "des commentaires" --> reprise
    reprise --> relecture
    relecture -- "un conflit avec le tronc" --> reprise
    relecture -- "approuvée à la main" --> fusion(["Fusionner la PR"])
    fusion --> fusionnee

    classDef completee stroke-dasharray:6 4,stroke-width:2px
    classDef ajoutee stroke-width:4px
    class wayfinder,spec,tickets,enchainement,triage,implement completee
    class adoption,guidee,reprise ajoutee
```

Forme arrondie : une étape de l'humain ; rectangle : une commande que l'humain lance et que l'agent mène. Pour les rectangles, trait pointillé : une skill de Matt que le plugin complète ; trait épais : une skill que le plugin ajoute ; trait fin : une skill de Matt telle quelle.

Les commandes du flux s'écrivent ici sous leur forme Claude Code ; l'agent vous les donne dans la forme de son harnais ([consigne](skills/setup-charlouze-skills/claude-md-block.md)).

- **`/grill-with-docs`**, quand le changement tient en une session (le cas par défaut) : la skill de Matt ; `domain-modeling`, qu'elle appelle, challenge les termes et propose les ADR, mais le grilling ne laisse rien d'écrit : il finit sur la liste des termes et des ADR tranchés, que `/to-spec` reprend ; une question posée n'y bouge plus ([consigne](skills/setup-charlouze-skills/domain-docs.md), [consigne des tours](skills/setup-charlouze-skills/question-rounds.md)).
- **`/wayfinder`**, quand il est trop gros pour une session et encore flou : la skill de Matt, dont la carte de décisions mène à une ou plusieurs specs de changement ; dès que leur découpage est connu, chacune a son ticket, une spec de changement prévue, sous-ticket de la carte bloqué par les décisions qu'elle attend, que `/wayfinder` tient à jour sans jamais le prendre, et une décision qui touche une spec de changement déjà écrite est signalée sur son ticket ; chaque ticket se ferme avec son motif ; ses grillings ne laissent rien d'écrit, et chaque ticket de grilling porte dans le commentaire qui le résout les termes et les ADR tranchés, que `/to-spec` reprend ; une question posée n'y bouge plus ([consigne](skills/setup-charlouze-skills/wayfinder.md), [motifs de fermeture](skills/setup-charlouze-skills/matt-files.md#closing-reasons), [consigne des termes et des ADR](skills/setup-charlouze-skills/domain-docs.md), [consigne des tours](skills/setup-charlouze-skills/question-rounds.md)).
- **`/to-spec`** : les contextes touchés, l'écart en blocs, l'encart `ADRs` (le texte de chaque ADR nouvelle ou amendée), les choix de conception à valider, les risques et les grilles, puis la publication sous le label `change-spec` ; lancée sur une spec de changement prévue, `/to-spec <ticket>`, elle part de la carte et de ses décisions, et publie dans ce ticket, même si la carte continue ([consigne](skills/setup-charlouze-skills/change-spec.md), [choix de conception](skills/setup-charlouze-skills/design-choices.md)).
- **Relire les blocs**, par l'humain : la spec de changement n'est publiée qu'une fois ses blocs, ses ADR, ses choix de conception et ses flags validés ([consigne](skills/setup-charlouze-skills/change-spec.md)).
- **`/to-tickets`** : chaque ticket nomme les blocs qu'il transcrit, les ADR qu'il écrit et les choix validés qu'il applique, et tient seul une fois fusionné ([consigne](skills/setup-charlouze-skills/slicing.md)).
- **`/implement-spec`** : une seule PR pour toute la spec de changement, en draft tant que l'enchaînement tourne ; chaque ticket est construit en parallèle, passé en revue de ticket, sans grilles, puis vérifié par l'agent dans le produit lancé, avant que ses commits soient poussés à leur tour sur la branche d'intégration, et déclare tous ses choix de conception ; puis les grilles jugent l'enchaînement une fois, en revue d'enchaînement, et un seul correcteur d'enchaînement fond les corrections dans les commits fautifs ; puis le relevé de conception cherche les choix de conception que personne n'a déclarés, tous les points d'attention sont postés en une fois, et la PR passe prête à relire avant le rapport de fin ; les modifications que l'humain a dans le dépôt principal sont mises de côté sans question, puis remises à la fin ([consigne](skills/setup-charlouze-skills/delivery.md), [consigne de ticket](skills/setup-charlouze-skills/ticket-work.md), [consigne de vérification par l'agent](skills/setup-charlouze-skills/agent-check.md), [ADR 0012](docs/adr/0012-enchainement-parallele-une-seule-pr.md), [ADR 0008](docs/adr/0008-grilles-jugent-la-pile-une-fois.md)).
- **`/triage`**, lancée par l'humain, sans argument ou en nommant des tickets : trie seul ces tickets ou tous ceux à trier, sans attendre l'humain, et met en `needs-info`, avec des questions précises, ce qui demande sa préférence ; regroupe en lots les tickets prêts qui se recoupent sur un même thème, déclare un lot bloqué par les tickets qu'il attend et ferme les lots finis ; ferme chaque issue avec son motif ; n'écrit que des labels, des commentaires, des fermetures, des lots et leurs blocages ([consigne](skills/setup-charlouze-skills/autonomous-triage.md), [motifs de fermeture](skills/setup-charlouze-skills/matt-files.md#closing-reasons)).
- **`/implement`**, lancée par l'humain en nommant au moins deux tickets sans spec de changement (des dérives, des bugs, de petites améliorations), ou un lot seul, qui vaut ses sous-tickets ouverts, l'ordre de son corps tenant lieu d'ordre de nomination : une seule PR, ses tickets posés dans l'ordre que l'agent déduit, chacun vérifié, et ses choix de conception déclarés puis relevés, comme par `/implement-spec` ; quand le lot attend encore quelque chose, l'agent le montre et demande avant de démarrer ; les modifications du dépôt principal sont traitées comme par `/implement-spec` ; nommé seul, un ticket arrêté ou sorti d'une PR se relance de même, depuis sa branche ; hors d'un enchaînement, avec un seul autre ticket par exemple, `/implement` reste celui de Matt, et l'agent y vérifie en plus son changement dans le produit lancé avant de le livrer ([consigne](skills/setup-charlouze-skills/delivery.md), [consigne de ticket](skills/setup-charlouze-skills/ticket-work.md), [consigne de vérification par l'agent](skills/setup-charlouze-skills/agent-check.md), [ADR 0012](docs/adr/0012-enchainement-parallele-une-seule-pr.md)).
- **`/adopt-context`**, lancée par l'humain sur un projet qui a déjà du code : l'adoption donne à un ou plusieurs contextes leur spec fonctionnelle, leur glossaire et leur ligne de carte, tirés des documents ou de l'humain, jamais du code, et ouvre une PR d'adoption sans code, avec une issue par dérive ; rien de ce que l'humain doit trancher n'est écrit avant sa réponse, une règle qu'il corrige est auditée de nouveau, et ses questions ont la forme de celles de `grilling` et ne bougent plus une fois posées ([skill](skills/adopt-context/SKILL.md), [consigne des tours](skills/setup-charlouze-skills/question-rounds.md)).
- **Relire la PR**, par l'humain : elle signale ses points d'attention, chacun avec ses tickets, ancrés sur leur plage ou libres, en un seul classement où tous les choix de conception, même évidents, viennent en tête, juste après un « ne pas fusionner sans » ([consigne de ticket](skills/setup-charlouze-skills/ticket-work.md)) ; ceux qu'a trouvés le relevé de conception y figurent, et le disent ([consigne](skills/setup-charlouze-skills/delivery.md)) ; une fois prête à relire, la PR n'est ni réécrite ni complétée avant de repasser en draft ([politique d'historique git](skills/setup-charlouze-skills/git-history.md)).
- **`/guided-review`**, lancée par l'humain dans une nouvelle session, à la sortie d'un enchaînement ou d'une reprise : la revue guidée se fait en deux phases, au format strict ([ADR 0007](docs/adr/0007-revue-guidee-format-strict.md)). La phase de lecture lui présente les points d'attention et les réponses de la reprise à ses commentaires, avec ce qu'elle a changé, les triviaux en une ligne chacun, qu'il peut rouvrir, les autres, dont tout choix de conception que les ADR acceptées et les choix validés ne couvrent pas en entier, présentés en entier, avec l'avis de l'agent et un verdict proposé, et il rend ses verdicts dans l'ordre qu'il veut ; l'en-tête de chaque choix de conception le signale et nomme les ADR acceptées et les choix validés qu'il applique. La phase de vérification, qui s'ouvre d'emblée quand la PR n'a que des vérifications manuelles, commence par un plan de test : à son feu vert, l'agent prépare et lance les environnements de test, puis lui présente les vérifications manuelles, qu'il fait ou reporte. À tout moment jusqu'au compte rendu, l'humain peut aussi demander un environnement de test pour essayer ce qu'il veut, même sans vérification manuelle, et sans plan de test ; quand un environnement exige le dépôt principal, les modifications que l'humain y a sont mises de côté sans question, puis remises à la fin ([phase de vérification](skills/guided-review/checking-phase.md)). Puis l'agent lui montre la soumission, la poste sous son nom, en une seule review, quand il le dit, et, si cette review approuve la PR, la fusionne sous son identité une fois la CI passée, sauf si quelque chose la retient ; il finit par la suite : la reprise, ce qui a retenu la fusion, ou ce qui manque à l'approbation. Une PR en draft ou approuvée ne se revoit pas ([skill](skills/guided-review/SKILL.md)).
- **`/rework-pr`**, lancée par l'humain à la fin d'une passe de revue, ou quand la PR est en conflit avec le tronc, même approuvée : la reprise règle le conflit par un rebase, répond à chaque élément en attente, corrige, sort de la PR un ticket quand l'humain le demande, et fond ses corrections dans les commits qu'elles visent ; elle relit ses corrections par `code-review`, sans grilles, et vérifie dans le produit lancé ce qu'elles changent d'observable ; elle n'écrit une ADR que si un élément de revue le demande, et tient à jour les issues de dérive d'une PR d'adoption ; la PR ne repasse en draft que pour le push, puis redevient prête à relire, son historique déjà final, et la revue est redemandée ; les modifications que l'humain a dans le dépôt principal sont mises de côté sans question, puis remises à la fin ([skill](skills/rework-pr/SKILL.md), [politique d'historique git](skills/setup-charlouze-skills/git-history.md), [consigne de vérification par l'agent](skills/setup-charlouze-skills/agent-check.md)).
- **Fusionner la PR**, telle que l'humain l'a approuvée, en un merge commit : `/guided-review` le fait après une review qui approuve ; l'humain lance la commande lui-même quand il a approuvé la PR à la main, ou quand la revue guidée n'a pas pu la fusionner ([politique d'historique git](skills/setup-charlouze-skills/git-history.md), [ADR 0013](docs/adr/0013-pr-draft-a-l-agent-approuvee-fusionnee-telle-quelle.md)) :

  ```bash
  gh pr merge <PR> --merge
  ```

## Installation

```bash
claude plugin marketplace add anthropics/claude-plugins-official
claude plugin marketplace add charlouze/charlouze-skills
claude plugin install charlouze-skills@charlouze-skills
```

Le plugin s'installe en portée utilisateur, une fois pour tous vos projets : une installation en portée projet garderait sa propre version, une par worktree.

La première commande ne sert que si Claude Code ne connaît pas encore la marketplace de `mattpocock-skills`, dont le plugin dépend.

<details>
<summary>Codex</summary>

```bash
codex plugin marketplace add mattpocock/skills
codex plugin marketplace add charlouze/charlouze-skills
codex plugin add mattpocock-skills@mattpocock
codex plugin add charlouze-skills@charlouze-skills
```

Installez `mattpocock-skills` vous-même, puisque le manifeste Codex du plugin ne déclare pas de dépendance. Une marketplace que Codex connaît déjà se passe de sa commande.

</details>

Puis, dans une session du projet : `/setup-matt-pocock-skills`, puis `/setup-charlouze-skills`. La mise en place montre chaque changement avant de l'écrire, ne commite rien, se relance sans risque et finit par ce qui reste à faire. Relancez-la pour recevoir une nouvelle version du plugin : elle met à jour les consignes que personne n'a retouchées et `docs/agents/grids.md` tant qu'il est identique à un ancien défaut, et tranche avec vous les consignes que vous avez retouchées.

Le plugin n'a pas de version : chaque fusion sur `main` en fait une.

## Ce que le plugin apporte

| Skill | Ce qu'elle fait, ou ce que le plugin y change | Lancée par | Détail |
|---|---|---|---|
| `setup-charlouze-skills` | Prépare le dépôt : ses consignes, ses déclarations et ses réglages GitHub, dont `docs/agents/models.md`, le modèle et l'effort des subagents de grille et d'exploration. Avec le oui de l'humain, elle déplace le bloc de Matt et le bloc du plugin dans `AGENTS.md`, que `CLAUDE.md` importe, pour que Codex les lise aussi. Son rapport donne le fichier de vos consignes personnelles où déclarer une identité GitHub propre à l'agent. Relancée pour recevoir une nouvelle version du plugin, elle met à jour les consignes que personne n'a retouchées, repérées par le commit du plugin qu'elle a écrit, et `grids.md` tant qu'il est identique à un ancien défaut ; elle tranche avec l'humain les consignes qu'il a retouchées. | l'humain | [skill](skills/setup-charlouze-skills/SKILL.md), [consignes-fichiers](skills/setup-charlouze-skills/instruction-files.md), [fichier des modèles](skills/setup-charlouze-skills/models-file.md), [fichier des grilles](skills/setup-charlouze-skills/grids-file.md), [placement des blocs](skills/setup-charlouze-skills/place-blocks.md), [ADR 0009](docs/adr/0009-mise-en-place-met-a-jour-ses-consignes.md), [ADR 0010](docs/adr/0010-consignes-dans-agents-md.md) |
| `grid-review` | Juge par les grilles du projet un brouillon de spec de changement ou un diff, aux trois points d'accroche, et un brouillon d'adoption au point spec, avec le modèle que déclare le projet. Lit un diff fichier par fichier et dit ce qu'elle n'a pas lu ; sur le diff d'un enchaînement, ne rend que les remarques qui méritent une correction et compte les autres. | `/to-spec`, `/adopt-context`, `code-review`, la revue d'enchaînement de `/implement-spec` ou `/implement` | [skill](skills/grid-review/SKILL.md), [règle des modèles](skills/setup-charlouze-skills/subagent-models.md), [ADR 0001](docs/adr/0001-grilles-axe-de-revue-separe.md), [ADR 0008](docs/adr/0008-grilles-jugent-la-pile-une-fois.md) |
| `writing-functional-specs` | Donne la forme et les invariants d'une spec fonctionnelle. | `/to-spec`, `/adopt-context` | [skill](skills/writing-functional-specs/SKILL.md) |
| `new-ticket` | Crée un ticket depuis une idée ou un bug, en quelques secondes, sans explorer le code ni poser de questions, sauf si l'idée est incompréhensible ; montre le ticket ouvert qui dit déjà la même chose au lieu d'en créer un second ; laisse le nouveau à trier, mais quand un grilling suit, confie le ticket à l'humain, qu'il soit nouveau ou déjà ouvert. | l'humain, ou l'agent à sa demande | [skill](skills/new-ticket/SKILL.md) |
| `adopt-context` | Adopte des contextes d'un projet qui a déjà du code : leur spec fonctionnelle, leur glossaire et leur ligne de carte, puis une PR d'adoption et ses issues de dérive. | l'humain | [skill](skills/adopt-context/SKILL.md) |
| `rework-pr` | Reprend une PR après une passe de revue : règle son conflit avec le tronc, répond à chaque élément en attente, fond ses corrections dans les commits qu'elles visent, sort un ticket de la PR à la demande, vérifie ses corrections dans le produit lancé avant de les pousser et suit les issues de dérive d'une PR d'adoption. | l'humain | [skill](skills/rework-pr/SKILL.md), [sortir un ticket](skills/rework-pr/take-out.md), [consigne de vérification par l'agent](skills/setup-charlouze-skills/agent-check.md) |
| `guided-review` | Mène avec l'humain la revue d'une PR au format strict, en deux phases : la lecture des points d'attention et des réponses de la reprise, les triviaux en une ligne chacun, les autres, dont les choix de conception sans ADR acceptée ni choix validé qui les couvre, en entier, puis les vérifications manuelles, dans les environnements de test que l'agent prépare quand l'humain accepte le plan de test ; prépare aussi un environnement de test dès que l'humain en demande un ; recueille ses verdicts dans l'ordre qu'il veut, puis poste la soumission sous son nom, en une seule review, et fusionne la PR quand cette review l'approuve. | l'humain | [skill](skills/guided-review/SKILL.md), [phase de vérification](skills/guided-review/checking-phase.md) |
| `wayfinder` (Matt) | Donne à la carte un ticket par spec de changement à écrire, la spec de changement prévue, confié à l'humain et bloqué par les décisions qu'elle attend, le tient à jour à chaque décision, hors de la frontière et de la fin de la carte, et signale sur son ticket une décision qui touche une spec de changement déjà écrite ; ferme chaque ticket avec son motif. | l'humain | [consigne](skills/setup-charlouze-skills/wayfinder.md), [motifs de fermeture](skills/setup-charlouze-skills/matt-files.md#closing-reasons) |
| `to-spec` (Matt) | Ajoute à la spec de changement ses contextes, son écart en blocs, l'encart `ADRs` et ses risques, y reprend les termes et les ADR tranchés pendant le grilling, fait valider à l'humain ses choix de conception, qu'elle numérote, et la publie sous le label `change-spec`, qu'elle crée s'il manque ; lancée sur une spec de changement prévue, part de la carte et publie dans ce ticket. | l'humain | [consigne](skills/setup-charlouze-skills/change-spec.md), [choix de conception](skills/setup-charlouze-skills/design-choices.md) |
| `to-tickets` (Matt) | Fait nommer à chaque ticket les blocs qu'il transcrit et les choix validés qu'il applique, et confie chaque ADR à un seul ticket, qui l'écrit et la numérote. | l'humain | [consigne](skills/setup-charlouze-skills/slicing.md), [consigne de ticket](skills/setup-charlouze-skills/ticket-work.md) |
| `implement-spec` (Matt) | Livre la spec de changement dans une seule PR, chaque ticket en revue de ticket sans grilles et vérifié par l'agent dans le produit lancé, puis une revue d'enchaînement par les grilles, un correcteur d'enchaînement unique et un relevé de conception ; chaque ticket déclare tous ses choix de conception et n'écrit que les ADR que demande la spec de changement ; lance son exploration avec le modèle que déclare le projet. | l'humain | [consigne](skills/setup-charlouze-skills/delivery.md), [consigne de ticket](skills/setup-charlouze-skills/ticket-work.md), [consigne de vérification par l'agent](skills/setup-charlouze-skills/agent-check.md), [règle des modèles](skills/setup-charlouze-skills/subagent-models.md), [ADR 0012](docs/adr/0012-enchainement-parallele-une-seule-pr.md), [ADR 0008](docs/adr/0008-grilles-jugent-la-pile-une-fois.md) |
| `implement` (Matt) | Livre plusieurs tickets nommés, un lot nommé seul, ou un ticket seul arrêté ou sorti d'une PR, dans une seule PR, dans l'ordre qu'il déduit, comme `implement-spec`, mais son exploration garde le modèle de la session, et un ticket n'écrit que les ADR qu'il demande. Dans un enchaînement ou non, vérifie son changement dans le produit lancé avant de le livrer, et ne laisse à l'humain que ce qu'il n'a pas pu vérifier. | l'humain | [consigne](skills/setup-charlouze-skills/delivery.md), [consigne de ticket](skills/setup-charlouze-skills/ticket-work.md), [consigne de vérification par l'agent](skills/setup-charlouze-skills/agent-check.md), [règle des modèles](skills/setup-charlouze-skills/subagent-models.md), [ADR 0012](docs/adr/0012-enchainement-parallele-une-seule-pr.md) |
| `code-review` (Matt) | Renforce l'axe Standards, qui lit les ADR et les glossaires des contextes touchés et tient un par un face au glossaire les noms que le diff ajoute ou renomme ; joint l'axe Grilles de `grid-review` à chaque revue, sauf celles que leur appelant demande sans grilles. | l'humain, `/implement-spec` ou `/implement` | [consigne](skills/setup-charlouze-skills/claude-md-block.md) |
| `domain-modeling` (Matt) | Donne au glossaire et à la carte des contextes le format du plugin ; pendant un grilling, n'écrit rien et garde pour `/to-spec` les termes et les ADR tranchés. | `/grill-with-docs`, `/wayfinder` | [formats](skills/setup-charlouze-skills/matt-files.md), [consigne](skills/setup-charlouze-skills/domain-docs.md) |
| `grilling` (Matt) | Fige les questions posées en tours : une question posée ne bouge plus, une réponse la tranche, et une précision passe par une nouvelle question au tour suivant. Donne la même forme à toutes les questions posées en tours, celles d'`/adopt-context` comprises. | `/grill-with-docs`, `/wayfinder` | [consigne](skills/setup-charlouze-skills/question-rounds.md) |
| `triage` (Matt) | Trie seul les tickets en attente, met en `needs-info` ce qui demande l'humain, regroupe en lots les tickets prêts qui se recoupent, et ferme chaque issue avec son motif. | l'humain | [consigne](skills/setup-charlouze-skills/autonomous-triage.md), [dérives et motifs de fermeture](skills/setup-charlouze-skills/matt-files.md) |
| `pr` (Matt) | Dans un enchaînement, donne à la PR un seul corps, où chaque preuve, point et vérification nomme son ticket, et qui ferme tous les tickets livrés, puis leur parent quand ils le couvrent. Y ajoute les points d'attention libres, choix de conception avant les autres, au format que lit la revue guidée (tous ses points, sans identité propre), et les vérifications manuelles que l'agent n'a pas pu faire lui-même, avec la raison, les uns et les autres en cases à cocher ; *Evidence* dit ce que l'agent a vérifié. | `/implement-spec` ou `/implement` | [consigne de ticket](skills/setup-charlouze-skills/ticket-work.md), [consigne de vérification par l'agent](skills/setup-charlouze-skills/agent-check.md) |

Les grilles par défaut ([déclaration](skills/grid-review/default-grids.md)) sont des skills de wondelai, que le plugin ne requiert pas.

## Pour aller plus loin

- [Le glossaire](GLOSSARY.md), les termes du plugin.
- [Les ADR](docs/adr/), le pourquoi du flux.
- [Contribuer](CONTRIBUTING.md) : développer le plugin, le valider, lancer ses tests.
