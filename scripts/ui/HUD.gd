extends CanvasLayer
class_name HUD
## Mobil arayüz: joystick, ateş/aksiyon butonları, durum çubuğu, menüler, mini-harita.

signal fire_pressed(side: int)
signal action_pressed
signal douse_pressed

var joy_vec: Vector2 = Vector2.ZERO

var _main: Node
var _gold_lbl: Label
var _day_lbl: Label
var _fame_lbl: Label
var _hull_bar: ProgressBar
var _morale_bar: ProgressBar
var _compass: Control
var _action_btn: Button
var _minimap: Control
var _panel: Panel
var _panel_title: Label
var _panel_tabs: HBoxContainer
var _panel_content: VBoxContainer
var _toast_box: VBoxContainer
var _gameover: Control
var _near_port: Port = null
var _plunder: Ship = null

const FONT_S := 15
const GOLD := Color("f4d160")

func _ready() -> void:
	layer = 5
	_main = get_parent()
	_build_topbar()
	_build_minimap()
	_build_joystick()
	_build_action_buttons()
	_build_side_buttons()
	_build_panel()
	_build_toast()
	_build_gameover()
	Game.stats_changed.connect(_refresh)
	Game.gold_changed.connect(func(_v): _refresh())
	_refresh()

# ================= ÜST ÇUBUK =================
func _build_topbar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 64
	_style_panel(bar, Color(0.05, 0.09, 0.16, 0.85))
	add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	bar.add_child(h)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_right", 12)
	h.add_child(m)
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 16)
	m.add_child(inner)

	_gold_lbl = _mk_stat("💰", GOLD)
	inner.add_child(_gold_lbl)
	_day_lbl = _mk_stat("📅", Color.WHITE)
	inner.add_child(_day_lbl)
	_fame_lbl = _mk_stat("⭐", Color("9fd4ff"))
	inner.add_child(_fame_lbl)

	# gövde + moral barları (sağ)
	var bars := VBoxContainer.new()
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_child(bars)
	_hull_bar = _mk_bar(Color("d9583b"))
	bars.add_child(_hbar_row("Gövde", _hull_bar))
	_morale_bar = _mk_bar(Color("57c96a"))
	bars.add_child(_hbar_row("Moral", _morale_bar))

	# rüzgar pusulası
	_compass = Control.new()
	_compass.custom_minimum_size = Vector2(52, 52)
	_compass.draw.connect(_draw_compass)
	inner.add_child(_compass)

func _mk_stat(icon: String, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", col)
	l.text = icon + " 0"
	return l

func _hbar_row(name: String, bar: ProgressBar) -> HBoxContainer:
	var r := HBoxContainer.new()
	var l := Label.new()
	l.text = name
	l.add_theme_font_size_override("font_size", 11)
	l.custom_minimum_size = Vector2(46, 0)
	r.add_child(l)
	r.add_child(bar)
	return r

func _mk_bar(col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(110, 12)
	b.show_percentage = false
	b.max_value = 100
	b.value = 100
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(4)
	b.add_theme_stylebox_override("fill", sb)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(4)
	b.add_theme_stylebox_override("background", bg)
	return b

func _draw_compass() -> void:
	var c := Vector2(26, 26)
	_compass.draw_circle(c, 24, Color(0.1, 0.15, 0.24, 0.9))
	_compass.draw_arc(c, 24, 0, TAU, 24, Color(0.4, 0.5, 0.7), 2.0)
	var dir := Wind.toward
	var tip := c + dir * 20
	var tail := c - dir * 14
	_compass.draw_line(tail, tip, Color("9fd4ff"), 3.0)
	# ok başı
	var perp := dir.orthogonal() * 6
	_compass.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 10 + perp, tip - dir * 10 - perp]), Color("d9e8ff"))

# ================= MİNİ-HARİTA =================
func _build_minimap() -> void:
	_minimap = Control.new()
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_minimap.position = Vector2(-124, 72)
	_minimap.custom_minimum_size = Vector2(112, 112)
	_minimap.size = Vector2(112, 112)
	_minimap.draw.connect(_draw_minimap)
	add_child(_minimap)

