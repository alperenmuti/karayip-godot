extends Node2D
class_name Ship
## Gemi: yelken/dümen fiziği + dalga yalpalaması + hasar + ateş + batma.
## Oyuncu ve tüm AI gemileri bunu kullanır.

signal died(ship: Ship)
signal boarded_by_player(ship: Ship)   # oyuncu yağma menzilinde vurulmuş düşman

# ---- kimlik ----
var faction: String = "merchant"   # player | navy | pirate | merchant | fleet
var nation: String = "spain"       # spain | england | france | pirate
var class_idx: int = 0
var is_player: bool = false

# ---- fizik durumu ----
var velocity: Vector2 = Vector2.ZERO
var heading: float = 0.0            # bakış açısı (rad)
var ang_vel: float = 0.0
var sail_target: float = 0.0        # 0..1 istenen yelken
var sail: float = 0.0               # 0..1 anlık
var rudder: float = 0.0             # -1..1

# ---- savaş/durum ----
var max_hp: float = 100.0
var hp: float = 100.0
var cannons: int = 6
var fire_level: float = 0.0         # 0..1 yangın şiddeti
var reload_l: float = 0.0
var reload_r: float = 0.0
var sinking: bool = false
var sink_t: float = 0.0
var dead: bool = false
var hit_flash: float = 0.0
var size_mult: float = 1.0

# ---- görsel ----
var _body: Node2D
var _fire_ps: GPUParticles2D
var _smoke_ps: GPUParticles2D
var _roll: float = 0.0
var _pitch: float = 0.0
var _heave: float = 0.0
var _hull_color: Color = Color("6b4a2b")
var _sail_color: Color = Color("efe7d0")

# ---- kontrol tuning ----
const ACCEL := 1.8
const FWD_DRAG := 0.35
const LAT_DRAG := 3.2      # omurga: yana kaymayı bastırır
const ANG_DAMP := 2.6

func setup(cfg: Dictionary) -> void:
	faction = cfg.get("faction", "merchant")
	nation = cfg.get("nation", "spain")
	class_idx = int(cfg.get("class_idx", 0))
	is_player = faction == "player"
	heading = cfg.get("heading", randf() * TAU)
	var cls: Dictionary = Game.SHIP_CLASSES[class_idx]
	size_mult = float(cls.size)
	if is_player:
		max_hp = Game.max_hull()
		hp = Game.hull_hp
		cannons = Game.cannon_count()
	else:
		max_hp = float(cls.hull) * (0.7 + randf() * 0.5)
		hp = max_hp
		cannons = int(cls.cannons)
	_hull_color = Color("5a3d22") if faction != "player" else Color("7a5230")
	if nation == "spain": _sail_color = Color("e8d9c0")
	elif nation == "england": _sail_color = Color("efe7d0")
	elif nation == "france": _sail_color = Color("dfe6ef")
	else: _sail_color = Color("cfc7b6")

func _ready() -> void:
	add_to_group("ships")
	if faction != "player":
		add_to_group("enemies" if _is_hostile_faction() else "neutral")
	_body = Node2D.new()
	add_child(_body)
	_body.z_index = 1
	_body.draw.connect(_draw_body)
	_setup_particles()
	_body.queue_redraw()

func hit_radius() -> float:
	return 20.0 * size_mult

func _is_hostile_faction() -> bool:
	return faction == "navy" or faction == "pirate"

