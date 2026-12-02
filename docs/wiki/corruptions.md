# Corruptions

![Roue des corruptions](../design/img/corruptions.svg)

Cycle : **Ferveur > Démence > Abîme > Cendre > Os > Pourriture > Ferveur**. Une attaque fait × 2 à la corruption qu'elle bat et × 0,5 à celle qui la bat (`data/rules.tres`). Le Neutre (tours de base) n'a ni bonus ni malus, en attaque comme en défense. Les opposés de la roue (Ferveur ↔ Cendre, Démence ↔ Os, Abîme ↔ Pourriture) se font × 1 pour l'instant.

Dans le code, une corruption est un `Element.Type` (`scripts/data/element.gd`) et un stigmate est une « essence » (`Main.essences`).

| Corruption | Code | Couleur | Fort contre | Faible contre | Tour | Pourquoi elle bat la suivante |
|---|---|---|---|---|---|---|
| Ferveur | `FERVOR` | or terni | Démence | Pourriture | très longue portée | la foi exorcise la folie |
| Démence | `MADNESS` | violet maladif | Abîme | Ferveur | énormes dégâts, tir lent | le fou regarde l'abîme sans ciller |
| Abîme | `ABYSS` | bleu-noir | Cendre | Démence | tir très rapide, petite zone, ralentit | les eaux noires étouffent la braise |
| Cendre | `ASH` | braise | Os | Abîme | tir très rapide, grande zone, courte portée | le bûcher réduit les os en poussière |
| Os | `BONE` | ivoire sale | Pourriture | Cendre | grosse zone, pas les volants | l'os survit à la chair qui pourrit |
| Pourriture | `ROT` | vert bile | Ferveur | Os | poison | la peste fait douter les fidèles |

« Faible contre X » veut dire : les attaques de cette corruption font × 0,5 aux ennemis X.

**Stigmates** : 1 stigmate libre au départ (on choisit sa première corruption en cliquant sur sa carte, dans la barre du bas). Ensuite, ils viennent des **élites** : avant chaque vague d'élites, on choisit leur corruption avec les pastilles du cadre « Prochaine vague », dans la colonne de droite (au hasard si on ne choisit pas). Tuer **tous** les élites de la vague donne un stigmate de cette corruption : elle est débloquée, ou, si on l'a déjà, ses tours gagnent +15 % de dégâts (cumulable). Si un élite atteint la sortie, le stigmate est perdu. C'est un pari : un élite de Cendre résiste à la Cendre (×0,5 de la corruption qu'il bat) et ne craint que celle qui le bat.

**L'Indicible** (à venir) : la corruption ultime, hors de la roue, les six à la fois.
