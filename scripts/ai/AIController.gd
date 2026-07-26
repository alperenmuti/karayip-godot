extends Node
class_name AIController
## Gemi beyni (rüzgarsız): donanma / korsan / tüccar / filo davranışı.

var ship: Ship
var player: Ship
var _roam: Vector2
var _retarget: float = 0.0
var _target: Ship = null

func init(s: Ship, p: Ship) -> void:
	ship = s
	player = p
	_roam = s.global_position + Vector2(randf_range(-800, 800), randf_range(-800, 800))

func _physics_process(delta: float) -> void:
	if not is_instance_valid(ship) or ship.dead or ship.sinking:
		return
	_retarget -= delta
	if _retarget <= 0.0:
		_retarget = 0.6
		_pick_target()
	match ship.faction:
		"merchant": _behave_merchant()
		"navy": _behave_hunter()
		"pirate": _behave_hunter()
		"fleet": _behave_fleet()
		_: _sail_to(_roam, 0.6)

func _pick_target() -> void:
	_target = null
	match ship.faction:
		"pirate":
			_target = _nearest([player], 1600)
			if _target == null:
				_target = _nearest_group("neutral", 1400)
		"navy":
			var cands: Array = []
			if is_instance_valid(player) and (Game.hostile_with(ship.nation) or ship.hp < ship.max_hp * 0.95):
				cands.append(player)
			_target = _nearest(cands, 1500)
			if _target == null:
				_target = _nearest_group("enemies", 1200, true)
		"fleet":
			_target = _nearest_group("enemies", 1400)

func _behave_merchant() -> void:
	if is_instance_valid(player) and ship.global_position.distance_to(player.global_position) < 600 and player.throttle > 0.3:
		_sail_to(ship.global_position + (ship.global_position - player.global_position).normalized() * 800, 1.0)
	else:
		if ship.global_position.distance_to(_roam) < 250:
			_roam = ship.global_position + Vector2(randf_range(-1200, 1200), randf_range(-1200, 1200))
		_sail_to(_roam, 0.7)

func _behave_hunter() -> void:
	if _target == null or not is_instance_valid(_target) or _target.dead or _target.sinking:
		if ship.global_position.distance_to(_roam) < 250:
			_roam = ship.global_position + Vector2(randf_range(-1400, 1400), randf_range(-1400, 1400))
		_sail_to(_roam, 0.6)
		return
	_engage(_target)

func _behave_fleet() -> void:
	if _target and is_instance_valid(_target) and not _target.dead and ship.global_position.distance_to(_target.global_position) < 700:
		_engage(_target)
		return
	if is_instance_valid(player):
		var follow := player.global_position - Vector2(cos(player.heading), sin(player.heading)) * 160
		follow += Vector2(randf_range(-40, 40), randf_range(-40, 40))
		_sail_to(follow, clampf(ship.global_position.distance_to(follow) / 400.0, 0.2, 1.0))

func _engage(t: Ship) -> void:
	var to := t.global_position - ship.global_position
	var dist := to.length()
	var ring := 280.0
	var tangent := to.orthogonal().normalized()
	var desired: Vector2 = t.global_position if dist > ring + 120 else t.global_position + tangent * ring
	_sail_to(desired, clampf(dist / 400.0, 0.4, 1.0))
	var right := Vector2(-sin(ship.heading), cos(ship.heading))
	var side_dot := to.normalized().dot(right)
	if dist < 400 and absf(side_dot) > 0.55:
		ship.fire_broadside(1 if side_dot > 0 else -1)

func _sail_to(point: Vector2, throttle: float) -> void:
	var diff := wrapf((point - ship.global_position).angle() - ship.heading, -PI, PI)
	ship.rudder = clampf(diff * 1.6, -1.0, 1.0)
	ship.throttle_target = clampf(throttle, 0.0, 1.0)

func _nearest(cands: Array, max_d: float) -> Ship:
	var best: Ship = null
	var bd := max_d
	for c in cands:
		if c == null or not is_instance_valid(c): continue
		var s := c as Ship
		if s.dead or s.sinking: continue
		var d := ship.global_position.distance_to(s.global_position)
		if d < bd: bd = d; best = s
	return best

func _nearest_group(grp: String, max_d: float, pirates_only: bool = false) -> Ship:
	var best: Ship = null
	var bd := max_d
	for c in get_tree().get_nodes_in_group(grp):
		var s := c as Ship
		if s == ship or not is_instance_valid(s) or s.dead or s.sinking: continue
		if pirates_only and s.faction != "pirate": continue
		var d := ship.global_position.distance_to(s.global_position)
		if d < bd: bd = d; best = s
	return best