func _draw_minimap() -> void:
	var sz := Vector2(112, 112)
	_minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.12, 0.2, 0.8))
	_minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.4, 0.5, 0.7), false, 2.0)
	if not _main or not is_instance_valid(_main.player):
		return
	var world: Vector2 = _main.WORLD
	var to_map := func(p: Vector2) -> Vector2: return p / world * sz
	for p in _main.ports:
		if is_instance_valid(p):
			_minimap.draw_circle(to_map.call(p.global_position), 3.0, p.flag_color())
	for s in get_tree().get_nodes_in_group("ships"):
		var ship := s as Ship
		if not is_instance_valid(ship) or ship.dead:
			continue
		var col := Color("f4d160")
		if ship.faction == "navy": col = Color("d9583b")
		elif ship.faction == "pirate": col = Color("c86bd6")
		elif ship.faction == "merchant": col = Color("9fd4ff")
		elif ship.faction == "fleet": col = Color("57c96a")
		_minimap.draw_circle(to_map.call(ship.global_position), 2.0, col)
	_minimap.draw_circle(to_map.call(_main.player.global_position), 3.5, Color.WHITE)

# ================= JOYSTICK =================
func _build_joystick() -> void:
	var js := _JoyStick.new()
	js.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	js.position = Vector2(24, -180)
	js.custom_minimum_size = Vector2(150, 150)
	js.size = Vector2(150, 150)
	js.moved.connect(func(v): joy_vec = v)
	add_child(js)

# ================= AKSİYON BUTONLARI =================
func _build_action_buttons() -> void:
	var fl := _mk_btn("◀\nATEŞ", Color(0.5, 0.15, 0.12))
	fl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fl.position = Vector2(-230, -120)
	fl.custom_minimum_size = Vector2(78, 78)
	fl.pressed.connect(func(): fire_pressed.emit(-1))
	add_child(fl)

	var fr := _mk_btn("ATEŞ\n▶", Color(0.5, 0.15, 0.12))
	fr.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fr.position = Vector2(-96, -120)
	fr.custom_minimum_size = Vector2(78, 78)
	fr.pressed.connect(func(): fire_pressed.emit(1))
	add_child(fr)

	_action_btn = _mk_btn("LİMAN", Color(0.16, 0.42, 0.22))
	_action_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_action_btn.position = Vector2(-164, -210)
	_action_btn.custom_minimum_size = Vector2(120, 64)
	_action_btn.pressed.connect(func(): action_pressed.emit())
	_action_btn.visible = false
	add_child(_action_btn)

	var douse := _mk_btn("🔥", Color(0.35, 0.28, 0.1))
	douse.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	douse.position = Vector2(-96, -300)
	douse.custom_minimum_size = Vector2(64, 64)
	douse.pressed.connect(func(): douse_pressed.emit())
	add_child(douse)

# ================= YAN BUTONLAR (menü) =================
func _build_side_buttons() -> void:
	var menu := _mk_btn("≡", Color(0.12, 0.2, 0.32))
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.position = Vector2(-64, 200)
	menu.custom_minimum_size = Vector2(52, 52)
	menu.pressed.connect(_open_main_menu)
	add_child(menu)

