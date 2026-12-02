class_name WaveStrip
extends Control
## Frise des vagues de la partie : vaincues (coche), en cours (cadre doré), à venir.
## Couronne au-dessus = vague avec élites, crâne = boss.

const CELL := 20.0
const GAP := 3.0
## Hauteur réservée au-dessus des cases pour les couronnes.
const TOP := 9.0

## Une entrée par vague : { state: "cleared" | "current" | "upcoming", elite: bool, boss: bool }.
var waves: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(0, CELL + TOP + 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_waves(list: Array) -> void:
	waves = list
	queue_redraw()


func _draw() -> void:
	var n := waves.size()
	if n == 0:
		return
	var cell := minf(CELL, (size.x - GAP * (n - 1)) / n)
	var font := get_theme_default_font()
	for i in n:
		var w: Dictionary = waves[i]
		var r := Rect2(Vector2(i * (cell + GAP), TOP), Vector2(cell, cell))
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(3)
		box.bg_color = Color(0.141, 0.137, 0.122)
		var text_col := Hud.COLOR_TEXT
		if w.boss:
			box.bg_color = Color(0.227, 0.122, 0.114)
			box.border_color = Hud.COLOR_LIVES
			box.set_border_width_all(1)
		if w.state == "cleared":
			box.bg_color = Color(0.17, 0.165, 0.15)
			box.set_border_width_all(0)
		elif w.state == "current":
			box.bg_color = Color(0.227, 0.208, 0.141)
			box.border_color = Hud.COLOR_GOLD
			box.set_border_width_all(2)
			text_col = Hud.COLOR_GOLD
		draw_style_box(box, r)
		var center := r.get_center()
		if w.state == "cleared":
			HudIcon.draw_shape(self, HudIcon.Shape.CHECK, center, cell * 0.6, Hud.COLOR_DIM.darkened(0.25))
		elif w.boss:
			HudIcon.draw_shape(self, HudIcon.Shape.SKULL, center, cell * 0.7, Hud.COLOR_LIVES)
		else:
			draw_string(font, Vector2(r.position.x, center.y + 4), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, cell, 11, text_col)
		if w.elite:
			HudIcon.draw_shape(self, HudIcon.Shape.CROWN, Vector2(center.x, TOP / 2.0), 10, Hud.COLOR_GOLD)
