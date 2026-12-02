class_name GameCamera
extends Camera2D
## Caméra de la partie : fixe, elle cadre toute la carte dans la zone de jeu (hors interface).
## Elle sait aussi secouer la vue (perte de vie).

## Force de la secousse en cours (px), retombe à 0.
var _shake: float = 0.0

## Vitesse à laquelle la secousse s'éteint (px par seconde) et force maximale.
const SHAKE_DECAY := 30.0
const SHAKE_MAX := 12.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Place la caméra pour que `world_rect` (la carte) soit centré dans `screen_rect` (la zone de jeu à l'écran).
func frame(world_rect: Rect2, screen_rect: Rect2) -> void:
	zoom = Vector2.ONE
	var screen_center := get_viewport_rect().size / 2.0
	global_position = world_rect.get_center() + screen_center - screen_rect.get_center()


## Secoue la vue (perte de vie). Les secousses rapprochées s'additionnent, jusqu'à SHAKE_MAX.
func shake(strength: float) -> void:
	_shake = minf(_shake + strength, SHAKE_MAX)


func is_shaking() -> bool:
	return _shake > 0.0


## La secousse décale l'affichage (offset), pas la position.
## Temps réel : même durée à vitesse ×3. En pause, la secousse se fige.
func _process(delta: float) -> void:
	if _shake <= 0.0 or get_tree().paused:
		return
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	_shake = maxf(_shake - SHAKE_DECAY * real_delta, 0.0)
	offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake if _shake > 0.0 else Vector2.ZERO
