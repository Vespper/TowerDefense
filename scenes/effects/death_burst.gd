class_name DeathBurst
extends Node2D
## Éclatement à la mort d'un ennemi : éclats de sa couleur projetés en étoile et onde qui s'élargit.

const DURATION := 0.4

var color: Color = Color.WHITE
## Taille de l'ennemi mort (les élites éclatent plus fort).
var radius: float = 10.0

var _time: float = 0.0
## Direction et vitesse de chaque éclat.
var _shards: Array[Vector2] = []


func _ready() -> void:
	var count := 8 if radius < 14.0 else 12
	for i in count:
		var angle := TAU * i / count + randf_range(-0.3, 0.3)
		_shards.append(Vector2.from_angle(angle) * randf_range(60.0, 110.0) * radius / 10.0)


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := _time / DURATION
	var a := 1.0 - t
	# Onde : part du bord de l'ennemi
	draw_arc(Vector2.ZERO, radius * (1.0 + 1.5 * t), 0, TAU, 24, Color(color, 0.7 * a), 2.0)
	# Éclats : ralentissent et rétrécissent
	var travel := 1.0 - (1.0 - t) * (1.0 - t)
	for v in _shards:
		draw_circle(v * travel * DURATION, maxf(radius * 0.3 * a, 0.5), Color(color.lightened(0.2), a))
