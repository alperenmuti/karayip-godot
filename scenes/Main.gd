extends Node2D
## Dünya kurucusu: deniz, kamera, oyuncu, limanlar, AI, efekt fabrikaları, gündüz/gece.

const ShipScript := preload("res://scenes/Ship.gd")
const CannonballScript := preload("res://scenes/Cannonball.gd")
const AIControllerScript := preload("res://scripts/ai/AIController.gd")
const PortScript := preload("res://scenes/Port.gd")
const HUDScript := preload("res://scripts/ui/HUD.gd")

const WORLD := Vector2(6400, 6400)

var player: Ship
var cam: Camera2D
var hud: CanvasLayer
var sea_rect: ColorRect
var day_tint: CanvasModulate
var ports: Array = []
var _shake: float = 0.0
var _spawn_timer: float = 3.0
var _near_port: Node = null
var _plunder_target: Ship = null
var paused_menu: bool = false

func _ready() -> void:
	randomize()
	_build_sea()
	_build_camera()
	_build_world()
	_spawn_player()
	_build_day_night()
	_build_hud()
	if Game.has_save():
		pass  # yükleme HUD ana menüsünden; şimdilik yeni oyun
	Game.notify.connect(_on_notify)
	if "--shot" in OS.get_cmdline_user_args():
		_auto_shot()

func _auto_shot() -> void:
	# geliştirme yardımcısı: birkaç saniye sonra ekran görüntüsü alıp çıkar
	player.sail_target = 0.8
	await get_tree().create_timer(3.0).timeout
	player.fire_broadside(1)
	await get_tree().create_timer(0.4).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("C:/Users/user/AppData/Local/Temp/claude/C--Users-user/c48cee7d-d125-4544-8703-382c0910a5c0/scratchpad/shot.png")
	get_tree().quit()

# ================= DENİZ =================
func _build_sea() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	sea_rect = ColorRect.new()
	sea_rect.anchor_right = 1.0
	sea_rect.anchor_bottom = 1.0
	sea_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	sea_rect.material = mat
	layer.add_child(sea_rect)

# ================= KAMERA =================
func _build_camera() -> void:
	cam = Camera2D.new()
	cam.zoom = Vector2(1.4, 1.4)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	add_child(cam)
	cam.make_current()
	add_to_group("camera")

func add_shake(amount: float) -> void:
	_shake = minf(_shake + amount, 30.0)

# ================= DÜNYA =================
func _build_world() -> void:
	var names := {
		"spain": ["Havana", "Cartagena", "San Juan", "Veracruz"],
		"england": ["Port Royal", "Nassau", "Kingston"],
		"france": ["Tortuga", "Petit-Goâve", "Léogâne"],
	}
	var good_ids := []
	for g in Game.GOODS:
		good_ids.append(g.id)
	var i := 0
	for nat in names:
		for pn in names[nat]:
			var ang := (float(i) / 10.0) * TAU + randf_range(-0.2, 0.2)
			var rad := randf_range(1400, 2900)
			var pos := WORLD * 0.5 + Vector2(cos(ang), sin(ang)) * rad
			var port = PortScript.new()
			port.setup({
				"name": pn, "nation": nat, "seed": i + 1,
				"specialty": good_ids[i % good_ids.size()],
			})
			port.global_position = pos
			add_child(port)
			ports.append(port)
			i += 1

func _spawn_player() -> void:
	player = ShipScript.new()
	player.setup({"faction": "player", "nation": "pirate", "class_idx": Game.class_idx})
	player.global_position = WORLD * 0.5
	add_child(player)
	player.died.connect(_on_player_died)
	player.boarded_by_player.connect(func(_s): pass)

# ================= GÜNDÜZ / GECE =================
func _build_day_night() -> void:
	day_tint = CanvasModulate.new()
	add_child(day_tint)

func _update_day_night() -> void:
	var d := clampf(sin(Game.time_of_day * TAU - 1.2) * 0.5 + 0.6, 0.0, 1.0)
	var night := Color(0.30, 0.36, 0.55)
	var day := Color(1.0, 1.0, 0.98)
	day_tint.color = night.lerp(day, d)

# ================= HUD =================
func _build_hud() -> void:
	hud = HUDScript.new()
	add_child(hud)
	hud.fire_pressed.connect(_on_fire)
	hud.action_pressed.connect(_on_action)
	hud.douse_pressed.connect(func(): if player and not player.dead: player.douse_fire())