func _mk_btn(text: String, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(14)
	sb.border_color = col.lightened(0.3)
	sb.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", sb)
	var sp := sb.duplicate()
	sp.bg_color = col.lightened(0.2)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_color_override("font_color", Color.WHITE)
	return b

# ================= REFRESH / PROCESS =================
func _refresh() -> void:
	if _gold_lbl: _gold_lbl.text = "💰 %d" % Game.gold
	if _day_lbl: _day_lbl.text = "📅 %d" % Game.day
	if _fame_lbl: _fame_lbl.text = "⭐ %d" % Game.fame

func _process(_d: float) -> void:
	if _hull_bar and is_instance_valid(_main.player):
		_hull_bar.value = clampf(_main.player.hp / maxf(1, _main.player.max_hp) * 100, 0, 100)
	if _morale_bar:
		_morale_bar.value = Game.morale
	if _compass: _compass.queue_redraw()
	if _minimap: _minimap.queue_redraw()
	# aksiyon butonu bağlamı
	if _action_btn:
		if _plunder and is_instance_valid(_plunder):
			_action_btn.visible = true
			_action_btn.text = "YAĞMALA"
		elif _near_port:
			_action_btn.visible = true
			_action_btn.text = "FETHET" if (_near_port.is_hostile() and Game.phase == "nation") else "LİMAN"
		else:
			_action_btn.visible = false

func set_context(near_port, plunder_target) -> void:
	_near_port = near_port
	_plunder = plunder_target

# ================= MENÜ / PANEL =================
func _build_panel() -> void:
	_panel = Panel.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_style_panel(_panel, Color(0.04, 0.07, 0.12, 0.96))
	_panel.visible = false
	add_child(_panel)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	var mg := MarginContainer.new()
	mg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + s, 18)
	_panel.add_child(mg)
	mg.add_child(v)

	var head := HBoxContainer.new()
	_panel_title = Label.new()
	_panel_title.add_theme_font_size_override("font_size", 24)
	_panel_title.add_theme_color_override("font_color", GOLD)
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_panel_title)
	var close := _mk_btn("✕", Color(0.4, 0.15, 0.15))
	close.custom_minimum_size = Vector2(48, 48)
	close.pressed.connect(_close_panel)
	head.add_child(close)
	v.add_child(head)

	_panel_tabs = HBoxContainer.new()
	_panel_tabs.add_theme_constant_override("separation", 6)
	v.add_child(_panel_tabs)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_panel_content = VBoxContainer.new()
	_panel_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_content.add_theme_constant_override("separation", 6)
	scroll.add_child(_panel_content)

func _show_panel(title: String, tabs: Array, start: int = 0) -> void:
	get_tree().paused = false
	_main.paused_menu = true
	_panel.visible = true
	_panel_title.text = title
	for c in _panel_tabs.get_children():
		c.queue_free()
	for i in tabs.size():
		var t = tabs[i]
		var tb := _mk_btn(t.name, Color(0.14, 0.24, 0.36) if i != start else Color(0.2, 0.4, 0.5))
		tb.custom_minimum_size = Vector2(0, 44)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		tb.pressed.connect(func(): _show_panel(title, tabs, idx))
		_panel_tabs.add_child(tb)
	for c in _panel_content.get_children():
		c.queue_free()
	tabs[start].build.call(_panel_content)

func _close_panel() -> void:
	_panel.visible = false
	_main.paused_menu = false

func open_port(port: Port) -> void:
	_near_port = port
	if port.is_hostile() and Game.phase == "nation":
		_conquer(port)
		return
	var tabs := [
		{"name": "Pazar", "build": func(c): _build_market(c, port)},
		{"name": "Tersane", "build": func(c): _build_shipyard(c)},
		{"name": "Meyhane", "build": func(c): _build_tavern(c)},
	]
	_show_panel("⚓ " + port.pname + "  (" + Game.NATIONS[port.nation].name + ")", tabs)

func _open_main_menu() -> void:
	var tabs := [
		{"name": "Tayfa", "build": func(c): _build_crew(c)},
		{"name": "Filo", "build": func(c): _build_fleet(c)},
		{"name": "Siyaset", "build": func(c): _build_politics(c)},
	]
	_show_panel("Kaptanın Kamarası", tabs)

