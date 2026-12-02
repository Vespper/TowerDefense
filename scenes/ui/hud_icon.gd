class_name HudIcon
extends Control
## Petite icône de l'interface, dessinée en code (pas de police spéciale ni d'image) :
## pièce d'or, cœur, stigmate, cadenas, couronne, crâne, coche.

enum Shape { COIN, HEART, STAR, LOCK, CROWN, SKULL, CHECK }

var shape: Shape = Shape.COIN
var color: Color = Color.WHITE


static func make(s: Shape, c: Color, px: float = 18.0) -> HudIcon:
	var icon := HudIcon.new()
	icon.shape = s
	icon.color = c
	icon.custom_minimum_size = Vector2(px, px)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _draw() -> void:
	draw_shape(self, shape, size / 2.0, minf(size.x, size.y), color)


## Dessine la forme centrée en `center`, dans un carré de côté `px`, sur n'importe quel CanvasItem.
static func draw_shape(ci: CanvasItem, s: Shape, center: Vector2, px: float, col: Color) -> void:
	var r := px / 2.0
	match s:
		Shape.COIN:
			ci.draw_circle(center, r * 0.85, col)
			ci.draw_arc(center, r * 0.52, 0, TAU, 16, col.darkened(0.35), maxf(px * 0.08, 1.0))
		Shape.HEART:
			var pts := PackedVector2Array()
			for i in 32:
				var t := TAU * i / 32.0
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(center + Vector2(x, y + 1.5) * r / 17.0)
			ci.draw_colored_polygon(pts, col)
		Shape.STAR:
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + PI * i / 5.0
				pts.append(center + Vector2.from_angle(a) * (r if i % 2 == 0 else r * 0.45))
			ci.draw_colored_polygon(pts, col)
		Shape.LOCK:
			ci.draw_rect(Rect2(center + Vector2(-r * 0.65, -r * 0.05), Vector2(r * 1.3, r * 0.95)), col)
			ci.draw_arc(center + Vector2(0, -r * 0.05), r * 0.42, PI, TAU, 12, col, maxf(px * 0.13, 1.5))
		Shape.CROWN:
			ci.draw_colored_polygon(PackedVector2Array([
				center + Vector2(-r, r * 0.55), center + Vector2(-r, -r * 0.45), center + Vector2(-r * 0.5, r * 0.05),
				center + Vector2(0, -r * 0.75), center + Vector2(r * 0.5, r * 0.05), center + Vector2(r, -r * 0.45),
				center + Vector2(r, r * 0.55)]), col)
		Shape.SKULL:
			ci.draw_circle(center + Vector2(0, -r * 0.12), r * 0.72, col)
			ci.draw_rect(Rect2(center + Vector2(-r * 0.42, r * 0.3), Vector2(r * 0.84, r * 0.5)), col)
			var eye := Color(0.08, 0.07, 0.07)
			ci.draw_circle(center + Vector2(-r * 0.3, -r * 0.12), r * 0.2, eye)
			ci.draw_circle(center + Vector2(r * 0.3, -r * 0.12), r * 0.2, eye)
		Shape.CHECK:
			var w := maxf(px * 0.14, 1.5)
			ci.draw_line(center + Vector2(-r * 0.6, 0), center + Vector2(-r * 0.15, r * 0.45), col, w)
			ci.draw_line(center + Vector2(-r * 0.15, r * 0.45), center + Vector2(r * 0.65, -r * 0.5), col, w)
