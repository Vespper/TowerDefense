class_name TowerBranch
extends Resource
## Une branche d'amélioration d'une tour. Au niveau 2 on choisit l'une des deux branches de la tour ;
## le niveau 3 renforce la même branche. Chaque niveau au-dessus de 1 applique ces bonus une fois de plus.

@export var display_name: String = "Branche"
@export_multiline var description: String = ""
## Multiplicateurs appliqués à chaque niveau (1 = pas de changement).
@export var damage_mult: float = 1.0
@export var fire_rate_mult: float = 1.0
@export var range_mult: float = 1.0
@export var poison_mult: float = 1.0
## Bonus ajoutés à chaque niveau.
@export var splash_bonus: float = 0.0
@export var chain_bonus: int = 0
## Ralentissement supplémentaire (0.1 = la cible garde 10 % de vitesse en moins).
@export var slow_bonus: float = 0.0


## Emblème que la branche donne à la tour, d'après son bonus dominant (voir TowerLook).
enum Emblem { POWER, FIRE_RATE, RANGE, SPLASH, CHAIN, POISON, SLOW }

## Seuil à partir duquel un bonus de cadence ou de portée donne son emblème à la branche.
const NOTABLE_MULT := 1.15


## Emblème : effet spécial d'abord (zone, rebonds, poison, entrave), puis cadence, portée, puissance.
func emblem() -> Emblem:
	if splash_bonus > 0.0:
		return Emblem.SPLASH
	if chain_bonus > 0:
		return Emblem.CHAIN
	if poison_mult > 1.0:
		return Emblem.POISON
	if slow_bonus > 0.0:
		return Emblem.SLOW
	if fire_rate_mult >= NOTABLE_MULT:
		return Emblem.FIRE_RATE
	if range_mult >= NOTABLE_MULT:
		return Emblem.RANGE
	return Emblem.POWER
