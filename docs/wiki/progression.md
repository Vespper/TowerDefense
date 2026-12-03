# Fin de partie et progression

## Écran de fin

À la victoire comme à la défaite, un bilan s'affiche :
- vagues vaincues, vies gardées, ennemis tués, or gagné (primes, intérêts, bonus de vague et d'avance) ;
- durée (temps de jeu, pauses exclues) ;
- **tour la plus meurtrière** : celle qui a infligé le plus de dégâts réels (poison compris, sans compter les dégâts « en trop » sur un ennemi déjà achevé), avec son niveau, sa branche et ses victimes. Les tours vendues comptent aussi ;
- **score**, avec le record du mode ;
- **reliques** gagnées et total.

R ou le bouton « Rejouer » relance une partie.

## Score

`(vagues vaincues × 100 + ennemis tués × 5 + victoire : 500 + vies gardées × 40) × multiplicateur du mode`

## Reliques (monnaie de méta)

`(vagues vaincues + victoire : 5 + jusqu'à 5 selon la part de vies gardées) × multiplicateur du mode`

Exemple : victoire en Normal avec 15 vies sur 20 = 10 + 5 + 3 = **18 reliques**. Défaite à la vague 6 en Normal = 6 reliques.

| Mode | Multiplicateur (score et reliques) |
|---|---|
| Normal | × 1 |
| Difficile | × 1,5 |
| Cauchemar | × 2 |

Les reliques s'accumulent d'une partie à l'autre. Elles serviront à débloquer des **talents permanents** (prochaine étape). Le choix du mode affiche le total de reliques, les parties jouées et le record de chaque mode.

Formules : `scripts/meta/game_result.gd`. Sauvegarde : `user://profile.cfg` (`scripts/meta/profile.gd`).
