class_name TowerCard
extends Button
## Bouton-carte d'une tour dans la barre du bas : touche, icône, nom, prix.
## États : disponible (prix doré), trop chère (prix rouge), verrouillée (cadenas),
## débloquable (cadenas violet, « 1 stigmate » : un clic dépense un stigmate pour débloquer la corruption).

enum State { READY, TOO_EXPENSIVE, LOCKED, UNLOCKABLE }

const CARD_SIZE := Vector2(112, 100)

var data: TowerData
## Touche du clavier (1 à 9).
var key: int = 1
var state: State = State.READY:
	set(value):
		if state != value:
			state = value
			queue_redraw()
## Vrai si c'est la tour en cours de pose.
var chosen: bool = false:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()


func _init() -> void:
	custom_minimum_size = CARD_SIZE
	focus_mode = Control.FOCUS_NONE
	# Pas de style de bouton : tout est dessiné dans _draw
	flat = true
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func is_locked() -> bool:
	return state == State.LOCKED or state == State.UNLOCKABLE


func _draw() -> void:
	var locked := is_locked()
	var col := Element.color(data.element)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.094, 0.09, 0.086) if locked else Color(0.122, 0.118, 0.106)
	if is_hovered():
		box.bg_color = box.bg_color.lightened(0.07)
	box.border_color = Color(0.23, 0.22, 0.2) if locked else Color(0.43, 0.42, 0.38)
	if state == State.UNLOCKABLE:
		box.border_color = Hud.COLOR_STIGMA.darkened(0.15)
	if chosen:
		box.border_color = Hud.COLOR_GOLD
	box.set_border_width_all(2 if chosen or (is_hovered() and not locked) else 1)
	box.set_corner_radius_all(5)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	draw_string(font, Vector2(9, 17), str(key), HORIZONTAL_ALIGNMENT_LEFT, -1, 12,
			Hud.COLOR_DIM.darkened(0.3) if locked else Hud.COLOR_DIM)
	var center := Vector2(size.x / 2.0, 26)
	if locked:
		draw_rect(Rect2(center - Vector2(17, 17), Vector2(34, 34)), Color(col, 0.3))
		HudIcon.draw_shape(self, HudIcon.Shape.LOCK, center, 16,
				Hud.COLOR_STIGMA if state == State.UNLOCKABLE else Hud.COLOR_DIM)
	else:
		draw_tower_icon(self, data, center, 34)
	draw_string(font, Vector2(0, 68), data.display_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13,
			col if locked else Hud.COLOR_TEXT)
	if locked:
		var text := "1 stigmate" if state == State.UNLOCKABLE else "verrouillée"
		var tint := Hud.COLOR_STIGMA if state == State.UNLOCKABLE else Hud.COLOR_DIM.darkened(0.2)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var x := (size.x - w) / 2.0
		if state == State.UNLOCKABLE:
			x += 7
			HudIcon.draw_shape(self, HudIcon.Shape.STAR, Vector2(x - 9, 87), 11, tint)
		draw_string(font, Vector2(x, 91), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
	else:
		draw_string(font, Vector2(0, 92), str(data.cost), HORIZONTAL_ALIGNMENT_CENTER, size.x, 16,
				Hud.COLOR_GOLD if state == State.READY else Hud.COLOR_LIVES)


## Icône d'une tour (comme sur la carte) centrée en `center`, dans un carré de côté `px`.
static func draw_tower_icon(ci: CanvasItem, t: TowerData, center: Vector2, px: float) -> void:
	var half := px / 2.0
	ci.draw_rect(Rect2(center - Vector2(half, half), Vector2(px, px)), Color(0.2, 0.2, 0.25))
	var inner := px * 0.76
	ci.draw_rect(Rect2(center - Vector2(inner, inner) / 2.0, Vector2(inner, inner)), Element.color(t.element))
	var s := px / 34.0
	if t.splash_radius > 0.0 and t.element == Element.Type.NONE:
		ci.draw_circle(center, 6.0 * s, Color(0.25, 0.25, 0.3))
	elif t.chain_count > 0 and t.element == Element.Type.NONE:
		var c := Color(0.4, 0.3, 0.8)
		ci.draw_line(center + Vector2(-6, -6) * s, center + Vector2(2, 0) * s, c, 3.0 * s)
		ci.draw_line(center + Vector2(2, 0) * s, center + Vector2(-2, 2) * s, c, 3.0 * s)
		ci.draw_line(center + Vector2(-2, 2) * s, center + Vector2(6, 8) * s, c, 3.0 * s)
