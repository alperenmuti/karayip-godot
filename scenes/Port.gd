extends Node2D
class_name Port
## Liman/ada: ticaret + garnizon (fetih). Prosedürel çizim.

var pname: String = "Liman"
var nation: String = "spain"
var seed_v: int = 1
var specialty: String = "rom"
var owned: bool = false           # oyuncu tarafından fethedildi mi
var garrison: int = 0
var fort_hp: float = 100.0
var _radius: float = 90.0

func setup(cfg: Dictionary) -> void:
	pname = cfg.get("name", "Liman")
	nation = cfg.get("nation", "spain")
	seed_v = int(cfg.get("seed", 1))
	specialty = cfg.get("specialty", "rom")
	garrison = 60 + (seed_v * 17) % 120
	fort_hp = 100.0 + garrison

func _ready() -> void:
	add_to_group("ports")
	z_index = 0
	var lbl := Label.new()
	lbl.text = pname
	lbl.position = Vector2(-40, -_radius - 26)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	add_child(lbl)
	queue_redraw()

func flag_color() -> Color:
	if owned:
		return Game.NATIONS["pirate"].color
	return Game.NATIONS[nation].color

func _draw() -> void:
	# deniz altı sığlık halkası
	draw_circle(Vector2.ZERO, _radius + 34, Color(0.15, 0.45, 0.5, 0.35))
	# kumsal
	draw_circle(Vector2.ZERO, _radius, Color(0.86, 0.78, 0.55))
	# ada içi (yeşillik)
	draw_circle(Vector2.ZERO, _radius * 0.72, Color(0.34, 0.5, 0.28))
	draw_circle(Vector2(-20, -14), _radius * 0.3, Color(0.28, 0.44, 0.24))
	# rıhtım
	draw_rect(Rect2(-10, _radius * 0.5, 20, 40), Color(0.45, 0.32, 0.18))
	# kale
	var f := Vector2(24, -20)
	draw_rect(Rect2(f.x - 22, f.y - 22, 44, 44), Color(0.6, 0.58, 0.55))
	draw_rect(Rect2(f.x - 22, f.y - 28, 10, 8), Color(0.5, 0.48, 0.45))
	draw_rect(Rect2(f.x + 2, f.y - 28, 10, 8), Color(0.5, 0.48, 0.45))
	# bayrak direği + bayrak
	draw_line(f + Vector2(0, -22), f + Vector2(0, -48), Color(0.3, 0.2, 0.1), 2)
	draw_colored_polygon(PackedVector2Array([
		f + Vector2(0, -48), f + Vector2(22, -42), f + Vector2(0, -36)
	]), flag_color())
	# fetih hasarı
	if fort_hp < 100.0 + garrison:
		var fr := clampf(fort_hp / (100.0 + garrison), 0, 1)
		draw_rect(Rect2(-30, _radius + 6, 60, 5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-30, _radius + 6, 60 * fr, 5), Color(0.9, 0.3, 0.2))

## Pazar: mal -> fiyat
func market() -> Dictionary:
	var d := {}
	var pd := {"specialty": specialty, "seed": seed_v}
	for g in Game.GOODS:
		d[g.id] = Game.price_of(g.id, pd)
	return d

func is_hostile() -> bool:
	return not owned and Game.hostile_with(nation)