# ---- panel içerikleri ----
func _row(text: String, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", col)
	return l

func _btn_row(label: String, btn_text: String, cb: Callable, col: Color = Color(0.16, 0.34, 0.46)) -> HBoxContainer:
	var r := HBoxContainer.new()
	var l := _row(label)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	var b := _mk_btn(btn_text, col)
	b.custom_minimum_size = Vector2(96, 40)
	b.pressed.connect(cb)
	r.add_child(b)
	return r

func _refresh_current_port() -> void:
	if _panel.visible and _near_port:
		open_port(_near_port)

func _build_market(c: VBoxContainer, port: Port) -> void:
	c.add_child(_row("Ambar: %d / %d" % [Game.cargo_used(), Game.hold_cap()], Color("9fd4ff")))
	var mk := port.market()
	for g in Game.GOODS:
		var price: int = mk[g.id]
		var have: int = Game.cargo.get(g.id, 0)
		var r := HBoxContainer.new()
		var l := _row("%s  —  %d 💰  (elde: %d)" % [g.name, price, have])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		var buy := _mk_btn("Al", Color(0.16, 0.34, 0.46))
		buy.custom_minimum_size = Vector2(60, 38)
		buy.pressed.connect(func():
			if Game.cargo_used() < Game.hold_cap() and Game.spend(price):
				Game.cargo[g.id] = have + 1
				AudioManager.play("coin"); _refresh(); _refresh_current_port())
		r.add_child(buy)
		var sell := _mk_btn("Sat", Color(0.4, 0.3, 0.12))
		sell.custom_minimum_size = Vector2(60, 38)
		sell.pressed.connect(func():
			if have > 0:
				Game.cargo[g.id] = have - 1
				Game.add_gold(int(price * 0.9))
				AudioManager.play("coin"); _refresh(); _refresh_current_port())
		r.add_child(sell)
		c.add_child(r)

func _build_shipyard(c: VBoxContainer) -> void:
	c.add_child(_row("Bayrak Gemisi: %s (Sınıf %d/5)" % [Game.ship_class().name, Game.class_idx + 1], GOLD))
	c.add_child(_row("Gövde onarımı ve geliştirmeler:", Color("9fd4ff")))
	# onarım
	var missing := Game.max_hull() - Game.hull_hp
	if missing > 1:
		var cost := int(missing * 2)
		c.add_child(_btn_row("Gövde onar (%d hasar)" % int(missing), "%d💰" % cost, func():
			if Game.spend(cost):
				Game.hull_hp = Game.max_hull()
				if is_instance_valid(_main.player): _main.player.hp = Game.hull_hp
				_refresh(); _refresh_current_port(), Color(0.16, 0.42, 0.22)))
	for kind in ["hull", "cannon", "sail", "hold"]:
		var names := {"hull": "Gövde", "cannon": "Top", "sail": "Yelken", "hold": "Ambar"}
		var lv: int = Game.lvl[kind]
		if lv >= 5:
			c.add_child(_row("%s: Lv5 (MAKS)" % names[kind], Color("57c96a")))
		else:
			var cost := Game.upgrade_cost(kind)
			c.add_child(_btn_row("%s Lv%d → Lv%d" % [names[kind], lv, lv + 1], "%d💰" % cost, func():
				Game.upgrade(kind); _refresh(); _refresh_current_port()))
	# yeni sınıf
	var nc := Game.next_class_cost()
	if nc > 0:
		c.add_child(_btn_row("Yeni bayrak gemisi: %s" % Game.SHIP_CLASSES[Game.class_idx + 1].name, "%d💰" % nc, func():
			if Game.buy_next_class():
				if is_instance_valid(_main.player):
					_main.player.max_hp = Game.max_hull(); _main.player.hp = Game.hull_hp
					_main.player.cannons = Game.cannon_count(); _main.player.size_mult = float(Game.ship_class().size)
			_refresh(); _refresh_current_port(), Color(0.4, 0.2, 0.4)))

func _build_tavern(c: VBoxContainer) -> void:
	c.add_child(_row("Tayfa: %d / %d   Moral: %d%%" % [Game.crew, Game.crew_cap(), int(Game.morale)], Color("9fd4ff")))
	c.add_child(_row("Erzak: %d gün   Rom: %d gün   Borç maaş: %d💰" % [int(Game.supplies), int(Game.rum), Game.wage_owed]))
	c.add_child(_btn_row("10 tayfa al", "120💰", func(): Game.hire_crew(10); _refresh(); _refresh_current_port()))
	c.add_child(_btn_row("10 gün erzak", "150💰", func(): Game.buy_supplies(10); _refresh(); _refresh_current_port()))
	c.add_child(_btn_row("5 gün rom", "110💰", func(): Game.buy_rum(5); _refresh(); _refresh_current_port(), Color(0.4, 0.25, 0.12)))
	if Game.wage_owed > 0:
		c.add_child(_btn_row("Maaşları öde", "%d💰" % Game.wage_owed, func(): Game.pay_wages(); _refresh(); _refresh_current_port(), Color(0.16, 0.42, 0.22)))

func _build_crew(c: VBoxContainer) -> void:
	c.add_child(_row("Tayfa: %d / %d" % [Game.crew, Game.crew_cap()], GOLD))
	c.add_child(_row("Moral: %d%%   %s" % [int(Game.morale), _morale_word()], _morale_col()))
	c.add_child(_row("Erzak: %d gün%s" % [int(Game.supplies), "  ⚠️ AZ!" if Game.supplies < 3 else ""]))
	c.add_child(_row("Rom: %d gün" % int(Game.rum)))
	c.add_child(_row("Ödenmemiş maaş: %d 💰" % Game.wage_owed, Color("d9583b") if Game.wage_owed > Game.crew * 6 else Color.WHITE))
	c.add_child(_row("Günlük gider: ~%d erzak, %d💰 maaş" % [int(Game.crew * 0.045) + 1, Game.crew * Game.daily_wage]))
	c.add_child(_row(""))
	c.add_child(_row("İpucu: Erzaksız/maaşsız kalırsan moral düşer ve tayfa İSYAN eder — altın ve adam kaybedersin. Limanda Meyhane'den erzak/rom al, maaş öde.", Color("9fd4ff")))

func _morale_word() -> String:
	if Game.morale > 75: return "🎵 Neşeli"
	if Game.morale > 45: return "🙂 İdare eder"
	if Game.morale > 20: return "😠 Homurdanıyor"
	return "☠️ İsyan eşiğinde"

func _morale_col() -> Color:
	if Game.morale > 45: return Color("57c96a")
	if Game.morale > 20: return Color("f4d160")
	return Color("d9583b")

func _build_fleet(c: VBoxContainer) -> void:
	c.add_child(_row("Filo: %d / 4 gemi" % Game.fleet.size(), GOLD))
	if Game.fleet.is_empty():
		c.add_child(_row("Henüz filonda gemi yok. Düşman gemisini %40 canın altına düşür, sonra YAĞMALA ile filoya kat.", Color("9fd4ff")))
	for f in Game.fleet:
		c.add_child(_row("• %s (%s) — gövde %d" % [Game.SHIP_CLASSES[f.class_idx].name, Game.NATIONS.get(f.nation, {"name": "?"}).name, int(f.hp)]))

func _build_politics(c: VBoxContainer) -> void:
	c.add_child(_row("İtibar", GOLD))
	for nat in ["spain", "england", "france"]:
		var r: int = Game.rep[nat]
		var word := "Dost" if r > 20 else ("Düşman" if r <= -25 else "Tarafsız")
		var col := Color("57c96a") if r > 20 else (Color("d9583b") if r <= -25 else Color.WHITE)
		c.add_child(_row("%s %s: %d  (%s)" % [Game.NATIONS[nat].flag, Game.NATIONS[nat].name, r, word], col))
	c.add_child(_row(""))
	if Game.phase == "nation":
		c.add_child(_row("🏴 %s kuruldu! Artık düşman limanları FETHEDEBİLİRSİN." % Game.nation_name, Color("57c96a")))
		c.add_child(_row("Fethedilen liman: %d" % Game.ports_owned))
		return
	c.add_child(_row("DEVLET KURMA KOŞULLARI", GOLD))
	var req := Game.state_requirements()
	for r in req.reqs:
		var mark := "✅" if r.done else "⛔"
		c.add_child(_row("%s %s  (%s)" % [mark, r.text, r.val], Color("57c96a") if r.done else Color("d9583b")))
	c.add_child(_row(""))
	if req.ok:
		c.add_child(_btn_row("Tüm koşullar sağlandı!", "BAĞIMSIZLIK İLAN ET", func():
			if Game.found_state("Karayip Kardeşliği"):
				_refresh(); _close_panel(), Color(0.5, 0.35, 0.1)))
	else:
		c.add_child(_row("Korsan olarak kafana göre fetih yok. Önce yüksel: para biriktir, filonu ve şöhretini büyüt, güçlü bir bayrak gemisi al. Koşullar tamamlanınca bağımsızlığını ilan edip devlet kurabilirsin.", Color("9fd4ff")))

# ================= FETİH =================
func _conquer(port: Port) -> void:
	if Game.crew < 40:
		toast("Fetih için en az 40 tayfa gerekir (şu an %d)." % Game.crew, "bad")
		return
	var attack := Game.crew * (0.6 + Game.morale / 200.0) * (1.0 + Game.fleet.size() * 0.2)
	if attack < port.garrison:
		var losses := int(Game.crew * 0.3)
		Game.crew = maxi(Game.min_crew() / 2, Game.crew - losses)
		Game.morale = clampf(Game.morale - 15, 0, 100)
		toast("Saldırı püskürtüldü! %d tayfa kayıp. Daha güçlü gel." % losses, "bad")
		Game.stats_changed.emit()
		return
	port.owned = true
	port.queue_redraw()
	Game.ports_owned += 1
	var losses := int(Game.crew * 0.15)
	Game.crew -= losses
	Game.add_gold(port.garrison * 8)
	Game.add_fame(50)
	Game.change_rep(port.nation, -20)
	toast("🏴 %s FETHEDİLDİ! Garnizon dağıtıldı, +%d altın." % [port.pname, port.garrison * 8], "epic")
	Game.stats_changed.emit()

# ================= TOAST =================
func _build_toast() -> void:
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_box.position = Vector2(-180, 80)
	_toast_box.custom_minimum_size = Vector2(360, 0)
	_toast_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_toast_box)

