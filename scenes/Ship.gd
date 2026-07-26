extends Node2D
class_name Ship
## Gemi: gaz+dümen fiziği (rüzgar YOK) + dalga yalpalaması + hasar + yangın + batma.
## Oyuncu ve tüm AI gemileri bunu kullanır.

signal died(ship: Ship)
signal boarded_by_player(ship: Ship)

var faction: String = "merchant"   # player | navy | pirate | merchant | fleet
var nation: String = "spain"
var class_idx: int = 0
var is_player: bool = false

# fizik
var velocity: Vector2 = Vector2.ZERO
var heading: float = 0.0
var ang_vel: float = 0.0
var throttle_target: float = 0.0   # 0..1 gaz
var throttle: float = 0.0
var rudder: float = 0.0            # -1..1

# savaş/durum
var max_hp: float = 100.0
var hp: float = 100.0
var cannons: int = 6
var fire_level: float = 0.0
var reload_l: float = 0.0
var reload_r: float = 0.0
var sinking: bool = false
var sink_t: float = 0.0
var dead: bool = false
var hit_flash: float = 0.0
var size_mult: float = 1.0

# görsel
var _body: Node2D
var _fire_ps: GPUParticles2D
var _smoke_ps: GPUParticles2D
var _roll: float = 0.0
var _pitch: float = 0.0
var _heave: float = 0.0
var _hull_color: Color = Color("6b4a2b")
var _sail_color: Color = Color("efe7d0")

const ACCEL := 1.7
const FWD_DRAG := 0.4
const LAT_DRAG := 3.4
const ANG_DAMP := 2.8
const SHIP_SCALE := 2.2           # mobil için büyük gemi (yakın kamera)

func setup(cfg: Dictionary) -> void:
	faction = cfg.get("faction", "merchant")
	nation = cfg.get("nation", "spain")
	class_idx = int(cfg.get("class_idx", 0))
	is_player = faction == "player"
	heading = cfg.get("heading", randf() * TAU)
	var cls: Dictionary = Game.SHIP_CLASSES[class_idx]
	size_mult = float(cls.size) * SHIP_SCALE
	if is_player:
		max_hp = Game.max_hull()
		hp = Game.hull_hp
		cannons = Game.cannon_count()
	else:
		max_hp = float(cls.hull) * (0.7 + randf() * 0.5)
		hp = max_hp
		cannons = int(cls.cannons)
	_hull_color = Color("7a5230") if is_player else Color("5a3d22")
	match nation:
		"spain": _sail_color = Color("e8d9c0")
		"england": _sail_color = Color("efe7d0")
		"france": _sail_color = Color("dfe6ef")
		_: _sail_color = Color("cfc7b6")

func _ready() -> void:
	add_to_group("ships")
	if faction != "player":
		add_to_group("enemies" if (faction == "navy" or faction == "pirate") else "neutral")
	_body = Node2D.new()
	add_child(_body)
	_body.z_index = 1
	_body.draw.connect(_draw_body)
	_setup_particles()
	_body.queue_redraw()

func hit_radius() -> float:
	return 22.0 * size_mult

# =============== FİZİK ===============
func _physics_process(delta: float) -> void:
	if dead:
		return
	if sinking:
		_process_sink(delta)
		return

	throttle = lerp(throttle, throttle_target, clampf(delta * 2.2, 0.0, 1.0))
	var fwd := Vector2(cos(heading), sin(heading))
	var right := Vector2(-sin(heading), cos(heading))

	var target_speed := _top_speed() * throttle
	var v_fwd := velocity.dot(fwd)
	var v_lat := velocity.dot(right)
	v_fwd = lerp(v_fwd, target_speed, clampf(delta * ACCEL, 0.0, 1.0))
	v_fwd *= 1.0 - FWD_DRAG * delta
	v_lat *= 1.0 - clampf(LAT_DRAG * delta, 0.0, 0.95)     # omurga sürüklenmesi
	velocity = fwd * v_fwd + right * v_lat

	# dümen otoritesi hıza bağlı
	var way := clampf(absf(v_fwd) / 55.0, 0.0, 1.0)
	var target_ang := rudder * _turn_rate() * way
	ang_vel = lerp(ang_vel, target_ang, clampf(delta * ANG_DAMP, 0.0, 1.0))
	heading += ang_vel * delta
	global_position += velocity * delta

	if fire_level > 0.0:
		hp -= fire_level * 6.0 * delta
		fire_level = clampf(fire_level - delta * 0.02, 0.0, 1.0)
		if randf() < 0.3 * delta:
			fire_level = clampf(fire_level + 0.02, 0.0, 1.0)
		if hp <= 0.0:
			_begin_sink()
	if reload_l > 0.0: reload_l -= delta
	if reload_r > 0.0: reload_r -= delta
	_update_particles()

func _top_speed() -> float:
	if is_player:
		return Game.top_speed()
	return 150.0 * float(Game.SHIP_CLASSES[class_idx].speed) * 0.85

func _turn_rate() -> float:
	if is_player:
		return Game.turn_rate()
	return 1.7 / (size_mult / SHIP_SCALE)

