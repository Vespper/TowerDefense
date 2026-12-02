# Cartes

Le chemin est donné par ses coins (`waypoints`) ; les autres cases sont constructibles, sauf les ruines tant qu'elles sont debout. La carte jouée tient entièrement à l'écran (caméra fixe). « PV des ennemis » : multiplicateur propre à la carte (`MapData.health_multiplier`), car un chemin court laisse moins de temps aux tours.

| Carte | Taille | Chemin (coins) | Longueur | PV des ennemis | Fichier |
|---|---|---|---|---|---|
| **Fosse** (jouée) | 25 × 13 | (0,2) → (22,2) → (22,6) → (2,6) → (2,10) → (24,10) | 73 cases | × 0,85 | `data/maps/fosse.tres` |
| Charnier | 40 × 24 | (0,2) → (16,2) → (16,6) → (4,6) → (4,10) → (20,10) → (20,2) → (36,2) → (36,6) → (24,6) → (24,14) → (36,14) → (36,18) → (12,18) → (12,23) | 146 cases | × 1 | `data/maps/charnier.tres` |
| Serpent | 24 × 15 | (0,1) → (21,1) → (21,5) → (2,5) → (2,9) → (21,9) → (21,13) → (0,13) | 93 cases | × 1 | `data/maps/serpent.tres` |

## Terres corrompues

Cases teintées de la couleur d'une corruption (`MapData.corrupted_cells`). Une tour de cette corruption y fait **+25 %** de dégâts (et de poison), une tour de la corruption **opposée** y fait **−25 %** (`data/rules.tres` : `terrain_bonus`, `terrain_malus`). Les tours de base et les autres corruptions ne changent pas. Le fantôme de la tour affiche « +25 % » ou « -25 % » avant de construire.

| Carte | Corruption | Cases |
|---|---|---|
| Fosse | Ferveur | (8,4), (9,4) |
| Fosse | Démence | (14,4), (15,4) |
| Fosse | Abîme | (9,8), (10,8) |
| Fosse | Cendre | (15,8), (16,8) |
| Fosse | Pourriture | (12,11), (13,11) |
| Fosse | Os | (11,1), (12,1) |
| Charnier | Ferveur | (10,4), (11,4) |
| Charnier | Démence | (18,4), (18,5) |
| Charnier | Abîme | (8,8), (9,8) |
| Charnier | Cendre | (28,4), (29,4) |
| Charnier | Pourriture | (22,12), (22,13) |
| Charnier | Os | (26,16), (27,16) |
| Serpent | Ferveur | (9,3), (10,3) |
| Serpent | Démence | (15,7), (16,7) |
| Serpent | Abîme | (6,11), (7,11) |
| Serpent | Cendre | (22,2), (22,3) |
| Serpent | Pourriture | (13,11), (14,11) |
| Serpent | Os | (0,7), (1,7) |

## Ruines

Tas de pierres et d'os qui bloquent une bonne case (`MapData.ruins`). Clic sur une ruine : on paie **20 or** et le bâtisseur va la démolir (**4 s** de travail, dans sa file de chantiers). Un second clic avant la fin annule et rembourse. Une fois démolie, la case est constructible.

| Carte | Ruines |
|---|---|
| Fosse | (20,4), (21,4), (3,8), (4,8) : l'intérieur des deux virages, les cases qui couvrent le plus de chemin (13 cases à portée de 3, contre 10 sur les lignes du milieu) |
| Charnier | (6,4), (17,8), (22,4), (34,4), (34,16), (14,16), (18,5) (sur une terre de Démence) |
| Serpent | (20,3), (3,7), (20,11), (10,3) (sur une terre de Ferveur) |

La carte jouée se règle dans `scenes/main/main.tscn` (nœud `Board`, propriété `map`).