# ================= DÖNGÜ =================
func _process(delta: float) -> void:
	_update_shader()
	_update_day_night()
	_update_camera(delta)
	if hud:
		hud.set_context(_near_port, _plunder_target)

func _physics_process(delta: float) -> void:
	if not player or player.dead:
		return
	_control_player(delta)
	_check_interactions()
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = randf_range(6.0, 12.0)
		_maybe_spawn_ai()

func _update_shader() -> void:
	if not sea_rect or not sea_rect.material:
		return
	var m := sea_rect.material as ShaderMaterial
	var vp := get_viewport().get_visible_rect().size
	m.set_shader_parameter("cam_pos", cam.global_position)
	m.set_shader_parameter("view_size", vp)
	m.set_shader_parameter("zoom", 1.0 / cam.zoom.x)
	m.set_shader_parameter("roughness", WaveField.roughness)
	m.set_shader_parameter("wind_dir", Wind.toward)
	m.set_shader_parameter("time_of_day", Game.time_of_day)

func _update_camera(delta: float) -> void:
	if player and not player.dead:
		cam.global_position = player.global_position
	if _shake > 0.05:
		cam.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
		_shake = lerp(_shake, 0.0, clampf(delta * 6.0, 0, 1))
	else:
		cam.offset = Vector2.ZERO

# ================= OYUNCU KONTROLÜ =================
func _control_player(delta: float) -> void:
	if paused_menu:
		player.sail_target = lerp(player.sail_target, 0.15, delta)
		return
	var joy: Vector2 = hud.joy_vec if hud else Vector2.ZERO
	# dümen
	var helm := Input.get_axis("helm_left", "helm_right") + joy.x
	player.rudder = clampf(helm, -1.0, 1.0)
	# yelken (joystick yukarı = aç)
	var sail_in := 0.0
	if Input.is_action_pressed("sail_up"): sail_in += 1.0
	if Input.is_action_pressed("sail_down"): sail_in -= 1.0
	sail_in += -joy.y
	player.sail_target = clampf(player.sail_target + sail_in * delta * 1.2, 0.0, 1.0)
	# ateş (klavye)
	if Input.is_action_just_pressed("fire_left"): _on_fire(-1)
	if Input.is_action_just_pressed("fire_right"): _on_fire(1)
	if Input.is_action_just_pressed("action"): _on_action()

func _on_fire(side: int) -> void:
	if player and not player.dead:
		player.fire_broadside(side)

func _on_action() -> void:
	if _plunder_target and is_instance_valid(_plunder_target):
		_plunder(_plunder_target)
	elif _near_port:
		hud.open_port(_near_port)

# ================= ETKİLEŞİM =================
func _check_interactions() -> void:
	_near_port = null
	for p in ports:
		if is_instance_valid(p) and player.global_position.distance_to(p.global_position) < 180.0:
			_near_port = p
			break
	_plunder_target = null
	var best := 240.0
	for s in get_tree().get_nodes_in_group("enemies"):
		var ship := s as Ship
		if not is_instance_valid(ship) or ship.dead or ship.sinking:
			continue
		if ship.hp <= ship.max_hp * 0.4:
			var d := player.global_position.distance_to(ship.global_position)
			if d < best:
				best = d
				_plunder_target = ship

func _plunder(ship: Ship) -> void:
	var loot := 80 + ship.class_idx * 120 + randi() % 100
	Game.add_gold(loot)
	Game.add_fame(8)
	AudioManager.play("coin")
	# filoya katma şansı (yeterince sağlamsa)
	if ship.hp > ship.max_hp * 0.2 and Game.fleet.size() < 4 and randf() < 0.6:
		Game.add_to_fleet(ship.class_idx, ship.nation)
		ship.faction = "fleet"
		ship.nation = "pirate"
		ship.remove_from_group("enemies")
		ship.add_to_group("neutral")
		ship.hp = ship.max_hp * 0.5
	else:
		Game.notify.emit("Gemi yağmalandı: +%d altın 💰" % loot, "good")
		ship._begin_sink()
	# ulus itibarı düşer
	if Game.rep.has(ship.nation):
		Game.change_rep(ship.nation, -6)

