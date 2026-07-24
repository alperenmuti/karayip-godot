extends Node
class_name AIController
## Gemi beyni: donanma / korsan / tüccar / filo davranışı.
## Ship'in kontrol API'sini sürer (sail_target, rudder, fire_broadside).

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
		"navy":     _behave_hunter(true)
		"pirate":   _behave_hunter(false)
		"fleet":    _behave_fleet()
		_:          _sail_to(_roam, 0.6)

# ---- hedef seçimi ----
func _pick_target() -> void:
	_target = null
	match ship.faction:
		"pirate":
			_target = _nearest([player], 1600)
			if _target == null:
				_target = _nearest_group("neutral", 1400)
		"navy":
			# korsanları ve (düşmansa) oyuncuyu avla
			var cands: Array = []
			if _player_hostile_to_navy():
				cands.append(player)
			_target = _nearest(cands, 1500)
			if _target == null:
				_target = _nearest_group("enemies", 1200, true)  # diğer korsan gemileri
		"fleet":
			_target = _nearest_group("enemies", 1400)

func _player_hostile_to_navy() -> bool:
	if not is_instance_valid(player):
		return false
	return Game.hostile_with(ship.nation) or ship.hp < ship.max_hp * 0.95

# ---- davranışlar ----
func _behave_merchant() -> void:
	# oyuncu yakınsa ve tehlikeliyse kaç, yoksa limana seyret
	if is_instance_valid(player) and ship.global_position.distance_to(player.global_position) < 600 and player.sail > 0.3:
		var away := ship.global_position + (ship.global_position - player.global_position).normalized() * 800
		_sail_to(away, 1.0)
	else:
		if ship.global_position.distance_to(_roam) < 250:
			_roam = ship.global_position + Vector2(randf_range(-1200, 1200), randf_range(-1200, 1200))
		_sail_to(_roam, 0.7)

func _behave_hunter(_is_navy: bool) -> void:
	if _target == null or not is_instance_valid(_target) or _target.dead or _target.sinking:
		if ship.global_position.distance_to(_roam) < 250:
			_roam = ship.global_position + Vector2(randf_range(-1400, 1400), randf_range(-1400, 1400))
		_sail_to(_roam, 0.6)
		return
	_engage(_target)

func _behave_fleet() -> void:
	# filo: yakında düşman varsa saldır, yoksa oyuncuyu takip et
	if _target and is_instance_valid(_target) and not _target.dead and ship.global_position.distance_to(_target.global_position) < 700:
		_engage(_target)
		return
	if is_instance_valid(player):
		var follow := player.global_position - Vector2(cos(player.heading), sin(player.heading)) * 140
		follow += Vector2(randf_range(-40, 40), randf_range(-40, 40))
		var d := ship.global_position.distance_to(follow)
		_sail_to(follow, clampf(d / 400.0, 0.2, 1.0))

## Savaş manevrası: bordayı düşmana dönük tutup ateş et.
func _engage(t: Ship) -> void:
	var to := t.global_position - ship.global_position
	var dist := to.length()
	# ~260px'de dolaş (broadside mesafesi)
	var ring := 260.0
	var tangent := to.orthogonal().normalized()
	var desired_pos: Vector2
	if dist > ring + 120:
		desired_pos = t.global_position          # yaklaş
	else:
		desired_pos = t.global_position + tangent * ring  # etrafında dön
	_sail_to(desired_pos, clampf(dist / 400.0, 0.35, 1.0))
	# ateş: hedef bordada mı?
	var right := Vector2(-sin(ship.heading), cos(ship.heading))
	var side_dot := to.normalized().dot(right)
	if dist < 380 and absf(side_dot) > 0.55:
		ship.fire_broadside(1 if side_dot > 0 else -1)

# ---- direksiyon ----
func _sail_to(point: Vector2, throttle: float) -> void:
	var to := point - ship.global_position
	var desired := to.angle()
	var diff := wrapf(desired - ship.heading, -PI, PI)
	ship.rudder = clampf(diff * 1.6, -1.0, 1.0)
	# rüzgara karşı ise yelkeni biraz kıs
	var eff := Wind.sail_efficiency(ship.heading)
	ship.sail_target = clampf(throttle * (0.4 + 0.6 * eff), 0.0, 1.0)

# ---- yardımcılar ----
func _nearest(cands: Array, max_d: float) -> Ship:
	var best: Ship = null
	var bd := max_d
	for c in cands:
		if c == null or not is_instance_valid(c):
			continue
		var s := c as Ship
		if s.dead or s.sinking:
			continue
		var d := ship.global_position.distance_to(s.global_position)
		if d < bd:
			bd = d
			best = s
	return best

func _nearest_group(grp: String, max_d: float, pirates_only: bool = false) -> Ship:
	var best: Ship = null
	var bd := max_d
	for c in get_tree().get_nodes_in_group(grp):
		var s := c as Ship
		if s == ship or not is_instance_valid(s) or s.dead or s.sinking:
			continue
		if pirates_only and s.faction != "pirate":
			continue
		var d := ship.global_position.distance_to(s.global_position)
		if d < bd:
			bd = d
			best = s
	return best
