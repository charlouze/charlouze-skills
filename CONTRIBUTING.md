# Contribuer à charlouze-skills

## Développer le plugin

Les sessions ordinaires de ce dépôt utilisent le plugin de `main`, installé en portée utilisateur (`claude plugin install charlouze-skills@charlouze-skills`) : le dépôt ne le déclare pas, car une installation en portée projet garderait sa propre version, une par worktree. Pour essayer une skill sans la publier, lancer Claude Code sur le worktree où elle se développe :

```bash
claude --plugin-dir <chemin du worktree>
```

Pour cette session, la copie du worktree remplace le plugin installé, et le plugin de Matt, `mattpocock-skills`, reste chargé depuis son installation. Après une modification d'une skill ou du manifeste, `/reload-plugins` la prend en compte sans relancer la session.

Une skill se déclare dans `.claude-plugin/plugin.json`, sous `skills`, une ligne par skill (`"./skills/<nom>"`). Les dépendances du plugin, elles, sont déclarées dans l'entrée de `.claude-plugin/marketplace.json` : déclarées dans `plugin.json`, elles empêcheraient `--plugin-dir` de charger le plugin seul.

Codex a ses propres manifestes, écrits à la main : `.codex-plugin/plugin.json`, le manifeste du plugin, qui charge tout le dossier `skills/` et ne déclare pas de dépendance, et `.agents/plugins/marketplace.json`, sa marketplace. Chaque skill a de plus, dans son dossier, un `agents/openai.yaml` : `interface.display_name` et `interface.short_description` pour le sélecteur de skills de Codex et, pour une skill marquée `disable-model-invocation: true`, `policy.allow_implicit_invocation: false`, puisqu'une skill est réservée à l'humain sous les deux harnais ou sous aucun. Ce YAML garde la forme de ceux qui existent, une clé par ligne en retrait de deux espaces sous son bloc : la vérification des manifestes le lit par motifs.

Un script qu'une seule skill appelle vit dans son dossier, sous `scripts/`. Un script que plusieurs skills appellent vit dans `scripts/` à la racine du plugin. Chaque skill l'atteint par `<this skill's directory>/../../scripts/<script>` : le plugin s'installe en entier, et ce dossier, qu'aucune ligne de `plugin.json` ne déclare, n'est pas pris pour une skill.

Tout bloc de code nomme son langage, `text` à défaut : l'agent recopie le bloc de code tel quel, et bb met un bouton Run sur un bloc de code de shell. La CI le vérifie, par `.github/fence-languages.sh`. Une commande que l'humain lance lui-même, une skill la lui donne dans un bloc de code à part, ses valeurs remplies, jamais dans une phrase : balisé `bash` quand PowerShell la lit de même, sinon écrit dans la syntaxe du shell de sa machine et balisé d'après lui.

Les textes du plugin écrivent chaque commande d'une skill ou d'un plugin sous sa forme Claude Code, que la ligne `Commands` du bloc du plugin fait traduire : l'agent qui tourne sous un autre harnais en connaît la forme, et une commande mal traduite se voit tout de suite. Seules les commandes d'installation du README donnent aussi la forme Codex : l'agent ne pourrait pas deviner le nom des marketplaces sous Codex.

Dans le bloc du plugin, la ligne `Domain docs in change specs` ne s'appelle pas `Domain docs` : c'est déjà le titre d'une section du bloc de Matt. La ligne `Git history`, elle, résume la politique au lieu de seulement renvoyer à son fichier, pour que même une session qui n'a pas lu ce fichier ne réécrive pas une PR prête à relire.

## Validation

La CI lance `claude plugin validate .` sur chaque pull request. Elle échoue sur une erreur du manifeste, de la marketplace ou du frontmatter d'une skill, et sur tout avertissement autre que l'absence de `version` et le `CLAUDE.md` à la racine (filtre : `.github/untolerated-warnings.jq`). Pour vérifier en local :

```bash
claude plugin validate .
claude plugin validate . --json | jq -f .github/untolerated-warnings.jq
```

La seconde commande doit afficher `[]`.

