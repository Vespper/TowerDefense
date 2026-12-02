class_name FloatingText
extends Node2D
## Petit texte qui monte et s'efface : or gagné (« +2 »), vies perdues (« −1 »).

const DURATION := 0.9
const RISE := 32.0
const FONT_SIZE := 17

var text: String = ""
var color: Color = Color.WHITE

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := _time / DURATION
	# Monte vite puis ralentit, s'efface sur la deuxième moitié
	var y := -RISE * (1.0 - (1.0 - t) * (1.0 - t))
	var a := clampf(2.0 - 2.0 * t, 0.0, 1.0)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var pos := Vector2(-width / 2.0, y)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 4, Color(0, 0, 0, 0.8 * a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(color, a))
