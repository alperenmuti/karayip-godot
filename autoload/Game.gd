extends Node
## Merkezi oyun durumu ve veri-güdümlü sistemler.
## Altın, itibar, şöhret, tayfa mikro-yönetimi, filo, ekonomi, devlet kurma.

signal gold_changed(v: int)
signal stats_changed
signal day_passed(day: int)
signal notify(text: String, kind: String)   # kind: info/good/bad/epic
signal state_founded(nation_name: String)

# ---- Uluslar ----
const NATIONS := {
	"spain":   {"name": "İspanya",   "color": Color("c7382e"), "flag": "🇪🇸"},
	"england": {"name": "İngiltere", "color": Color("cf9b2c"), "flag": "🏴"},
	"france":  {"name": "Fransa",    "color": Color("3a6ea5"), "flag": "🇫🇷"},
	"pirate":  {"name": "Korsanlar", "color": Color("2b2b2b"), "flag": "🏴‍☠️"},
}

# ---- Mallar (ticaret) ----
const GOODS := [
	{"id": "rom",     "name": "Rom",         "base": 40},
	{"id": "seker",   "name": "Şeker",       "base": 25},
	{"id": "baharat", "name": "Baharat",     "base": 70},
	{"id": "kumas",   "name": "Kumaş",       "base": 55},
	{"id": "silah",   "name": "Silah",       "base": 90},
	{"id": "kule",    "name": "Altın Külçe", "base": 160},
	{"id": "erzak",   "name": "Erzak",       "base": 18},
]

# ---- Gemi sınıfları (bayrak gemisi) ----
const SHIP_CLASSES := [
	{"name": "Şalup",         "hull": 90,  "crew": 30,  "cannons": 6,  "speed": 1.18, "size": 0.85, "hold": 40},
	{"name": "Briganti",     "hull": 150, "crew": 60,  "cannons": 10, "speed": 1.06, "size": 1.05, "hold": 80},
	{"name": "Firkateyn",    "hull": 250, "crew": 110, "cannons": 16, "speed": 0.96, "size": 1.30, "hold": 140},
	{"name": "Kalyon",       "hull": 400, "crew": 180, "cannons": 24, "speed": 0.84, "size": 1.62, "hold": 240},
	{"name": "Kadırga-i Şah", "hull": 600, "crew": 280, "cannons": 34, "speed": 0.76, "size": 1.95, "hold": 380},
]

# ================= DURUM =================
var gold: int = 500
var fame: int = 0
var rep := {"spain": 0, "england": 0, "france": 0}
var ports_owned: int = 0
var phase: String = "pirate"           # pirate | nation
var nation_name: String = ""

# Gemi yükseltmeleri (1..5)
var class_idx: int = 0
var lvl := {"hull": 1, "cannon": 1, "sail": 1, "hold": 1}
var hull_hp: float = 90.0              # anlık gövde canı

# Tayfa mikro-yönetimi
var crew: int = 18
var morale: float = 70.0               # 0..100
var supplies: float = 12.0             # gün cinsinden erzak
var rum: float = 6.0                   # gün cinsinden rom
var wage_owed: int = 0                 # birikmiş ödenmemiş maaş
var daily_wage: int = 3                # tayfa başı günlük

# Ambar (ticaret malları)
var cargo := {}                        # good_id -> miktar

# Filo (ele geçirilen gemiler)
var fleet: Array = []                  # her biri {class_idx, hp, max_hp, nation}

# Zaman
var day: int = 1
var time_of_day: float = 0.30          # 0..1 (0.30 sabah)
const DAY_LENGTH := 150.0              # bir gün = 150 sn
var storm_timer: float = 220.0
var storm: bool = false

# ---------------------------------------------------
func _ready() -> void:
	_setup_input()
	for g in GOODS:
		cargo[g.id] = 0
	hull_hp = max_hull()