La CI lance aussi la vérification des manifestes, `.github/manifests.sh`, depuis la racine du dépôt. Elle échoue, en nommant le fichier en cause, quand les manifestes Claude et Codex du plugin n'ont pas le même nom ou la même description, quand un dossier de `skills/` n'est pas déclaré dans `.claude-plugin/plugin.json` ou que celui-ci déclare un dossier absent, quand une skill n'a pas son `agents/openai.yaml` ou que celui-ci n'a pas `display_name` et `short_description`, quand `disable-model-invocation: true` et `allow_implicit_invocation: false` ne vont pas ensemble, et quand la marketplace Codex ne nomme pas le plugin ou ne pointe pas le dépôt que nomme `.claude-plugin/plugin.json`. Pour vérifier en local :

```bash
bash .github/manifests.sh
```

La CI lance enfin le garde-fou de taille du bloc du plugin, `.github/plugin-block-size.sh`, depuis la racine du dépôt. Il mesure le premier bloc de code sous le titre `## The block` de `skills/setup-charlouze-skills/claude-md-block.md`, ses lignes sans ses clôtures, et échoue au-delà de 4 096 octets, en donnant la taille et le seuil : une nouvelle consigne longue va dans un fichier de `docs/agents/`, ou relève le seuil en le justifiant dans sa PR (ADR 0011). Pour vérifier en local :

```bash
bash .github/plugin-block-size.sh
```

Les scripts ont leurs propres tests, ordinaires, sans modèle ni GitHub, écrits pour [bats](https://bats-core.readthedocs.io/) :

- ceux du script de finalisation, `skills/finalize-stack/scripts/finalize-stack.sh`, montent chacun un dépôt git local et son remote nu dans leur dossier temporaire, isolé de la configuration git du poste ;
- ceux du script de classement des consignes de la mise en place, `skills/setup-charlouze-skills/scripts/classify-instructions.sh`, montent de même un dépôt de plugin, son remote nu et un dépôt de projet ; le plugin installé, sans checkout, y est servi par le `gh` simulé ci-dessous, qui lit l'historique dans le remote nu ;
- ceux de la vérification des blocs de code, `.github/fence-languages.sh`, écrivent leurs fichiers Markdown dans leur dossier temporaire ; la CI, elle, lance cette vérification sur les fichiers Markdown du dépôt ;
- ceux de la vérification des manifestes, `.github/manifests.sh`, montent un plugin factice dans leur dossier temporaire, deux skills dont une réservée à l'humain ; la CI, elle, lance cette vérification sur le dépôt ;
- ceux du garde-fou de taille du bloc du plugin, `.github/plugin-block-size.sh`, écrivent un gabarit factice dans leur dossier temporaire ; la CI, elle, lance ce garde-fou sur le gabarit réel ;
- ceux du script qui lit la pile, `scripts/stack.sh`, ceux du script de la reprise, `skills/rework-stack/scripts/rework-stack.sh`, ceux du script de la revue guidée, `skills/guided-review/scripts/guided-review.sh`, ceux de la bibliothèque que ces trois scripts chargent, `scripts/pull-request.sh`, la lecture d'une PR et de ses échanges, la marque de l'agent et la ligne `🔀`, et ceux du script qui vérifie les liens de fermeture d'une pile finalisée, `skills/finalize-stack/scripts/closing-links.sh`, préparent chacun un monde JSON que sert un `gh` simulé, `scripts/fake-gh/gh`, placé en tête du `PATH` : il garde ce qu'on lui poste, et aucun test n'atteint le vrai `gh`. Leurs aides communes vivent à côté de lui, dans `scripts/fake-gh/helpers.bash`.

Le `package.json` de la racine fixe la version de bats ; il ne sert qu'au développement. Les tests demandent Node, et ce que demandent les scripts : `bash` (Git Bash sous Windows) ; `git` 2.41 ou plus récent pour la finalisation ; `jq` pour la vérification des manifestes, la lecture de la pile, la reprise, la revue guidée, les liens de fermeture et le classement des consignes. La CI ne les lance pas :

```bash
npm install
npm test
```