func _maybe_spawn_ai() -> void:
	var live := get_tree().get_nodes_in_group("ships").size()
	if live > 14:
		return
	var roll := randf()
	var faction := "merchant"
	var nations := ["spain", "england", "france"]
	var nat: String = nations[randi() % nations.size()]
	if roll < 0.35:
		faction = "navy"
	elif roll < 0.55:
		faction = "pirate"
		nat = "pirate"
	var cidx := 0
	if faction == "navy": cidx = randi() % 4
	elif faction == "merchant": cidx = randi() % 3
	else: cidx = randi() % 3
	var s = ShipScript.new()
	s.setup({"faction": faction, "nation": nat, "class_idx": cidx})
	# oyuncunun uzağında bir kenarda doğ
	var edge := Vector2(randf_range(0, WORLD.x), randf_range(0, WORLD.y))
	if player.global_position.distance_to(edge) < 900:
		edge += (edge - player.global_position).normalized() * 1200
	s.global_position = edge
	add_child(s)
	var brain = AIControllerScript.new()
	s.add_child(brain)
	brain.init(s, player)

# ================= EFEKT FABRİKALARI =================
func spawn_cannonball(pos: Vector2, dir: Vector2, dmg: float, owner: Ship) -> void:
	var c = CannonballScript.new()
	add_child(c)
	c.setup(pos, dir, dmg, owner)

func spawn_muzzle(pos: Vector2, dir: Vector2) -> void:
	_burst(pos, Color(1.0, 0.85, 0.4), 8, 140.0, 0.35, 10.0, 30.0, dir)
	_burst(pos, Color(0.3, 0.3, 0.32, 0.7), 10, 50.0, 1.2, 16.0, 60.0, dir)

func spawn_splinters(pos: Vector2, dir: Vector2) -> void:
	_burst(pos, Color(0.55, 0.38, 0.20), 14, 160.0, 0.7, 6.0, 55.0, dir)

func spawn_hit(pos: Vector2) -> void:
	_burst(pos, Color(1.0, 0.7, 0.3), 10, 120.0, 0.3, 7.0, 180.0, Vector2.ZERO)

func spawn_splash(pos: Vector2) -> void:
	_burst(pos, Color(0.8, 0.9, 0.95, 0.9), 12, 100.0, 0.5, 8.0, 140.0, Vector2(0, -1))
	AudioManager.play("splash", -12.0, randf_range(0.9, 1.2))

func spawn_debris(pos: Vector2, count: int) -> void:
	_burst(pos, Color(0.5, 0.35, 0.18), count, 180.0, 1.6, 9.0, 120.0, Vector2.ZERO)

func spawn_explosion(pos: Vector2) -> void:
	_burst(pos, Color(1.0, 0.6, 0.2), 26, 220.0, 0.9, 16.0, 150.0, Vector2.ZERO)
	_burst(pos, Color(0.15, 0.15, 0.16, 0.7), 20, 90.0, 2.4, 26.0, 40.0, Vector2(0, -1))

## Tek-atış parçacık patlaması, ömür sonunda kendini siler.
func _burst(pos: Vector2, col: Color, amount: int, speed: float, life: float, scale_px: float, grav: float, dir: Vector2) -> void:
	var p := GPUParticles2D.new()
	p.global_position = pos
	p.amount = maxi(1, amount)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.9
	p.z_index = 5
	var m := ParticleProcessMaterial.new()
	if dir != Vector2.ZERO:
		m.direction = Vector3(dir.x, dir.y, 0)
		m.spread = 25.0
	else:
		m.direction = Vector3(0, -1, 0)
		m.spread = 180.0
	m.initial_velocity_min = speed * 0.3
	m.initial_velocity_max = speed
	m.gravity = Vector3(0, grav, 0)
	m.scale_min = scale_px * 0.4
	m.scale_max = scale_px
	m.damping_min = 20.0
	m.damping_max = 60.0
	var grad := Gradient.new()
	grad.set_color(0, col)
	grad.set_color(1, Color(col.r, col.g, col.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	m.color_ramp = gt
	p.process_material = m
	add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

# ================= OLAYLAR =================
func _on_player_died(_s: Ship) -> void:
	if hud:
		hud.show_game_over()

func _on_notify(text: String, kind: String) -> void:
	if hud:
		hud.toast(text, kind)