# =============== YALPALAMA (görsel) ===============
func _process(delta: float) -> void:
	if not _body:
		return
	var fwd := Vector2(cos(heading), sin(heading))
	var right := Vector2(-sin(heading), cos(heading))
	var slope := WaveField.slope_at(global_position)
	_roll = lerp(_roll, slope.dot(right) * 1.6, clampf(delta * 4.0, 0.0, 1.0))
	_pitch = lerp(_pitch, slope.dot(fwd) * 1.6, clampf(delta * 4.0, 0.0, 1.0))
	_heave = lerp(_heave, WaveField.height_at(global_position) * 0.12, clampf(delta * 3.0, 0.0, 1.0))

	_body.skew = clampf(_roll * 0.02, -0.35, 0.35)
	_body.scale = Vector2(1.0, clampf(1.0 - absf(_pitch) * 0.010, 0.82, 1.0))
	_body.position = Vector2(0, _heave)
	rotation = heading + PI * 0.5
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 4.0)
	if is_player:
		Game.hull_hp = hp
	_body.queue_redraw()

# =============== ÇİZİM ===============
func _draw_body() -> void:
	var L := 26.0 * size_mult
	var W := 9.0 * size_mult
	_body.draw_colored_polygon(_hull_pts(L + 3, W + 3), Color(0, 0, 0, 0.22))
	var col := _hull_color
	if hit_flash > 0.0:
		col = col.lerp(Color(1, 0.4, 0.3), hit_flash)
	if sinking:
		col = col.darkened(0.3)
	_body.draw_colored_polygon(_hull_pts(L, W), col)
	_body.draw_colored_polygon(_hull_pts(L * 0.82, W * 0.62), _hull_color.lightened(0.18))
	_draw_flag(L, W)
	var sail_open := 0.3 + 0.7 * throttle
	for my in [-0.42, 0.16]:
		var mc := Vector2(0, L * my)
		var sw := W * (0.75 + 0.45 * sail_open)
		var sh := L * 0.30 * (0.55 + 0.45 * sail_open)
		var bulge := _roll * 0.3
		var sail_col := _sail_color
		if fire_level > 0.3:
			sail_col = sail_col.lerp(Color("3a2a20"), fire_level)
		_body.draw_colored_polygon(PackedVector2Array([
			mc + Vector2(-sw + bulge, -sh), mc + Vector2(sw + bulge, -sh),
			mc + Vector2(sw * 0.8 + bulge, sh), mc + Vector2(-sw * 0.8 + bulge, sh),
		]), sail_col)
		_body.draw_line(mc + Vector2(0, -sh), mc + Vector2(0, sh), Color("2a1c10"), 2.0)
	_body.draw_circle(Vector2(0, -L), 3.0, _hull_color.darkened(0.2))
	if not is_player and not sinking and hp < max_hp:
		var f := clampf(hp / max_hp, 0, 1)
		var bw := W * 2.4
		_body.draw_rect(Rect2(-bw / 2, -L - 14, bw, 5), Color(0, 0, 0, 0.6))
		_body.draw_rect(Rect2(-bw / 2, -L - 14, bw * f, 5), Color(0.9, 0.3, 0.2) if f < 0.4 else Color(0.4, 0.8, 0.3))

func _hull_pts(L: float, W: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, -L), Vector2(W, -L * 0.4), Vector2(W, L * 0.6),
		Vector2(W * 0.5, L), Vector2(-W * 0.5, L), Vector2(-W, L * 0.6), Vector2(-W, -L * 0.4),
	])

## Ulus bayrağı (ensign) — geminin kıçında. Ulusu bununla ayırt edilir.
func _draw_flag(L: float, W: float) -> void:
	var fw := W * 2.1
	var fh := W * 1.35
	var x0 := -fw * 0.5
	var y0 := L * 0.5
	var white := Color("f4f1ea")
	# gönder
	_body.draw_line(Vector2(0, L * 0.42), Vector2(0, y0 + fh + 4), Color("22160c"), 2.5)
	match nation:
		"spain":
			_body.draw_rect(Rect2(x0, y0, fw, fh), Color("c7382e"))
			_body.draw_rect(Rect2(x0, y0 + fh * 0.30, fw, fh * 0.40), Color("f0c419"))
		"england":
			_body.draw_rect(Rect2(x0, y0, fw, fh), white)
			_body.draw_rect(Rect2(x0, y0 + fh * 0.38, fw, fh * 0.24), Color("cf2b2b"))
			_body.draw_rect(Rect2(-fw * 0.13, y0, fw * 0.26, fh), Color("cf2b2b"))
		"france":
			_body.draw_rect(Rect2(x0, y0, fw, fh), Color("28407e"))
			_body.draw_rect(Rect2(x0, y0 + fh * 0.38, fw, fh * 0.24), white)
			_body.draw_rect(Rect2(-fw * 0.13, y0, fw * 0.26, fh), white)
		_:  # korsan — Jolly Roger
			_body.draw_rect(Rect2(x0, y0, fw, fh), Color("121212"))
			Icons.draw(_body, "skull", Vector2(0, y0 + fh * 0.5), fh * 0.34, Color("ececec"))
	# ince çerçeve
	_body.draw_rect(Rect2(x0, y0, fw, fh), Color(0, 0, 0, 0.35), false, 1.5)

