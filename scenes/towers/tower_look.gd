class_name TowerLook
extends RefCounted
## Dessin d'une tour selon son niveau et sa branche, partagé par la carte (Tower) et l'interface (icônes).
## Niveau 1 : socle et cœur. Niveau 2 : créneaux aux coins, cœur cerclé, emblème de la branche.
## Niveau 3 : créneaux aussi au milieu des côtés, cadre de la couleur de la corruption, emblème plus grand.
## Tailles prévues pour une tour de 34 px (case de 40 px), mises à l'échelle avec `px`.

const BASE_COLOR := Color(0.2, 0.2, 0.25)
const REFERENCE_SIZE := 34.0


## Socle : ne bouge pas au recul de la tour.
static func draw_base(ci: CanvasItem, data: TowerData, center: Vector2, px: float, level: int = 1) -> void:
	var s := px / REFERENCE_SIZE
	var h := px / 2.0
	var col := Element.color(data.element)
	if level >= 3:
		# Cadre de la couleur de la corruption, un peu en dehors du socle
		ci.draw_rect(Rect2(center - Vector2(h + 2.0 * s, h + 2.0 * s), Vector2(px + 4.0 * s, px + 4.0 * s)), col.darkened(0.15), false, 2.5 * s)
	ci.draw_rect(Rect2(center - Vector2(h, h), Vector2(px, px)), BASE_COLOR)
	if level >= 2:
		# Créneaux : carrés plus clairs qui dépassent du socle
		var m := 7.0 * s
		var out := 2.0 * s
		var spots: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
		if level >= 3:
			spots.append_array([Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)])
		# Au niveau 3, les créneaux prennent la couleur de la corruption
		var merlon := col.darkened(0.25) if level >= 3 else BASE_COLOR.lightened(0.18)
		for d in spots:
			var c := center + d * (h - m / 2.0 + out)
			ci.draw_rect(Rect2(c - Vector2(m, m) / 2.0, Vector2(m, m)), merlon)


## Cœur, symbole des tours de base et emblème de la branche. `glow` (0 à 1) l'éclaircit (recul, fin de chantier).
static func draw_core(ci: CanvasItem, data: TowerData, center: Vector2, px: float, level: int = 1,
		branch: TowerBranch = null, glow: float = 0.0) -> void:
	var s := px / REFERENCE_SIZE
	var col := Element.color(data.element)
	var inset := (4.0 if level <= 1 else 3.0) * s
	var inner := px - 2.0 * inset
	var rect := Rect2(center - Vector2(inner, inner) / 2.0, Vector2(inner, inner))
	ci.draw_rect(rect, col.lightened(0.35 * glow))
	if level >= 2:
		ci.draw_rect(rect.grow(-1.0 * s), col.darkened(0.45), false, 1.5 * s)
	# Les tours de base ont un symbole pour les distinguer (même couleur neutre)
	if data.splash_radius > 0.0 and data.element == Element.Type.NONE:
		ci.draw_circle(center, 6.0 * s, Color(0.25, 0.25, 0.3))
	elif data.chain_count > 0 and data.element == Element.Type.NONE:
		var c := Color(0.4, 0.3, 0.8)
		ci.draw_line(center + Vector2(-6, -6) * s, center + Vector2(2, 0) * s, c, 3.0 * s)
		ci.draw_line(center + Vector2(2, 0) * s, center + Vector2(-2, 2) * s, c, 3.0 * s)
		ci.draw_line(center + Vector2(-2, 2) * s, center + Vector2(6, 8) * s, c, 3.0 * s)
	if data.element != Element.Type.NONE:
		draw_glyph(ci, data.element, center, px)
	if branch != null and level >= 2:
		draw_emblem(ci, branch.emblem(), center, px, level, col)