## Tüm çalışma-zamanı durumunu başlangıca döndürür (yeniden başlatma için).
func new_game() -> void:
	gold = 500
	fame = 0
	rep = {"spain": 0, "england": 0, "france": 0}
	ports_owned = 0
	phase = "pirate"
	nation_name = ""
	class_idx = 0
	lvl = {"hull": 1, "cannon": 1, "sail": 1, "hold": 1}
	crew = 18
	morale = 70.0
	supplies = 12.0
	rum = 6.0
	wage_owed = 0
	fleet = []
	day = 1
	time_of_day = 0.30
	storm_timer = 220.0
	storm = false
	for g in GOODS:
		cargo[g.id] = 0
	hull_hp = max_hull()
	WaveField.set_storm(false)

func _process(delta: float) -> void:
	time_of_day += delta / DAY_LENGTH
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		_daily_tick()
	# Fırtına döngüsü (sadece dalgalar büyür)
	storm_timer -= delta
	if storm_timer <= 0.0:
		storm = not storm
		WaveField.set_storm(storm)
		storm_timer = randf_range(150.0, 280.0) if storm else randf_range(120.0, 220.0)
		notify.emit("⛈️ Fırtına! Dalgalar yükseliyor." if storm else "🌤️ Deniz sakinledi.", "bad" if storm else "good")

# ================= TÜRETİLMİŞ İSTATİSTİKLER =================
func ship_class() -> Dictionary:
	return SHIP_CLASSES[class_idx]

func max_hull() -> float:
	return float(ship_class().hull) * (1.0 + 0.20 * (lvl.hull - 1))

func cannon_count() -> int:
	return int(ship_class().cannons) + (lvl.cannon - 1) * 2

func reload_time() -> float:
	return maxf(1.1, 2.8 - 0.30 * (lvl.cannon - 1))

func cannon_damage() -> float:
	return 10.0 + 4.0 * (lvl.cannon - 1) + crew_combat_bonus() * 6.0

func top_speed() -> float:
	# px/sn
	return (150.0 * float(ship_class().speed)) * (1.0 + 0.14 * (lvl.sail - 1))

func turn_rate() -> float:
	return (1.7 / float(ship_class().size)) * (1.0 + 0.08 * (lvl.sail - 1))

func hold_cap() -> int:
	return int(ship_class().hold) * lvl.hold

func crew_cap() -> int:
	return int(ship_class().crew)

func min_crew() -> int:
	return int(crew_cap() * 0.35)

## Tayfa/moral savaş çarpanı 0..~1
func crew_combat_bonus() -> float:
	var fill := clampf(float(crew) / float(maxi(1, crew_cap())), 0.0, 1.0)
	var mor := clampf(morale / 100.0, 0.2, 1.0)
	return fill * mor

func cargo_used() -> int:
	var s := 0
	for k in cargo:
		s += int(cargo[k])
	return s

# ================= EKONOMİ =================
func add_gold(v: int) -> void:
	gold = maxi(0, gold + v)
	gold_changed.emit(gold)

func can_afford(v: int) -> bool:
	return gold >= v

func spend(v: int) -> bool:
	if gold < v:
		notify.emit("Yeterli altın yok.", "bad")
		return false
	add_gold(-v)
	return true

## Bir limanda malın fiyatı (uzmanlık + günlük dalgalanma ile).
func price_of(good_id: String, port: Dictionary) -> int:
	var base := 0
	for g in GOODS:
		if g.id == good_id:
			base = g.base
	var mult := 1.0
	if port.get("specialty", "") == good_id:
		mult *= 0.65   # uzmanlık limanı ucuz üretir
	# limanın kendi fiyat sapması (deterministik)
	var seed_v := float((port.get("seed", 1) * 31 + good_id.hash()) % 100) / 100.0
	mult *= 0.75 + seed_v * 0.7
	# günlük dalgalanma
	mult *= 0.9 + 0.2 * sin(day * 0.7 + good_id.hash() % 7)
	return maxi(1, int(round(base * mult)))

# ================= YÜKSELTME =================
func upgrade_cost(kind: String) -> int:
	var l: int = lvl.get(kind, 1)
	return int(250 * pow(1.9, l - 1) * (1.0 + class_idx * 0.5))