# =============== FİZİK ===============
func _physics_process(delta: float) -> void:
	if dead:
		return
	if sinking:
		_process_sink(delta)
		return

	sail = lerp(sail, sail_target, clampf(delta * 2.5, 0.0, 1.0))

	var fwd := Vector2(cos(heading), sin(heading))
	var right := Vector2(-sin(heading), cos(heading))

	# yelken itişi (rüzgar verimine bağlı)
	var eff := Wind.sail_efficiency(heading)
	var target_speed := _top_speed() * sail * (0.25 + 0.75 * eff)
	var v_fwd := velocity.dot(fwd)
	var v_lat := velocity.dot(right)

	v_fwd = lerp(v_fwd, target_speed, clampf(delta * ACCEL, 0.0, 1.0))
	v_fwd *= 1.0 - FWD_DRAG * delta
	v_lat *= 1.0 - clampf(LAT_DRAG * delta, 0.0, 0.95)   # omurga sürüklenmesi

	# rüzgar leeway (yana itme)
	v_lat += Wind.lateral_push(heading).dot(right) * 8.0 * delta

	velocity = fwd * v_fwd + right * v_lat

	# dümen: otorite hıza bağlı ("way on")
	var way := clampf(absf(v_fwd) / 60.0, 0.0, 1.0)
	var target_ang := rudder * _turn_rate() * way
	ang_vel = lerp(ang_vel, target_ang, clampf(delta * ANG_DAMP, 0.0, 1.0))
	heading += ang_vel * delta

	global_position += velocity * delta

	# yangın gövdeyi yer
	if fire_level > 0.0:
		hp -= fire_level * 6.0 * delta
		fire_level = clampf(fire_level - delta * 0.02, 0.0, 1.0)  # yavaşça söner ama...
		if randf() < 0.3 * delta * 60.0 * 0.016:
			fire_level = clampf(fire_level + 0.01, 0.0, 1.0)      # ...yeniden alevlenir
		if hp <= 0.0:
			_begin_sink()
	_update_reload(delta)
	_update_particles()

func _update_reload(delta: float) -> void:
	if reload_l > 0.0: reload_l -= delta
	if reload_r > 0.0: reload_r -= delta

func _top_speed() -> float:
	if is_player:
		return Game.top_speed()
	return 150.0 * float(Game.SHIP_CLASSES[class_idx].speed) * 0.9

func _turn_rate() -> float:
	if is_player:
		return Game.turn_rate()
	return 1.7 / size_mult

# =============== YALPALAMA (görsel) ===============
func _process(delta: float) -> void:
	if not _body:
		return
	var fwd := Vector2(cos(heading), sin(heading))
	var right := Vector2(-sin(heading), cos(heading))
	var slope := WaveField.slope_at(global_position)
	var roll_t := slope.dot(right) * 1.6
	var pitch_t := slope.dot(fwd) * 1.6
	# rüzgar yatması (heel), rüzgaraltına doğru
	var heel := Wind.heel_amount(heading)
	var lee_sign: float = signf(Wind.toward.dot(right))
	roll_t += lee_sign * heel * 0.9
	_roll = lerp(_roll, roll_t, clampf(delta * 4.0, 0.0, 1.0))
	_pitch = lerp(_pitch, pitch_t, clampf(delta * 4.0, 0.0, 1.0))
	_heave = lerp(_heave, WaveField.height_at(global_position) * 0.12, clampf(delta * 3.0, 0.0, 1.0))

	# sahte-3D: skew=roll, scale.y squash=pitch, y-offset=heave
	_body.skew = clampf(_roll * 0.02, -0.35, 0.35)
	_body.scale = Vector2(1.0, clampf(1.0 - absf(_pitch) * 0.010, 0.8, 1.0))
	_body.position = Vector2(0, _heave)
	_body.rotation = 0.0
	rotation = heading + PI * 0.5   # gövde ileri baksın (çizim +Y ileri)

	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta * 4.0)
	if is_player:
		Game.hull_hp = hp
	_body.queue_redraw()

# =============== ÇİZİM ===============
func _draw() -> void:
	pass   # gövde _body'de çizilir; kök sadece transform

