# Les consignes du projet vivent dans `AGENTS.md`, que `CLAUDE.md` importe

Le fichier de consignes d'un projet est `AGENTS.md` à la racine : il porte le bloc de Matt, `## Agent skills`, et le bloc du plugin, `## charlouze-skills`, et `CLAUDE.md` l'importe par une ligne `@AGENTS.md`. Codex ne lit que `AGENTS.md`, Claude Code ne lit que `CLAUDE.md` et ce qu'il importe : une seule source, que les deux harnais lisent, rend le flux à un projet mené tantôt sous l'un, tantôt sous l'autre. La mise en place déplace les deux blocs, avec le oui de l'humain, et refond dans `AGENTS.md` tout `## Agent skills` revenu dans `CLAUDE.md` : la mise en place de Matt édite `CLAUDE.md` dès qu'il existe, et y ajoute un bloc quand elle n'y trouve pas le sien. Le « bloc `CLAUDE.md` » des ADR précédentes est le bloc du plugin, où qu'il vive.

## Considered Options

- **Garder la règle de Matt** (`CLAUDE.md`, sinon `AGENTS.md`) et laisser chaque projet choisir son harnais : un projet mené sous les deux en perd un.
- **Écrire les blocs dans les deux fichiers** : deux copies à tenir d'accord, qu'une retouche dans l'une fait diverger, et que le script de classement devrait comparer entre elles.
- **Demander à Matt** que sa mise en place suive l'import : écarté par l'humain ; la refonte à chaque relance suffit, et ne dépend de personne.

## Consequences

- Un projet installé n'est lisible par Codex qu'après une relance de la mise en place qui déplace ses blocs. Tant que l'humain refuse le déplacement, `CLAUDE.md` reste son fichier de consignes, sous Claude Code seulement.
- Une relance de `/setup-matt-pocock-skills` recrée un `## Agent skills` dans `CLAUDE.md` ; il reste à côté de celui d'`AGENTS.md` jusqu'à la relance suivante de cette mise en place, qui le refond.
- Ce que l'humain a écrit lui-même dans `CLAUDE.md`, hors des deux blocs, y reste, et Codex ne le lit pas.
- Le fichier de la mise en place qui porte le gabarit du bloc garde son nom, `claude-md-block.md` : le script de classement le relit à chaque ancien commit du plugin.
