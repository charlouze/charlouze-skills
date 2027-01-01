# La mise en place met à jour ses consignes, repérées par le commit du plugin

La mise en place ne garde plus pour l'humain tout ce qui est présent : une consigne du plugin qu'aucun humain n'a retouchée suit le plugin à chaque relance, et une retouche se tranche avec l'humain. Pour reconnaître une retouche, le bloc `CLAUDE.md` porte la ligne `Setup version`, le commit du plugin que la dernière mise en place a écrit : une consigne identique au texte du plugin à ce commit n'a pas été retouchée. Sans cette ligne, ou quand une consigne ne correspond pas à son commit, l'historique du plugin sert de secours : une consigne identique à l'une de ses anciennes versions n'a pas été retouchée. Sur six projets installés, aucune consigne n'avait été retouchée, et toutes celles qui différaient du plugin étaient anciennes : garder tout le présent laissait chaque projet en retard, sans retouche à protéger.

## Considered Options

- **Tout garder, comme avant** : aucune évolution du plugin n'atteignait un projet installé.
- **Un oui par consigne qui diffère, sans marqueur** (la piste de #140) : une question par consigne ancienne, alors que presque aucune n'est retouchée.
- **Une empreinte par consigne, dans un fichier du projet** : elle reconnaît une retouche sans réseau, mais donne un fichier de plus, illisible pour l'humain, et ne fournit pas le texte de départ qu'une fusion demande.
- **Les seuls commits du projet** : ils datent une retouche, mais ne disent pas si le texte installé venait déjà retouché.

## Consequences

- La mise en place a besoin de l'historique du plugin dès qu'un projet a des consignes : sans lui, elle abandonne. Une première installation ne le demande pas.
- `Setup version` n'avance qu'avec le oui de l'humain aux changements du plugin. Une consigne qu'il garde diffère alors de la nouvelle référence, et ne revient en question que quand le plugin la change de nouveau : son choix est retenu sans rien stocker de plus.
- Le bloc `CLAUDE.md` n'a plus à garder une section sous son titre pour atteindre les projets installés : une section renommée est retirée et la nouvelle ajoutée.
- Les déclarations, la langue, `run.md` et `models.md` restent le choix du projet. La mise en place propose seulement d'ajouter à `models.md` la ligne d'un rôle qui n'y est pas. `grids.md` suit le défaut tant qu'il lui est identique.