func upgrade(kind: String) -> bool:
	if not lvl.has(kind):
		return false
	if lvl[kind] >= 5:
		notify.emit("Bu bölüm zaten en üst seviyede.", "info")
		return false
	var cost := upgrade_cost(kind)
	if not spend(cost):
		return false
	lvl[kind] += 1
	if kind == "hull":
		hull_hp = max_hull()
	stats_changed.emit()
	notify.emit("Gemi geliştirildi: %s Lv%d" % [kind, lvl[kind]], "good")
	return true

func next_class_cost() -> int:
	if class_idx >= SHIP_CLASSES.size() - 1:
		return -1
	return int(2500 * pow(2.3, class_idx))

func buy_next_class() -> bool:
	var c := next_class_cost()
	if c < 0:
		notify.emit("En büyük bayrak gemisine sahipsin.", "info")
		return false
	if not spend(c):
		return false
	class_idx += 1
	lvl = {"hull": 1, "cannon": 1, "sail": 1, "hold": 1}
	hull_hp = max_hull()
	fame += 40
	stats_changed.emit()
	notify.emit("Yeni bayrak gemisi: %s! 🚢" % ship_class().name, "epic")
	return true

# ================= İTİBAR / ŞÖHRET =================
func change_rep(nation: String, amt: int) -> void:
	if rep.has(nation):
		rep[nation] = clampi(rep[nation] + amt, -100, 100)
		stats_changed.emit()

func add_fame(v: int) -> void:
	fame += v
	stats_changed.emit()

func hostile_with(nation: String) -> bool:
	return rep.get(nation, 0) <= -25

# ================= TAYFA =================
func hire_crew(n: int, cost_each: int = 12) -> void:
	var space := crew_cap() - crew
	n = clampi(n, 0, space)
	if n <= 0:
		notify.emit("Tayfa kapasitesi dolu.", "info")
		return
	if not spend(n * cost_each):
		return
	crew += n
	stats_changed.emit()
	notify.emit("%d tayfa alındı." % n, "good")

func buy_supplies(days: int, cost_each: int = 15) -> void:
	if not spend(days * cost_each):
		return
	supplies += days
	stats_changed.emit()
	notify.emit("%d günlük erzak alındı." % days, "good")

func buy_rum(days: int, cost_each: int = 22) -> void:
	if not spend(days * cost_each):
		return
	rum += days
	morale = clampf(morale + 4, 0, 100)
	stats_changed.emit()
	notify.emit("Meyhaneden rom alındı. 🍺", "good")

func pay_wages() -> void:
	if wage_owed <= 0:
		notify.emit("Ödenmemiş maaş yok.", "info")
		return
	if not spend(wage_owed):
		return
	morale = clampf(morale + 12, 0, 100)
	wage_owed = 0
	stats_changed.emit()
	notify.emit("Maaşlar ödendi, moral yükseldi.", "good")

func _daily_tick() -> void:
	day += 1
	# Erzak tüketimi
	var need := crew * 0.045
	if supplies >= need:
		supplies -= need
	else:
		supplies = 0.0
		morale -= 9.0
		notify.emit("🍖 Erzak tükendi! Tayfa aç, moral düşüyor.", "bad")
	# Rom (moral takviyesi/eksikliği)
	var rneed := crew * 0.02
	if rum >= rneed:
		rum -= rneed
		morale += 1.0
	else:
		rum = 0.0
		morale -= 3.0
	# Maaş birikir
	wage_owed += crew * daily_wage
	if wage_owed > crew * daily_wage * 4:
		morale -= 5.0

	morale = clampf(morale, 0.0, 100.0)
	# İsyan kontrolü
	if morale <= 12.0:
		_mutiny()
	day_passed.emit(day)
	stats_changed.emit()

func _mutiny() -> void:
	var lost := int(crew * 0.3)
	var stolen := int(gold * 0.2)
	crew = maxi(min_crew() / 2, crew - lost)
	add_gold(-stolen)
	morale = 35.0
	notify.emit("☠️ İSYAN! %d tayfa gemiyi terk etti, %d altın çalındı." % [lost, stolen], "bad")