func _draw_body() -> void:
	var L := 26.0 * size_mult   # yarı-uzunluk
	var W := 9.0 * size_mult    # yarı-genişlik
	# gölge
	_body.draw_colored_polygon(_hull_pts(L + 2, W + 2, 4), Color(0, 0, 0, 0.25))
	# gövde
	var col := _hull_color
	if hit_flash > 0.0:
		col = col.lerp(Color(1, 0.4, 0.3), hit_flash)
	if sinking:
		col = col.darkened(0.3)
	_body.draw_colored_polygon(_hull_pts(L, W, 0), col)
	# güverte
	_body.draw_colored_polygon(_hull_pts(L * 0.82, W * 0.62, 0), _hull_color.lightened(0.18))
	# nation bandı (kıç)
	_body.draw_rect(Rect2(-W * 0.7, L * 0.55, W * 1.4, 5), Game.NATIONS[nation].color)
	# direkler + yelken (yelken doluluğu görünsün)
	var sail_open := 0.25 + 0.75 * sail
	for my in [-0.35, 0.25]:
		var mc := Vector2(0, L * my)
		var sw := W * (1.4 + 0.9 * sail_open)
		var sh := L * 0.32 * (0.5 + 0.5 * sail_open)
		# yelken rüzgarla şişer (roll yönünde hafif kayar)
		var bulge := _roll * 0.4
		var sail_col := _sail_color
		if fire_level > 0.3:
			sail_col = sail_col.lerp(Color("3a2a20"), fire_level)
		_body.draw_colored_polygon(PackedVector2Array([
			mc + Vector2(-sw + bulge, -sh),
			mc + Vector2(sw + bulge, -sh),
			mc + Vector2(sw * 0.8 + bulge, sh),
			mc + Vector2(-sw * 0.8 + bulge, sh),
		]), sail_col)
		_body.draw_line(mc + Vector2(0, -sh), mc + Vector2(0, sh), Color("2a1c10"), 2.0)
	# pruva süsü
	_body.draw_circle(Vector2(0, -L), 2.5, _hull_color.darkened(0.2))
	# can çubuğu (düşman)
	if not is_player and not sinking and hp < max_hp:
		var f := clampf(hp / max_hp, 0, 1)
		var bw := W * 2.2
		_body.draw_rect(Rect2(-bw / 2, -L - 10, bw, 3), Color(0, 0, 0, 0.6))
		_body.draw_rect(Rect2(-bw / 2, -L - 10, bw * f, 3), Color(0.9, 0.3, 0.2) if f < 0.4 else Color(0.4, 0.8, 0.3))

func _hull_pts(L: float, W: float, _pad: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0, -L),          # pruva
		Vector2(W, -L * 0.4),
		Vector2(W, L * 0.6),
		Vector2(W * 0.5, L),     # kıç
		Vector2(-W * 0.5, L),
		Vector2(-W, L * 0.6),
		Vector2(-W, -L * 0.4),
	])

# =============== ATEŞ (borda) ===============
## side: -1 sol, +1 sağ. Menzildeki düşmana otomatik yardımla.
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
		var spawn: Vector2 = global_position + off + dir * (10.0 * size_mult)
		var aim: Vector2 = dir.rotated(randf_range(-0.06, 0.06))
		main.call("spawn_cannonball", spawn, aim, dmg, self)
		main.call("spawn_muzzle", spawn, aim)
	# geri tepme
	velocity -= dir * 26.0
	ang_vel += -side * 0.15
	if side < 0: reload_l = _reload()
	else: reload_r = _reload()
	AudioManager.play("cannon", -4.0 if not is_player else 0.0, randf_range(0.9, 1.1))
	if is_player:
		get_tree().call_group("camera", "add_shake", 6.0)
	return true

func _reload() -> float:
	if is_player: return Game.reload_time()
	return 3.2

func _shot_damage() -> float:
	if is_player: return Game.cannon_damage()
	return 8.0 + class_idx * 2.5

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
	# yangın şansı
	if randf() < 0.22:
		fire_level = clampf(fire_level + randf_range(0.15, 0.35), 0.0, 1.0)
	if is_player:
		get_tree().call_group("camera", "add_shake", 4.0)
		Game.hull_hp = hp
	if hp <= 0.0:
		_begin_sink()
	elif hp <= max_hp * 0.4 and attacker and attacker.is_player and not is_player:
		boarded_by_player.emit(self)   # yağma fırsatı

## Yangını söndür (oyuncu aksiyonu / kova zinciri).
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
		get_tree().call_group("camera", "add_shake", 20.0)

func _process_sink(delta: float) -> void:
	sink_t += delta
	# yana yatıp suya gömülür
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
	_fire_ps = _mk_particles(Color(1.0, 0.6, 0.15), 12.0, 40, 1.4, 90.0)
	_smoke_ps = _mk_particles(Color(0.2, 0.2, 0.22, 0.6), 22.0, 26, 2.6, 40.0)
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
