# Wiki du contenu

Catalogue de tout ce qui existe dans le jeu, avec ses chiffres. La source de vérité reste `data/*.tres` : quand on change un `.tres`, on met à jour sa ligne ici dans la même PR.

| Page | Contenu | Données |
|---|---|---|
| [corruptions.md](corruptions.md) | Corruptions, cycle des forces, stigmates | `scripts/data/element.gd`, `data/rules.tres` |
| [tours.md](tours.md) | Tours de base et de corruptions, stats, améliorations | `data/towers/` |
| [ennemis.md](ennemis.md) | Archétypes d'ennemis | `data/enemies/` |
| [vagues.md](vagues.md) | Les 20 vagues (10 jouées pour l'instant) | `data/waves/` |
| [progression.md](progression.md) | Écran de fin, score, records, reliques (monnaie de méta) | `scripts/meta/` |
| [cartes.md](cartes.md) | Cartes, chemins, terres corrompues, ruines | `data/maps/` |
| [batisseur.md](batisseur.md) | Le bâtisseur | `data/builder.tres` |
| [difficulte.md](difficulte.md) | Modes de difficulté (Normal, Difficile, Cauchemar) | `data/difficulty/` |

Repères : une case = 40 px. Règles générales (`data/rules.tres`) : 1 stigmate au départ (or et vies : selon le mode de difficulté, voir [difficulte.md](difficulte.md)) ; première vague après 20 s, puis 20 s après la fin des apparitions de la précédente (3 s si le terrain est vide), lancement anticipé à 0,5 or par seconde gagnée ; fin de vague n : intérêts 3 % + bonus 10 + 2 × n, stigmate de leur corruption quand tous les élites choisis d'une vague sont tués (+15 % de dégâts si elle est déjà débloquée), partie limitée aux 10 premières vagues (`wave_limit`) ; revente 75 % ; 3 niveaux de tour.
