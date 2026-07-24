extends Node2D
class_name Cannonball
## Gülle: düz uçar ama görsel yay (yükselip-alçalma) + gölge ile "top" hissi.
## İsabet: gemilere mesafe kontrolü (fizik gövdesi yok, sağlam ve ucuz).

var vel: Vector2 = Vector2.ZERO
var dmg: float = 10.0
var shooter: Ship = null
var life: float = 1.6
var t: float = 0.0
var _arc_h: float = 0.0
const SPEED := 520.0

func setup(pos: Vector2, dir: Vector2, damage: float, owner: Ship) -> void:
	global_position = pos
	vel = dir.normalized() * SPEED
	dmg = damage
	shooter = owner
	z_index = 4

func _physics_process(delta: float) -> void:
	t += delta
	global_position += vel * delta
	# görsel yay: 0 -> tepe -> 0
	_arc_h = sin(clampf(t / life, 0.0, 1.0) * PI) * 18.0
	# isabet kontrolü
	for s in get_tree().get_nodes_in_group("ships"):
		if s == shooter or not is_instance_valid(s):
			continue
		var ship := s as Ship
		if ship.dead or ship.sinking:
			continue
		if _allied(shooter, ship):
			continue
		if global_position.distance_to(ship.global_position) < ship.hit_radius():
			ship.take_damage(dmg, global_position, shooter)
			_land(true)
			return
	if t >= life:
		_land(false)

func _land(hit: bool) -> void:
	var main := get_tree().current_scene
	if not hit:
		main.call("spawn_splash", global_position)
	queue_free()

func _allied(a: Ship, b: Ship) -> bool:
	if a == null or b == null:
		return false
	var pa := a.faction == "player" or a.faction == "fleet"
	var pb := b.faction == "player" or b.faction == "fleet"
	if pa and pb:
		return true
	return a.faction == b.faction

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	# gölge (yerde)
	draw_circle(Vector2(2, 4), 3.0, Color(0, 0, 0, 0.3))
	# gülle (yükseklikte)
	draw_circle(Vector2(0, -_arc_h), 3.2, Color(0.1, 0.1, 0.12))
	draw_circle(Vector2(-1, -_arc_h - 1), 1.2, Color(0.4, 0.4, 0.45))
