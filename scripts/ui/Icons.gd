extends RefCounted
class_name Icons
## Vektör ikonlar (emoji yerine) — bir CanvasItem üstüne çizer. Tutarlı stroke/boyut.

static func draw(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	match kind:
		"coin": _coin(ci, c, r, col)
		"star": _star(ci, c, r, col)
		"sun": _sun(ci, c, r, col)
		"flame": _flame(ci, c, r, col)
		"skull": _skull(ci, c, r, col)
		"anchor": _anchor(ci, c, r, col)
		"wheel": _wheel(ci, c, r, col)
		"crew": _crew(ci, c, r, col)
		"compass": _compass(ci, c, r, col)

static func _compass(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_arc(c, r, 0, TAU, 28, col, 3.0)
	for i in 4:
		var a := i * PI / 2
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(c + d * r * 0.78, c + d * r, col, 2.0)
	# kuzey iğnesi (dolu elmas, üst yarı vurgulu)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -r * 0.72), c + Vector2(r * 0.2, 0), c + Vector2(-r * 0.2, 0)
	]), col)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, r * 0.72), c + Vector2(r * 0.2, 0), c + Vector2(-r * 0.2, 0)
	]), col.darkened(0.4))

static func _coin(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r, col.darkened(0.25))
	ci.draw_circle(c, r * 0.9, col)
	ci.draw_arc(c, r * 0.9, 0, TAU, 32, col.lightened(0.35), 3.0)
	var s := r * 0.42
	ci.draw_line(c + Vector2(0, -s), c + Vector2(0, s), col.darkened(0.35), 3.0)
	ci.draw_line(c + Vector2(-s, 0), c + Vector2(s, 0), col.darkened(0.35), 3.0)

static func _star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)

static func _sun(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c, r * 0.6, col)
	for i in 8:
		var a := i * PI / 4
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(c + d * r * 0.75, c + d * r, col, 3.0)

static func _flame(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -r), c + Vector2(r * 0.7, -r * 0.1), c + Vector2(r * 0.55, r * 0.7),
		c + Vector2(0, r), c + Vector2(-r * 0.55, r * 0.7), c + Vector2(-r * 0.7, -r * 0.1),
	]), col)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, -r * 0.35), c + Vector2(r * 0.38, r * 0.2),
		c + Vector2(0, r * 0.75), c + Vector2(-r * 0.38, r * 0.2),
	]), col.lightened(0.4))

static func _skull(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var bcol := col.darkened(0.05)
	for s in [-1.0, 1.0]:
		ci.draw_line(c + Vector2(-r, s * r * 0.75), c + Vector2(r, -s * r * 0.75), bcol, r * 0.16)
	for s in [-1.0, 1.0]:
		for e in [-1.0, 1.0]:
			ci.draw_circle(c + Vector2(e * r, s * r * 0.75), r * 0.14, bcol)
	ci.draw_circle(c + Vector2(0, -r * 0.12), r * 0.62, col)
	ci.draw_rect(Rect2(c + Vector2(-r * 0.28, r * 0.28), Vector2(r * 0.56, r * 0.34)), col)
	var eye := Color(0.05, 0.05, 0.08)
	ci.draw_circle(c + Vector2(-r * 0.26, -r * 0.12), r * 0.17, eye)
	ci.draw_circle(c + Vector2(r * 0.26, -r * 0.12), r * 0.17, eye)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, r * 0.02), c + Vector2(r * 0.1, r * 0.22), c + Vector2(-r * 0.1, r * 0.22)
	]), eye)

static func _anchor(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_arc(c + Vector2(0, -r * 0.7), r * 0.22, 0, TAU, 16, col, 4.0)
	ci.draw_line(c + Vector2(0, -r * 0.5), c + Vector2(0, r * 0.8), col, 4.0)
	ci.draw_line(c + Vector2(-r * 0.45, -r * 0.15), c + Vector2(r * 0.45, -r * 0.15), col, 4.0)
	ci.draw_arc(c + Vector2(0, r * 0.15), r * 0.72, deg_to_rad(25), deg_to_rad(155), 20, col, 4.0)

static func _wheel(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_arc(c, r, 0, TAU, 28, col, 4.0)
	ci.draw_arc(c, r * 0.45, 0, TAU, 20, col, 4.0)
	for i in 6:
		var a := i * PI / 3
		var d := Vector2(cos(a), sin(a))
		ci.draw_line(c + d * r * 0.3, c + d * (r + 5), col, 4.0)

static func _crew(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(0, -r * 0.4), r * 0.32, col)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-r * 0.55, r * 0.7), c + Vector2(-r * 0.4, -r * 0.05),
		c + Vector2(r * 0.4, -r * 0.05), c + Vector2(r * 0.55, r * 0.7),
	]), col)
