# charlouze-skills

Plugin de skills d'ingénierie qui se pose par-dessus celui de Matt Pocock, pour des projets produit et jeu vidéo.

## Language

**Contexte** (*Context*) :
Une partie du domaine métier d'un projet, avec son propre langage, son glossaire et sa spec fonctionnelle. C'est le *bounded context* du DDD.
_Avoid_ : module (réservé au code : une unité derrière une interface)

**Carte des contextes** (*Context map*) :
La liste des contextes d'un projet, avec le sous-domaine de chacun et les relations entre eux.
_Avoid_ : carte (seul : c'est déjà la carte d'un wayfinder), GLOSSARY-MAP (le nom du fichier)

**Sous-domaine** (*Subdomain*) :
Ce qu'un contexte apporte au projet, de l'un de trois types : cœur (ce qui distingue le projet), support (nécessaire sans le distinguer) ou générique (ce qu'on pourrait prendre tout fait).
_Avoid_ : classe (réservé au code), catégorie

**Relation** (*Relationship*) :
Le lien d'un contexte aval avec le contexte amont auquel il emprunte des termes. Elle est `conformiste` quand l'aval reprend ces termes et leur sens, et `traduction` quand il les nomme à sa façon et les convertit à la frontière.
_Avoid_ : dépendance, intégration

**Spec fonctionnelle** (*Functional spec*) :
Le document vivant d'un contexte, qui énonce au présent les règles que tient son comportement sur `main`. Ce qui n'est pas livré n'y figure pas.
_Avoid_ : spec (seul), spec vivante, PRD

**Spec de changement** (*Change spec*) :
La description d'un changement à venir, telle que la produit `/to-spec`, parente de ses tickets. Elle cesse de servir une fois le changement livré.
_Avoid_ : spec (seul), PRD ; à ne pas confondre avec un lot, l'autre ticket parent

**Spec de changement prévue** (*Planned change spec*) :
Le sous-ticket d'une carte `/wayfinder` qui tient la place d'une spec de changement à écrire. `/to-spec` l'écrit dans ce même ticket, qui devient alors la spec de changement.

**Ticket d'origine** (*Origin ticket*) :
Un ticket dont est parti le travail d'une spec de changement. `/to-spec` écrit la spec de changement dans le premier, et ferme comme doublons les autres du même sujet.
_Avoid_ : ticket source, ticket de départ

**Ticket** (*Ticket*) :
Une issue qu'un agent peut prendre et que ferme la PR qui la livre : une tranche d'une spec de changement, telle que la produit `/to-tickets`, qui nomme les blocs de l'écart qu'elle transcrit, les ADR qu'elle écrit et les choix validés qu'elle applique, ou une issue isolée, comme une dérive.
_Avoid_ : story, US

**Lot** (*Lot*) :
Un ticket parent qui regroupe des tickets hors de toute spec de changement, sur un seul thème que l'humain testera, et que `/implement` livre dans une seule PR.
_Avoid_ : groupe, paquet

**Feuille de route** (*Roadmap*) :
Le pense-bête d'un projet : une issue toujours ouverte qui dit son objectif et les issues qui y mènent, dans l'ordre.
_Avoid_ : classement, file

**Objectif** (*Objective*) :
Ce que le projet cherche à atteindre ensuite, convenu avec l'humain, et à quoi on le voit atteint.
_Avoid_ : cap, vision

**Chemin** (*Path*) :
Les issues de la feuille de route qui mènent à l'objectif, dans l'ordre, chacune avec sa raison et ce qu'elle attend.
_Avoid_ : classement

**Écart** (*Delta*) :
Ce qu'une spec de changement change à la spec fonctionnelle et au glossaire d'un contexte, ou à la carte des contextes, sous forme de blocs.
_Avoid_ : delta de spec

**Bloc** (*Block*) :
Le texte exact d'un changement à un paragraphe d'une spec fonctionnelle ou d'un glossaire, à recopier mot pour mot.

**Dérive** (*Drift*) :
Un code de `main` qui contredit la spec fonctionnelle de `main`, ou un comportement de `main` qu'aucune spec fonctionnelle ne décrit.

**Violation** (*Violation*) :
Une dérive où le code contredit la spec fonctionnelle.

**Lacune** (*Gap*) :
Ce qu'aucune spec fonctionnelle ne décrit : un comportement du code, ou une intention, voulue ou encore à décider.
_Avoid_ : écart, trou

**Grille** (*Grid*) :
Une skill d'évaluation qu'un projet déclare à un ou plusieurs points d'accroche, sur une zone de code. Chacune des remarques qu'elle rend est corrigée, justifiée ou soumise à l'humain ; en revue d'enchaînement, elle écarte et compte celles qui ne méritent pas une correction. Sa note, si elle en donne une, ne fait qu'informer.
_Avoid_ : standard, checklist

**Point d'accroche** (*Hook point*) :
Une étape du flux où un projet branche ses grilles : la spec, la conception ou la revue.
_Avoid_ : hook (seul), étape

**Tronc** (*Trunk*) :
La branche que vise une PR, et où elle est fusionnée.
_Avoid_ : base, main

**Branche d'intégration** (*Integration branch*) :
La branche où un enchaînement pose un à un les commits de ses tickets, et que porte sa PR.
_Avoid_ : branche du lot, pile ; à ne pas confondre avec le tronc, où sa PR est fusionnée

**Approbation** (*Approval*) :
Le verdict que porte une PR, d'après la dernière revue de chacun de ses relecteurs : approuvée, changements demandés, ou aucun.
_Avoid_ : validation, accord

**Enchaînement** (*Run*) :
La passe où l'agent livre seul un ou plusieurs tickets dans une seule PR : ceux d'une spec de changement, par `/implement-spec`, ou au moins deux que l'humain nomme, un par un ou par leur lot, ou un seul qu'il relance, par `/implement`.
_Avoid_ : série, boucle ; à ne pas confondre avec un lot, que l'enchaînement livre

**Revue de ticket** (*Ticket review*) :
La revue des commits d'un ticket d'un enchaînement avant qu'ils soient poussés sur la branche d'intégration, par les axes Standards et Spec, sans grille.
_Avoid_ : revue de couche, revue rapide

**Revue d'enchaînement** (*Run review*) :
La passe où les grilles jugent une fois, en fin d'enchaînement, le diff de tous les tickets qu'il a livrés.
_Avoid_ : revue de pile, revue poussée, revue finale ; à ne pas confondre avec la revue guidée, celle de l'humain

**Relevé de conception** (*Design survey*) :
La passe où un sous-agent cherche, une fois poussées les corrections de la revue d'enchaînement, les choix de conception des tickets livrés qu'aucun point d'attention ne déclare. Il recense, sans juger.
_Avoid_ : revue de conception, inventaire ; à ne pas confondre avec la conception, le point d'accroche des grilles

**Correcteur d'enchaînement** (*Run fixer*) :
Le sous-agent qui corrige ce que la revue d'enchaînement a rendu, et fond dans les commits qu'elles visent ses corrections et celles que les implémenteurs ont poussées.
_Avoid_ : correcteur de pile, implémenteur (celui d'un ticket)

**Fondre** (*Fold*) :
Réunir une correction et le commit qu'elle vise en un seul commit, sans changer le contenu final d'aucun fichier.
_Avoid_ : finaliser, squasher (réduire une PR à un seul commit)

**Bloqueur** (*Blocker*) :
Un ticket qui doit être poussé avant qu'un autre démarre : natif quand il est déclaré sur l'issue, déduit quand l'enchaînement de `/implement` le tire des tickets et du code.
_Avoid_ : dépendance, prérequis

**Choix de conception** (*Design choice*) :
Un choix de structure qu'un autre module que celui qui le porte doit connaître ou dont il dépend, et auquel il existait une autre solution crédible. Le fichier d'une consigne ou une skill y compte comme un module.
_Avoid_ : décision technique, détail d'implémentation

**Choix validé** (*Validated choice*) :
Un choix de conception d'une spec de changement que l'humain a accepté avant sa publication, et qu'elle numérote.
_Avoid_ : choix approuvé (l'approbation est celle d'une PR), décision validée

**Point d'attention** (*Point of attention*) :
Ce que l'agent soumet au jugement du relecteur dans une PR : tout choix de conception, un endroit où, en lisant le diff seul, il pourrait passer à côté de quelque chose ou ne pas être d'accord, ou une décision que l'agent a prise sans l'humain, avec sa raison et ce qu'elle coûte si elle est fausse. Il est ancré quand il porte sur une plage d'une ou de plusieurs lignes d'un fichier du diff, libre sinon. Approuver la PR le tranche.
_Avoid_ : arbitrage, décision à trancher, remarque, note de revue

**Vérification par l'agent** (*Agent check*) :
La passe où l'agent lance le produit avec son changement, sans toucher à l'instance que l'humain emploie ni à ses données, et y vérifie lui-même ce que les tests ne prouvent pas.
_Avoid_ : vérification (seul), essai, test, recette ; à ne pas confondre avec la phase de vérification, où l'humain vérifie

**Vérification manuelle** (*Manual check*) :
Ce que l'humain vérifie à la main sur une PR, parce que l'agent n'a pas pu le vérifier lui-même, avec la raison.
_Avoid_ : test manuel, recette

**Reprise** (*Rework*) :
La passe où l'agent traite les éléments en attente d'une PR et son conflit avec le tronc, puis la rend prête à relire, ses corrections fondues dans les commits qu'elles visent.
_Avoid_ : correction (c'est un `fixup!`), retours

**Élément en attente** (*Pending element*) :
Ce que la reprise doit traiter : un fil de revue non résolu, un corps de revue ou un commentaire de PR, posé par un autre que l'agent sur une PR qui n'est pas approuvée, et auquel l'agent n'a pas encore répondu. Seul l'humain résout un fil.
_Avoid_ : fil en attente (un fil n'en est qu'un genre), commentaire non traité, retour ouvert

**Verdict** (*Verdict*) :
Ce que l'humain statue, en revue guidée, sur un élément : l'accepter, ou ce qu'il faut changer.
_Avoid_ : avis (celui de l'agent), décision

**En suspens** (*Deferred*) :
Le verdict qui reporte un élément, que l'agent reposera.
_Avoid_ : ignoré, sauté

**Reportée** (*Postponed*) :
Le verdict d'une vérification manuelle à refaire à la revue guidée suivante. Sa case reste non cochée, et elle n'empêche pas la soumission.
_Avoid_ : en suspens (reposé dans la même revue), sautée

**Revue guidée** (*Guided review*) :
La passe de revue que l'humain mène en session avec l'agent sur les éléments d'une PR, en une phase de lecture puis une phase de vérification, et dont l'agent poste les verdicts sous le nom de l'humain, en une seule review, et qui fusionne la PR quand cette review l'approuve.
_Avoid_ : walkthrough, débrief

**Élément** (*Review item*) :
Ce que la revue guidée soumet au verdict de l'humain : un point d'attention, un fil de l'humain auquel une reprise a répondu, ou une vérification manuelle.
_Avoid_ : item ; à ne pas confondre avec un élément en attente, ce que traite la reprise

**Avis** (*Opinion*) :
Ce que l'agent pense d'un élément en revue guidée, et pourquoi.
_Avoid_ : recommandation

**Verdict proposé** (*Proposed verdict*) :
Le verdict que l'agent propose pour un élément, et que l'humain adopte d'un « oui ».
_Avoid_ : recommandation

**Élément trivial** (*Trivial item*) :
Un élément que l'agent propose d'accepter après avoir vérifié dans le diff ce qu'il dit, et qu'aucune exclusion de la revue guidée ne fait présenter en entier ; il tient en une ligne avec la raison, et l'humain l'accepte en ne le rouvrant pas. Un choix de conception ne l'est que si les ADR acceptées ou les choix validés que nomme son en-tête le couvrent en entier. Est acceptée une ADR du tronc, ou une que la PR écrit parce que sa spec de changement la donne.
_Avoid_ : élément mineur, évident

**Phase de lecture** (*Reading phase*) :
La première phase d'une revue guidée : les éléments que l'humain juge sur le diff, les triviaux d'abord, puis les points d'attention et les fils de l'humain auxquels une reprise a répondu.
_Avoid_ : phase de revue

**Phase de vérification** (*Checking phase*) :
La seconde phase d'une revue guidée, ouverte quand chaque élément de la phase de lecture a un verdict : les vérifications manuelles, que l'humain fait dans les environnements de test que l'agent a préparés.
_Avoid_ : phase de test

**Plan de test** (*Test plan*) :
Ce qui ouvre la phase de vérification : les environnements de test que l'agent préparera, et l'ordre des vérifications manuelles dans chacun. L'agent ne prépare rien pour ces vérifications avant que l'humain l'accepte.
_Avoid_ : plan de vérification

**Environnement de test** (*Test environment*) :
Ce que l'agent prépare et lance en revue guidée, au dernier commit de la PR revue, pour que l'humain y fasse des vérifications manuelles ou y essaie ce qu'il veut.
_Avoid_ : banc de test, env

**Soumission** (*Submission*) :
La review que la revue guidée poste sur une PR, montrée à l'humain avant qu'il ne la fasse poster.
_Avoid_ : envoi (celui des verdicts)

**Enjeu** (*Stake*) :
Ce qui se joue sur un élément : ce que coûte un mauvais verdict.
_Avoid_ : contexte, impact

**Adoption** (*Adoption*) :
La passe qui décrit dans sa spec fonctionnelle tout ce que fait déjà un contexte, depuis ses documents ou l'humain.
_Avoid_ : migration, rétro-spec

**Mise en place** (*Setup*) :
La passe qui prépare un dépôt pour le plugin : ses consignes, ses déclarations et ses réglages. Elle ne crée aucun contexte.
_Avoid_ : onboarding, installation

**Consigne** (*Instruction*) :
Un texte du plugin que la mise en place écrit dans un projet pour compléter une skill : une ligne du bloc du plugin, une section taguée d'un fichier de Matt, ou un fichier de `docs/agents/` comme la politique d'historique git ou la livraison d'un enchaînement. Le bloc qu'a écrit une ancienne version de la mise en place porte aussi des sections, que sa relance retire. Une consigne suit le plugin tant qu'aucun humain ne l'a retouchée.
_Avoid_ : bloc (seul, réservé à l'écart ; le bloc du plugin est sa partie du fichier de consignes, qui porte des consignes et une déclaration), bloc `CLAUDE.md`, section (seul)

**Fichier de consignes** (*Instructions file*) :
Le fichier d'un projet que lisent les harnais, et qui porte le bloc `## Agent skills` qu'écrit la mise en place de Matt, puis le bloc du plugin : celui qui porte le bloc du plugin, `AGENTS.md` d'abord ; sans bloc, celui qui porte `## Agent skills`, `AGENTS.md` d'abord ; sinon `CLAUDE.md`. La mise en place en fait `AGENTS.md`, que `CLAUDE.md` importe.
_Avoid_ : CLAUDE.md (seul), mémoire, prompt

**Bloc du plugin** (*Plugin block*) :
La partie du fichier de consignes que le plugin possède, sous le titre `## charlouze-skills` : ses lignes, dont la langue des documents et la version de la mise en place. Une ligne qui complète une skill par un long texte dit quand lire le fichier de `docs/agents/` qui le porte. La mise en place l'écrit et le tient à jour ; l'humain peut le retoucher.
_Avoid_ : bloc `CLAUDE.md`, bloc (seul, réservé à l'écart)

**Retouche** (*Edit*) :
Un changement qu'un humain a fait à une consigne dans son projet. Une consigne retouchée ne suit plus le plugin sans son accord.
_Avoid_ : modification, personnalisation

**Déclaration** (*Declaration*) :
Un choix du projet que le plugin lit : la langue des documents, les grilles, les zones réservées, les modèles des subagents.
_Avoid_ : réglage (réservé aux réglages de Claude Code et de GitHub)

**Harnais** (*Harness*) :
L'outil qui fait tourner l'agent et charge le plugin : Claude Code ou Codex. Le flux marche sous l'un comme sous l'autre, pour un même projet.
_Avoid_ : agent (le modèle qui travaille), client, IDE

**Flag** (*Feature flag*) :
Un interrupteur qui garde hors de portée des utilisateurs un comportement livré mais incomplet, jusqu'à son ticket de levée. Un changement dont chaque ticket tient seul n'en a pas.
_Avoid_ : toggle, bascule

**Phrase de garde** (*Gating sentence*) :
La règle d'une spec fonctionnelle qui place un comportement derrière un flag, avec son défaut et, s'il survit à sa spec de changement, sa condition de levée.
