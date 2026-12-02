# Vagues

Les vagues partent seules : 20 s avant la première, puis 20 s après la fin des apparitions de la précédente, ou 3 s dès que le terrain est vide. On peut les lancer plus tôt contre 0,5 or par seconde gagnée. PV d'un ennemi = PV de l'archétype × multiplicateur de la vague × multiplicateur du mode × multiplicateur de la carte (`MapData.health_multiplier`, 0,85 sur la Fosse). Quand une vague n est vaincue : intérêts 3 % + bonus 10 + 2 × n . Élites : le joueur choisit leur corruption avant la vague (hasard sinon), la colonne « Élites » donne la corruption par défaut des données, qui n'est plus utilisée en jeu ; les tuer tous donne un stigmate de leur corruption.

« Type » : la corruption de la vague, ou son armure pour une vague neutre. Les fichiers sont `data/waves/wave_NN.tres`.

| # | Archétype | Type | Nombre | Intervalle (s) | × PV | PV par ennemi | Élites |
|---|---|---|---|---|---|---|---|
| 1 | Fantassin | Chair | 10 | 0,9 | 1,45 | 58 | — |
| 2 | Coureur | Chair | 10 | 0,7 | 1,81 | 45 | — |
| 3 | Fantassin | Carapace | 10 | 0,9 | 2,27 | 91 | — |
| 4 | Volant | Spectre | 10 | 0,9 | 2,83 | 85 | — |
| 5 | Horde | Chair | 24 | 0,3 | 3,54 | 50 | 1 × Champion Cendre (177 PV) |
| 6 | Soigneur | Spectre | 12 | 0,9 | 4,43 | 199 | — |
| 7 | Colosse | Carapace | 8 | 1,4 | 5,53 | 664 | 2 × Champion Abîme (277 PV) |
| 8 | Coureur | Spectre | 16 | 0,5 | 6,91 | 173 | — |
| 9 | Volant | Chair | 14 | 0,8 | 8,64 | 259 | 2 × Champion Ferveur (432 PV) |
| 10 | Seigneur | Carapace | 1 | 1 | 2,38 | 2142 | — |
| 11 | Horde | Carapace | 36 | 0,25 | 11,43 | 160 | 3 × Champion Pourriture (572 PV) |
| 12 | Fantassin | Démence | 18 | 0,6 | 13,14 | 526 | — |
| 13 | Soigneur | Chair | 16 | 0,7 | 15,11 | 680 | 3 × Champion Os (756 PV) |
| 14 | Volant | Cendre | 18 | 0,6 | 17,38 | 521 | — |
| 15 | Colosse | Ferveur | 12 | 1 | 19,98 | 2398 | — |
| 16 | Coureur | Carapace | 22 | 0,45 | 22,98 | 575 | 4 × Champion Démence (1149 PV) |
| 17 | Horde | Pourriture | 44 | 0,22 | 26,43 | 370 | — |
| 18 | Volant | Abîme | 22 | 0,5 | 30,39 | 912 | — |
| 19 | Fantassin | Os | 24 | 0,5 | 34,95 | 1398 | 4 × Champion Cendre (1748 PV) |
| 20 | Seigneur | Démence | 1 | 1 | 8,84 | 7956 | — |

Courbe de PV : × 1,45 à la vague 1, puis + 25 % par vague jusqu'à la 9 ; + 15 % par vague ensuite (vagues 11 à 20 pas encore calibrées, la partie s'arrête à 10). Boss (vagues 10 et 20) : 0,22 × la courbe. Le mode de difficulté multiplie encore les PV (voir [difficulte.md](difficulte.md)).

Repère (`tools/balance.sh`, mode Normal, joueur automatique qui laisse partir les vagues seules) : victoire avec 14 vies sur 20 ; en lançant chaque vague dès que possible, défaite à la vague 10. Sans rien construire : défaite à la vague 2.