# ================= FİLO =================
func add_to_fleet(cidx: int, nation: String) -> void:
	if fleet.size() >= 4:
		notify.emit("Filo dolu (maks 4 gemi).", "info")
		return
	var hp := float(SHIP_CLASSES[cidx].hull)
	fleet.append({"class_idx": cidx, "hp": hp, "max_hp": hp, "nation": nation})
	fame += 15
	stats_changed.emit()
	notify.emit("Gemi filoya katıldı! (%s)" % SHIP_CLASSES[cidx].name, "epic")

# ================= DEVLET KURMA =================
## Devlet kurma koşulları. {ok: bool, reqs: [{text, done}]}
func state_requirements() -> Dictionary:
	var reqs := [
		{"text": "50.000 altın hazine", "done": gold >= 50000, "val": "%d / 50000" % gold},
		{"text": "Firkateyn+ bayrak gemisi", "done": class_idx >= 2, "val": ship_class().name},
		{"text": "Filoda en az 3 gemi", "done": fleet.size() >= 3, "val": "%d / 3" % fleet.size()},
		{"text": "En az 3 fethedilmiş liman", "done": ports_owned >= 3, "val": "%d / 3" % ports_owned},
		{"text": "Şöhret 500+", "done": fame >= 500, "val": "%d / 500" % fame},
		{"text": "Tam tayfa & moral 60+", "done": crew >= crew_cap() and morale >= 60.0, "val": "%d/%d, moral %d" % [crew, crew_cap(), int(morale)]},
	]
	var ok := true
	for r in reqs:
		if not r.done:
			ok = false
	return {"ok": ok, "reqs": reqs}

func found_state(new_name: String) -> bool:
	var req := state_requirements()
	if not req.ok:
		notify.emit("Devlet kurma koşulları henüz sağlanmadı.", "bad")
		return false
	phase = "nation"
	nation_name = new_name if new_name != "" else "Yeni Cumhuriyet"
	fame += 300
	state_founded.emit(nation_name)
	notify.emit("🏴 BAĞIMSIZLIK İLAN EDİLDİ: %s doğdu! Artık fetih serbest." % nation_name, "epic")
	return true

func can_conquer(port: Dictionary) -> bool:
	# Devlet kurmadan önce sadece "yağma" var, fetih yok.
	if phase != "nation":
		return false
	return not port.get("owned", false)

# ================= KAYIT / YÜKLEME =================
const SAVE_PATH := "user://karayip_save.json"

func save_game() -> void:
	var d := {
		"gold": gold, "fame": fame, "rep": rep, "ports_owned": ports_owned,
		"phase": phase, "nation_name": nation_name, "class_idx": class_idx,
		"lvl": lvl, "hull_hp": hull_hp, "crew": crew, "morale": morale,
		"supplies": supplies, "rum": rum, "wage_owed": wage_owed,
		"cargo": cargo, "fleet": fleet, "day": day,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var d = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return false
	gold = int(d.get("gold", gold))
	fame = int(d.get("fame", fame))
	rep = d.get("rep", rep)
	ports_owned = int(d.get("ports_owned", 0))
	phase = d.get("phase", "pirate")
	nation_name = d.get("nation_name", "")
	class_idx = int(d.get("class_idx", 0))
	lvl = d.get("lvl", lvl)
	hull_hp = float(d.get("hull_hp", max_hull()))
	crew = int(d.get("crew", crew))
	morale = float(d.get("morale", morale))
	supplies = float(d.get("supplies", supplies))
	rum = float(d.get("rum", rum))
	wage_owed = int(d.get("wage_owed", 0))
	cargo = d.get("cargo", cargo)
	fleet = d.get("fleet", [])
	day = int(d.get("day", 1))
	stats_changed.emit()
	gold_changed.emit(gold)
	return true

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

# ================= INPUT MAP (masaüstü test) =================
func _setup_input() -> void:
	_add_key("sail_up", KEY_W)
	_add_key("sail_down", KEY_S)
	_add_key("helm_left", KEY_A)
	_add_key("helm_right", KEY_D)
	_add_key("fire_left", KEY_Q)
	_add_key("fire_right", KEY_E)
	_add_key("action", KEY_SPACE)
	_add_key("map_toggle", KEY_M)
	_add_key("menu_toggle", KEY_ESCAPE)

func _add_key(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)
