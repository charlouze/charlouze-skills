# Le bloc du plugin ne porte que des lignes, et le long texte d'une consigne vit dans `docs/agents/`

Le bloc du plugin ne porte que des lignes. Une consigne qui complète une skill par un long texte vit dans un fichier de `docs/agents/` que la mise en place pose et tient à jour, et sa ligne du bloc dit quand le lire : la livraison en pile, le découpage, le triage, les domain docs dans la spec de changement et la règle des modèles des sous-agents. Codex ne lit que les 32 Kio premiers des fichiers de consignes du projet et tronque la suite sans prévenir ; le bloc du plugin en pesait près de 31 Ko, et ses sections, en fin de bloc, disparaissaient sous Codex dès que le bloc de Matt et les règles du projet s'y ajoutaient. Un fichier lu à la demande ne coûte du contexte qu'à la session dont la skill le lit, et laisse au projet la place de ses propres règles. Une ligne qui renvoie à un fichier a fait ses preuves : `docs/agents/change-spec.md` complète ainsi `/to-spec` depuis l'ADR 0004.

## Considered Options

- **Réécrire les sections plus court, dans le bloc** : chaque clause répond à un échec vu en usage, et une prose comprimée ne se vérifie pas sans rejouer ces usages ; le bloc grossirait encore à la prochaine consigne.
- **Mettre ces textes dans le plugin, hors du projet** : les skills de Matt ne les liraient pas, et le chemin du plugin dans son cache diffère d'un harnais à l'autre.
- **Garder la ligne `Models` dans le bloc** : `docs/agents/models.md` est une déclaration, que la mise en place ne met jamais à jour ; sa règle ne pouvait aller que dans un fichier de `docs/agents/` à elle, ou rester dans le bloc pour 2 Ko de plus.

## Consequences

- Un sous-agent ne reçoit plus ces consignes avec le fichier de consignes : l'orchestrateur d'une livraison en pile donne à chaque sous-agent qu'il lance les seuls chemins que son rôle demande, à lire avant tout : `docs/agents/layer.md` et `docs/agents/agent-check.md` à un implémenteur ; les mêmes et les clauses `Stack corrections` et `Main repository` de `docs/agents/stacked-delivery.md` au correcteur de pile ; aucun de ces fichiers à l'exploration, dont le prompt suffit. La consigne entière, donnée à tous, coûtait près de 23 Ko de lecture par couche, dont un tiers servait. `docs/agents/layer.md` n'a donc pas de ligne dans le bloc, seule exception à la règle : l'orchestrateur dit quand le lire, et une ligne le ferait lire à des sessions qui ne construisent pas de couche.
- Une skill du plugin qui cite une de ces consignes la nomme par son fichier, sans repli : dans un projet mis en place avant, l'ancienne section, toujours chargée avec le fichier de consignes, la porte encore. Une clause déplacée d'un fichier à un autre fait exception, car l'ancien fichier n'est pas chargé : la skill qui la cite nomme l'ancien fichier comme repli.
- Un test de la CI échoue quand le bloc du gabarit dépasse 4 Kio : une nouvelle consigne longue va dans un fichier de `docs/agents/`, ou relève le seuil en le justifiant dans sa PR.
- Un projet installé garde ses sections jusqu'à la relance de la mise en place, qui retire celles qu'aucun humain n'a retouchées, pose les fichiers et soumet à l'humain une section retouchée.