# =============== ATEŞ ===============
func fire_broadside(side: int) -> bool:
	if dead or sinking:
		return false
	if side < 0 and reload_l > 0.0: return false
	if side > 0 and reload_r > 0.0: return false
	var right := Vector2(-sin(heading), cos(heading))
	var dir := right * side
	var n := maxi(2, cannons / 2)
	var fwd := Vector2(cos(heading), sin(heading))
	var dmg := _shot_damage()
	var main := get_tree().current_scene
	for i in n:
		var off: Vector2 = fwd * lerpf(-22.0 * size_mult, 22.0 * size_mult, float(i) / maxf(1, n - 1))
		var spawn: Vector2 = global_position + off + dir * (12.0 * size_mult)
		var aim: Vector2 = dir.rotated(randf_range(-0.05, 0.05))
		main.call("spawn_cannonball", spawn, aim, dmg, self)
		main.call("spawn_muzzle", spawn, aim)
	velocity -= dir * 24.0
	ang_vel += -side * 0.12
	if side < 0: reload_l = _reload()
	else: reload_r = _reload()
	AudioManager.play("cannon", 0.0 if is_player else -5.0, randf_range(0.9, 1.1))
	if is_player:
		get_tree().call_group("camera", "add_shake", 8.0)
	return true

func _reload() -> float:
	return Game.reload_time() if is_player else 3.2

func _shot_damage() -> float:
	return Game.cannon_damage() if is_player else 8.0 + class_idx * 2.5

# =============== HASAR ===============
func take_damage(amt: float, from_pos: Vector2, attacker: Ship = null) -> void:
	if dead or sinking:
		return
	hp -= amt
	hit_flash = 1.0
	var main := get_tree().current_scene
	main.call("spawn_splinters", global_position, (global_position - from_pos).normalized())
	main.call("spawn_hit", from_pos.lerp(global_position, 0.5))
	AudioManager.play("hit", -6.0, randf_range(0.9, 1.2))
	if randf() < 0.22:
		fire_level = clampf(fire_level + randf_range(0.15, 0.35), 0.0, 1.0)
	if is_player:
		get_tree().call_group("camera", "add_shake", 5.0)
		Game.hull_hp = hp
	if hp <= 0.0:
		_begin_sink()
	elif hp <= max_hp * 0.4 and attacker and attacker.is_player and not is_player:
		boarded_by_player.emit(self)

func douse_fire(amount: float = 0.4) -> void:
	fire_level = clampf(fire_level - amount, 0.0, 1.0)

# =============== BATMA ===============
func _begin_sink() -> void:
	if sinking: return
	sinking = true
	sink_t = 0.0
	var main := get_tree().current_scene
	main.call("spawn_debris", global_position, 8 + class_idx * 3)
	main.call("spawn_explosion", global_position)
	AudioManager.play("explosion", -2.0)
	if is_player:
		get_tree().call_group("camera", "add_shake", 24.0)

func _process_sink(delta: float) -> void:
	sink_t += delta
	_roll = lerp(_roll, 1.4, clampf(delta * 1.5, 0, 1))
	modulate.a = clampf(1.0 - sink_t / 3.0, 0.0, 1.0)
	global_position += velocity * delta * 0.3
	velocity *= 0.96
	if sink_t >= 3.0 and not dead:
		dead = true
		died.emit(self)
		queue_free()

# =============== PARÇACIKLAR ===============
func _setup_particles() -> void:
	_fire_ps = _mk_particles(Color(1.0, 0.6, 0.15), 16.0, 40, 1.4, 90.0)
	_smoke_ps = _mk_particles(Color(0.2, 0.2, 0.22, 0.6), 28.0, 26, 2.6, 40.0)
	add_child(_smoke_ps)
	add_child(_fire_ps)
	_fire_ps.emitting = false
	_smoke_ps.emitting = false

func _mk_particles(col: Color, scale_px: float, amount: int, life: float, vel: float) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.z_index = 3
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, -1, 0)
	m.spread = 40.0
	m.gravity = Vector3(0, -25, 0)
	m.initial_velocity_min = vel * 0.4
	m.initial_velocity_max = vel
	m.scale_min = scale_px * 0.4
	m.scale_max = scale_px
	m.color = col
	var grad := Gradient.new()
	grad.set_color(0, col)
	grad.set_color(1, Color(col.r, col.g, col.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	m.color_ramp = gt
	p.process_material = m
	return p

func _update_particles() -> void:
	var on := fire_level > 0.05 and not dead
	_fire_ps.emitting = on
	_smoke_ps.emitting = on or (sinking and sink_t < 2.0)
	if _fire_ps.process_material:
		(_fire_ps.process_material as ParticleProcessMaterial).initial_velocity_max = 60.0 + fire_level * 120.0
	_fire_ps.amount = maxi(1, int(8 + fire_level * 50))