func toast(text: String, kind: String = "info") -> void:
	var p := PanelContainer.new()
	var col := Color(0.1, 0.18, 0.28, 0.92)
	if kind == "good": col = Color(0.1, 0.28, 0.16, 0.92)
	elif kind == "bad": col = Color(0.32, 0.12, 0.12, 0.92)
	elif kind == "epic": col = Color(0.32, 0.24, 0.06, 0.95)
	_style_panel(p, col)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(340, 0)
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color.WHITE)
	var mg := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		mg.add_theme_constant_override("margin_" + s, 10)
	mg.add_child(l)
	p.add_child(mg)
	_toast_box.add_child(p)
	p.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

# ================= OYUN SONU =================
func _build_gameover() -> void:
	_gameover = Panel.new()
	_gameover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_style_panel(_gameover, Color(0.05, 0.02, 0.03, 0.92))
	_gameover.visible = false
	add_child(_gameover)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.position = Vector2(-160, -100)
	v.custom_minimum_size = Vector2(320, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_gameover.add_child(v)
	var t := Label.new()
	t.text = "☠️  GEMİN BATTI  ☠️"
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color("d9583b"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := Label.new()
	s.name = "Sub"
	s.add_theme_font_size_override("font_size", 18)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var b := _mk_btn("YENİDEN BAŞLA", Color(0.16, 0.42, 0.22))
	b.custom_minimum_size = Vector2(220, 56)
	b.pressed.connect(func():
		Game.new_game()
		get_tree().paused = false
		get_tree().reload_current_scene())
	v.add_child(b)

func show_game_over() -> void:
	_gameover.visible = true
	var sub := _gameover.find_child("Sub", true, false) as Label
	if sub:
		sub.text = "Şöhret: %d   ·   Gün: %d\nAltın: %d" % [Game.fame, Game.day, Game.gold]

# ================= YARDIMCI =================
func _style_panel(p: Control, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(12)
	p.add_theme_stylebox_override("panel", sb)

# ---------- İç sınıf: sanal joystick ----------
class _JoyStick extends Control:
	signal moved(v: Vector2)
	var _active := false
	var _touch_id := -1
	var _knob := Vector2.ZERO
	const R := 62.0

	func _ready() -> void:
		draw.connect(_redraw)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed:
				_active = true; _touch_id = e.index; _update(e.position)
			elif e.index == _touch_id:
				_release()
		elif e is InputEventScreenDrag and _active and e.index == _touch_id:
			_update(e.position)
		elif e is InputEventMouseButton:
			if e.pressed: _active = true; _update(e.position)
			else: _release()
		elif e is InputEventMouseMotion and _active:
			_update(e.position)

	func _update(pos: Vector2) -> void:
		var center := size * 0.5
		var off := pos - center
		if off.length() > R:
			off = off.normalized() * R
		_knob = off
		moved.emit(off / R)
		queue_redraw()

	func _release() -> void:
		_active = false; _touch_id = -1; _knob = Vector2.ZERO
		moved.emit(Vector2.ZERO); queue_redraw()

	func _redraw() -> void:
		var c := size * 0.5
		draw_circle(c, R + 8, Color(0.1, 0.15, 0.24, 0.55))
		draw_arc(c, R + 8, 0, TAU, 32, Color(0.4, 0.5, 0.7, 0.6), 2.0)
		draw_circle(c + _knob, 26, Color(0.3, 0.45, 0.6, 0.9))
		draw_arc(c + _knob, 26, 0, TAU, 20, Color(0.7, 0.8, 0.95), 2.0)