## Symbole de la corruption au centre du cœur, pour distinguer les tours autrement que par la couleur :
## soleil (Ferveur), œil (Démence), vagues (Abîme), flamme (Cendre), os croisés (Os), spores (Pourriture).
static func draw_glyph(ci: CanvasItem, element: Element.Type, center: Vector2, px: float) -> void:
	var s := px / REFERENCE_SIZE
	var dark := Color(0.09, 0.08, 0.09, 0.85)
	var w := 1.8 * s
	match element:
		Element.Type.FERVOR:
			ci.draw_circle(center, 3.2 * s, dark)
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				ci.draw_line(center + d * 4.8 * s, center + d * 7.2 * s, dark, w)
		Element.Type.MADNESS:
			var top := PackedVector2Array()
			var bottom := PackedVector2Array()
			for i in 13:
				var x := lerpf(-7.5, 7.5, i / 12.0)
				var y := 4.2 * (1.0 - pow(x / 7.5, 2))
				top.append(center + Vector2(x, -y) * s)
				bottom.append(center + Vector2(x, y) * s)
			ci.draw_polyline(top, dark, w)
			ci.draw_polyline(bottom, dark, w)
			ci.draw_circle(center, 2.3 * s, dark)
		Element.Type.ABYSS:
			for row in [-3.0, 3.0]:
				var pts := PackedVector2Array()
				for i in 13:
					var x := lerpf(-7.0, 7.0, i / 12.0)
					pts.append(center + Vector2(x, row + 1.6 * sin(x * 0.9)) * s)
				ci.draw_polyline(pts, dark, w)
		Element.Type.ASH:
			ci.draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -7.5) * s, center + Vector2(3.2, -2.0) * s, center + Vector2(4.6, 2.5) * s,
				center + Vector2(2.6, 5.8) * s, center + Vector2(0, 6.6) * s, center + Vector2(-2.6, 5.8) * s,
				center + Vector2(-4.6, 2.5) * s, center + Vector2(-2.0, -1.0) * s, center + Vector2(-1.2, 1.5) * s]), dark)
		Element.Type.BONE:
			for d in [Vector2(1, 1), Vector2(1, -1)]:
				var a: Vector2 = center + d * 5.0 * s
				var b: Vector2 = center - d * 5.0 * s
				ci.draw_line(a, b, dark, 2.2 * s)
				for end in [a, b]:
					ci.draw_circle(end, 1.8 * s, dark)
		Element.Type.ROT:
			ci.draw_circle(center + Vector2(-3.0, 2.0) * s, 2.8 * s, dark)
			ci.draw_circle(center + Vector2(3.2, 1.2) * s, 2.2 * s, dark)
			ci.draw_circle(center + Vector2(0.2, -3.6) * s, 2.0 * s, dark)


## Emblème de la branche : un « cimier » clair, cerclé de noir, qui dépasse du haut du socle.
## Même place et même style pour toutes les branches ; seule la forme change :
## pointe (puissance), deux canons fins (cadence), un gros canon (portée), mortier large (zone),
## trident (rebonds), goutte (poison), anneau d'entrave (ralentissement). Plus grand au niveau 3.
static func draw_emblem(ci: CanvasItem, emblem: TowerBranch.Emblem, center: Vector2, px: float, level: int, col: Color) -> void:
	var s := px / REFERENCE_SIZE * (1.0 if level <= 2 else 1.25)
	var top := center + Vector2(0, -px / 2.0)
	var fill := col.lightened(0.3)
	var line := Color(0.09, 0.08, 0.09)
	match emblem:
		TowerBranch.Emblem.POWER:
			_crest(ci, PackedVector2Array([top + Vector2(0, -9) * s, top + Vector2(4.5, 3) * s, top + Vector2(-4.5, 3) * s]), fill, line)
		TowerBranch.Emblem.FIRE_RATE:
			for x in [-4.5, 4.5]:
				_crest(ci, _box(top + Vector2(x, -2.5) * s, Vector2(3, 10) * s), fill, line)
		TowerBranch.Emblem.RANGE:
			_crest(ci, _box(top + Vector2(0, -4) * s, Vector2(5.5, 14) * s), fill, line)
		TowerBranch.Emblem.SPLASH:
			_crest(ci, PackedVector2Array([top + Vector2(-7, 3) * s, top + Vector2(-5, -5) * s, top + Vector2(5, -5) * s, top + Vector2(7, 3) * s]), fill, line)
		TowerBranch.Emblem.CHAIN:
			for x in [-5.0, 0.0, 5.0]:
				_crest(ci, PackedVector2Array([top + Vector2(x - 1.5, 3) * s, top + Vector2(x, -7 if x == 0.0 else -5) * s, top + Vector2(x + 1.5, 3) * s]), fill, line)
			_crest(ci, _box(top + Vector2(0, 2) * s, Vector2(13, 2.5) * s), fill, line)
		TowerBranch.Emblem.POISON:
			var drop := PackedVector2Array([top + Vector2(0, -9) * s])
			for i in 11:
				drop.append(top + Vector2(0, -1) * s + Vector2.from_angle(-0.25 * PI + 1.5 * PI * i / 10.0) * 4.0 * s)
			_crest(ci, drop, fill, line)
		TowerBranch.Emblem.SLOW:
			ci.draw_arc(top + Vector2(0, -3) * s, 4.5 * s, 0, TAU, 20, line, 4.5 * s)
			ci.draw_arc(top + Vector2(0, -3) * s, 4.5 * s, 0, TAU, 20, fill, 2.5 * s)


## Tour complète (icône de l'interface).
static func draw_icon(ci: CanvasItem, data: TowerData, center: Vector2, px: float, level: int = 1, branch: TowerBranch = null) -> void:
	draw_base(ci, data, center, px, level)
	draw_core(ci, data, center, px, level, branch)


## Rectangle centré en `c`, de taille `size`, en polygone.
static func _box(c: Vector2, size: Vector2) -> PackedVector2Array:
	var hs := size / 2.0
	return PackedVector2Array([c - hs, c + Vector2(hs.x, -hs.y), c + hs, c + Vector2(-hs.x, hs.y)])


## Forme claire cerclée de noir.
static func _crest(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline: Color) -> void:
	ci.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, outline, 1.5)
