extends CanvasLayer
class_name HUD
## Mobil-önce arayüz (1080x1920 referans): kocaman joystick+gaz, iri borda butonları,
## bottom-sheet menüler, büyük fontlar. Rüzgar/pusula yok.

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
var _map_btn: Button
var _map_panel: Panel
var _map_view: Control
var _map_tex: ImageTexture
var _map_open := false
var _joy: Control
var _action_btn: Button
var _panel: Panel
var _panel_title: Label
var _panel_tabs: HBoxContainer
var _panel_content: VBoxContainer
var _toast_box: VBoxContainer
var _gameover: Control
var _near_port: Port = null
var _plunder: Ship = null

const GOLD := Pal.BRASS
const BG := Color(0.055, 0.067, 0.086, 0.96)
var _scrim: ColorRect

func _ready() -> void:
	layer = 5
	_main = get_parent()
	_build_topbar()
	_build_mapbutton()
	_build_map()
	_build_joystick()
	_build_combat()
	_build_panel()
	_build_toast()
	_build_gameover()
	Game.stats_changed.connect(_refresh)
	Game.gold_changed.connect(func(_v): _refresh())
	_refresh()

# ================= ÜST ÇUBUK =================
func _build_topbar() -> void:
	var bar := Panel.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 180
	var barsb := StyleBoxFlat.new()
	barsb.bg_color = BG
	barsb.border_color = Pal.SEA_LINE
	barsb.border_width_bottom = 2
	bar.add_theme_stylebox_override("panel", barsb)
	add_child(bar)

	var chips := HBoxContainer.new()
	chips.position = Vector2(Pal.S4, 22)
	chips.add_theme_constant_override("separation", Pal.S5)
	bar.add_child(chips)
	_gold_lbl = Label.new()
	_day_lbl = Label.new()
	_fame_lbl = Label.new()
	chips.add_child(_stat_chip("coin", Pal.BRASS, _gold_lbl))
	chips.add_child(_stat_chip("sun", Pal.PARCHMENT, _day_lbl))
	chips.add_child(_stat_chip("star", Pal.PARCHMENT_DIM, _fame_lbl))

	# gövde barı (geniş)
	_hull_bar = _bar(Pal.HULL)
	_hull_bar.position = Vector2(28, 96)
	_hull_bar.size = Vector2(680, 34)
	bar.add_child(_hull_bar)
	var hl := _lbl("Gövde", 26, Color(1, 1, 1, 0.7))
	hl.position = Vector2(724, 94)
	bar.add_child(hl)
	# moral barı
	_morale_bar = _bar(Pal.MORALE)
	_morale_bar.position = Vector2(28, 140)
	_morale_bar.size = Vector2(680, 26)
	bar.add_child(_morale_bar)
	var ml := _lbl("Moral", 24, Color(1, 1, 1, 0.7))
	ml.position = Vector2(724, 138)
	bar.add_child(ml)

	# menü butonu (büyük)
	var menu := _btn("≡", Pal.SEA_MID, 60)
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.position = Vector2(-150, 26)
	menu.custom_minimum_size = Vector2(120, 120)
	menu.size = Vector2(120, 120)
	menu.pressed.connect(_open_main_menu)
	add_child(menu)

func _stat_chip(kind: String, col: Color, lbl: Label) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", Pal.S1 + 2)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(IconRect.new(kind, 46, col))
	lbl.add_theme_font_size_override("font_size", 46)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = "0"
	h.add_child(lbl)
	return h

func _bar(col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 100
	b.value = 100
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(8)
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(8)
	b.add_theme_stylebox_override("background", bg)
	return b

# ================= HARİTA TUŞU + TAM HARİTA =================
func _build_mapbutton() -> void:
	_map_btn = _btn("", Pal.SEA_MID, 40)
	_map_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_map_btn.position = Vector2(-290, 26)
	_map_btn.size = Vector2(120, 120)
	_map_btn.pressed.connect(open_map)
	var ic := IconRect.new("compass", 78, Pal.BRASS)
	ic.position = Vector2(21, 21)
	_map_btn.add_child(ic)
	add_child(_map_btn)

func _build_map() -> void:
	_map_panel = Panel.new()
	_map_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.BG
	_map_panel.add_theme_stylebox_override("panel", sb)
	_map_panel.visible = false
	add_child(_map_panel)

	var title := _lbl("Karayip Haritası", Pal.F_TITLE, Pal.BRASS)
	title.position = Vector2(40, 44)
	_map_panel.add_child(title)
	var close := _btn("✕", Pal.SEA_MID, 52)
	close.position = Vector2(1080 - 150, 40)
	close.size = Vector2(110, 100)
	close.pressed.connect(_close_map)
	_map_panel.add_child(close)

	_map_view = Control.new()
	_map_view.position = Vector2(40, 180)
	_map_view.size = Vector2(1000, 1200)
	_map_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_view.draw.connect(_draw_map)
	_map_panel.add_child(_map_view)

func open_map() -> void:
	if not _main or not is_instance_valid(_main.player):
		return
	_build_map_tex()
	_map_open = true
	_map_panel.visible = true
	_map_panel.move_to_front()   # ateş butonları vs. üstünü kaplasın
	_main.paused_menu = true

func _close_map() -> void:
	_map_open = false
	_map_panel.visible = false
	_main.paused_menu = false

## Ulus bölge dokusu (Voronoi): her nokta en yakın limanın ulusuna boyanır.
func _build_map_tex() -> void:
	var world: Vector2 = _main.WORLD
	var N := 100
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var sea := Color("0e2233")
	for y in N:
		for x in N:
			var wp := Vector2((x + 0.5) / N, (y + 0.5) / N) * world
			var best := INF
			var owner := "spain"
			var owned := false
			for p in _main.ports:
				if not is_instance_valid(p): continue
				var d := wp.distance_squared_to(p.global_position)
				if d < best:
					best = d; owner = p.nation; owned = p.owned
			var nc: Color = Game.NATIONS["pirate"].color if owned else Game.NATIONS[owner].color
			img.set_pixel(x, y, nc.darkened(0.25).lerp(sea, 0.42))
	_map_tex = ImageTexture.create_from_image(img)

func _draw_map() -> void:
	if not _main or not is_instance_valid(_main.player):
		return
	var world: Vector2 = _main.WORLD
	var mp := Vector2(1000, 1000)                       # harita karesi
	var rect := Rect2(Vector2.ZERO, mp)
	if _map_tex:
		_map_view.draw_texture_rect(_map_tex, rect, false)
	_map_view.draw_rect(rect, Pal.BORDER_HI, false, 3.0)
	var font := ThemeDB.fallback_font
	var to := func(wp: Vector2) -> Vector2: return wp / world * mp

	# gemiler
	for s in get_tree().get_nodes_in_group("ships"):
		var ship := s as Ship
		if not is_instance_valid(ship) or ship.dead or ship == _main.player:
			continue
		var col := Color("cfd3da")
		if ship.faction == "fleet": col = Pal.SUCCESS
		elif ship.faction == "pirate": col = Color("c86bd6")
		elif Game.NATIONS.has(ship.nation): col = Game.NATIONS[ship.nation].color
		_map_view.draw_circle(to.call(ship.global_position), 5.0, col)

	# limanlar + isim
	for p in _main.ports:
		if not is_instance_valid(p): continue
		var pp := to.call(p.global_position)
		_map_view.draw_circle(pp, 14, Color(0, 0, 0, 0.6))
		_map_view.draw_circle(pp, 11, p.flag_color())
		if p.owned:
			Icons.draw(_map_view, "skull", pp, 8.0, Color.WHITE)
		_map_view.draw_string(font, pp + Vector2(18, 9), p.pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Pal.PARCHMENT)

	# oyuncu (ok)
	var pl := to.call(_main.player.global_position)
	var dir := Vector2(cos(_main.player.heading), sin(_main.player.heading))
	var perp := dir.orthogonal()
	var tri := PackedVector2Array([
		pl + dir * 20, pl - dir * 12 + perp * 12, pl - dir * 12 - perp * 12
	])
	_map_view.draw_colored_polygon(tri, Color.WHITE)
	_map_view.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0, 0, 0, 0.7), 2.5)

	# lejant
	var lx := 6.0
	var ly := 1040.0
	var items := [
		[Game.NATIONS["spain"].color, "İspanya"], [Game.NATIONS["england"].color, "İngiltere"],
		[Game.NATIONS["france"].color, "Fransa"], [Game.NATIONS["pirate"].color, "Korsan (sen)"],
	]
	for it in items:
		_map_view.draw_rect(Rect2(lx, ly, 34, 34), it[0])
		_map_view.draw_rect(Rect2(lx, ly, 34, 34), Color(0, 0, 0, 0.4), false, 2.0)
		_map_view.draw_string(font, Vector2(lx + 46, ly + 28), it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Pal.PARCHMENT_DIM)
		ly += 46.0

# ================= FLOATING JOYSTICK =================
# Alt alanın tamamı hareket bölgesi: parmağını nereye koyarsan dümen orada belirir,
# gösterdiğin yöne gemi döner ve yol alır. Butonlar üstte kalır, kendi dokunuşlarını alır.
func _build_joystick() -> void:
	_joy = _FloatJoy.new()
	_joy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_joy.offset_top = 190   # üst durum çubuğunun altından başla
	_joy.moved.connect(func(v): joy_vec = v)
	add_child(_joy)

# ================= SAVAŞ KONTROLLERİ =================
func _build_combat() -> void:
	var port := _btn("◀ İSKELE", Pal.DANGER, 40)
	port.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	port.position = Vector2(-300, -600)
	port.size = Vector2(270, 175)
	port.pressed.connect(func(): fire_pressed.emit(-1))
	add_child(port)

	var star := _btn("SANCAK ▶", Pal.DANGER, 40)
	star.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	star.position = Vector2(-300, -410)
	star.size = Vector2(270, 175)
	star.pressed.connect(func(): fire_pressed.emit(1))
	add_child(star)

	var douse := _btn("", Pal.WOOD, 56)
	douse.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	douse.position = Vector2(-470, -410)
	douse.size = Vector2(150, 150)
	douse.pressed.connect(func(): douse_pressed.emit())
	var flame := IconRect.new("flame", 88, Pal.DANGER_LIGHT)
	flame.position = Vector2(31, 31)
	douse.add_child(flame)
	add_child(douse)

	_action_btn = _btn("LİMAN", Pal.SUCCESS, 44)
	_action_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_action_btn.position = Vector2(-230, -230)
	_action_btn.size = Vector2(460, 130)
	_action_btn.pressed.connect(func(): action_pressed.emit())
	_action_btn.visible = false
	add_child(_action_btn)

# ================= BUTON / ETİKET STİL =================
func _btn(text: String, col: Color, font: int = 40) -> Button:
	return UITheme.make_button(text, col, font)

func _lbl(text: String, font: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	return l

func _style(p: Control, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(Pal.R_MD)
	sb.border_color = Pal.SEA_LINE
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)

# ================= REFRESH =================
func _refresh() -> void:
	if _gold_lbl: _gold_lbl.text = str(Game.gold)
	if _day_lbl: _day_lbl.text = str(Game.day)
	if _fame_lbl: _fame_lbl.text = str(Game.fame)

func _process(_d: float) -> void:
	if _hull_bar and is_instance_valid(_main.player):
		_hull_bar.value = clampf(_main.player.hp / maxf(1, _main.player.max_hp) * 100, 0, 100)
	if _morale_bar:
		_morale_bar.value = Game.morale
	if _map_open and _map_view: _map_view.queue_redraw()
	if _action_btn:
		if _plunder and is_instance_valid(_plunder):
			_action_btn.visible = true
			_action_btn.text = "YAĞMALA"
		elif _near_port:
			_action_btn.visible = true
			_action_btn.text = "FETHET" if (_near_port.is_hostile() and Game.phase == "nation") else "LİMANA GİR"
		else:
			_action_btn.visible = false

func set_context(near_port, plunder_target) -> void:
	_near_port = near_port
	_plunder = plunder_target

# ================= BOTTOM-SHEET MENÜ =================
func _build_panel() -> void:
	# scrim (modal karartma, tıklayınca kapanır)
	_scrim = ColorRect.new()
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0, 0, 0, 0.55)
	_scrim.visible = false
	_scrim.gui_input.connect(func(e):
		if e is InputEventScreenTouch and e.pressed: _close_panel()
		elif e is InputEventMouseButton and e.pressed: _close_panel())
	add_child(_scrim)

	_panel = Panel.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_top = -1560
	_panel.offset_bottom = 0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Pal.INK
	psb.corner_radius_top_left = 34
	psb.corner_radius_top_right = 34
	psb.corner_detail = 8
	psb.border_color = Pal.SEA_LINE
	psb.border_width_top = 2
	_panel.add_theme_stylebox_override("panel", psb)
	_panel.visible = false
	add_child(_panel)

	# grabber (sürükleme tutamağı)
	var grab := Panel.new()
	grab.position = Vector2((1080 - 120) * 0.5, 16)
	grab.size = Vector2(120, 12)
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Pal.ROPE
	gsb.set_corner_radius_all(6)
	grab.add_theme_stylebox_override("panel", gsb)
	_panel.add_child(grab)

	var head := HBoxContainer.new()
	head.position = Vector2(30, 48)
	head.size = Vector2(1020, 90)
	head.add_theme_constant_override("separation", 16)
	_panel.add_child(head)
	_panel_title = _lbl("", 52, GOLD)
	_panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_title.custom_minimum_size = Vector2(800, 90)
	head.add_child(_panel_title)
	var close := _btn("✕", Pal.SEA_MID, 52)
	close.custom_minimum_size = Vector2(96, 96)
	close.pressed.connect(_close_panel)
	head.add_child(close)

	_panel_tabs = HBoxContainer.new()
	_panel_tabs.position = Vector2(30, 162)
	_panel_tabs.size = Vector2(1020, 100)
	_panel_tabs.add_theme_constant_override("separation", 14)
	_panel.add_child(_panel_tabs)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(30, 290)
	scroll.size = Vector2(1020, 1230)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	_panel_content = VBoxContainer.new()
	_panel_content.custom_minimum_size = Vector2(1020, 0)
	_panel_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_panel_content)

func _show_panel(title: String, tabs: Array, start: int = 0) -> void:
	_main.paused_menu = true
	if _scrim: _scrim.visible = true
	_panel.visible = true
	_panel.offset_top = -1560
	var tw := create_tween()
	tw.tween_property(_panel, "offset_top", -1600, 0.22).from(-200).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_panel_title.text = title
	for c in _panel_tabs.get_children(): c.queue_free()
	for i in tabs.size():
		var t = tabs[i]
		var tb := _btn(t.name, Pal.BRASS if i == start else Pal.SEA_DEEP, 38)
		tb.custom_minimum_size = Vector2(0, 96)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		tb.pressed.connect(func(): _show_panel(title, tabs, idx))
		_panel_tabs.add_child(tb)
	for c in _panel_content.get_children(): c.queue_free()
	tabs[start].build.call(_panel_content)

func _close_panel() -> void:
	_panel.visible = false
	if _scrim: _scrim.visible = false
	_main.paused_menu = false

func open_port(port: Port) -> void:
	_near_port = port
	if port.is_hostile() and Game.phase == "nation":
		_conquer(port)
		return
	_show_panel("⚓ %s · %s" % [port.pname, Game.NATIONS[port.nation].name], [
		{"name": "Pazar", "build": func(c): _build_market(c, port)},
		{"name": "Tersane", "build": func(c): _build_shipyard(c)},
		{"name": "Meyhane", "build": func(c): _build_tavern(c)},
	])

func _open_main_menu() -> void:
	_show_panel("Kaptanın Kamarası", [
		{"name": "Tayfa", "build": func(c): _build_crew(c)},
		{"name": "Filo", "build": func(c): _build_fleet(c)},
		{"name": "Siyaset", "build": func(c): _build_politics(c)},
	])

# ---- içerik yardımcıları ----
func _row(text: String, col: Color = Color.WHITE, font: int = 34) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(1000, 0)
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	return l

func _action_row(label: String, btn_text: String, cb: Callable, col: Color = Pal.SEA_MID) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	var l := _row(label, Color.WHITE, 34)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	var b := _btn(btn_text, col, 34)
	b.custom_minimum_size = Vector2(220, 92)
	b.pressed.connect(cb)
	r.add_child(b)
	return r

func _reopen_port() -> void:
	if _panel.visible and _near_port:
		open_port(_near_port)

func _build_market(c: VBoxContainer, port: Port) -> void:
	c.add_child(_row("Ambar: %d / %d" % [Game.cargo_used(), Game.hold_cap()], Color("9fd4ff"), 36))
	var mk := port.market()
	for g in Game.GOODS:
		var price: int = mk[g.id]
		var have: int = Game.cargo.get(g.id, 0)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		var l := _row("%s\n%d 💰 · elde %d" % [g.name, price, have], Color.WHITE, 32)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		var buy := _btn("AL", Pal.BRASS, 32)
		buy.custom_minimum_size = Vector2(130, 92)
		buy.pressed.connect(func():
			if Game.cargo_used() < Game.hold_cap() and Game.spend(price):
				Game.cargo[g.id] = have + 1
				AudioManager.play("coin"); _refresh(); _reopen_port())
		r.add_child(buy)
		var sell := _btn("SAT", Pal.SEA_MID, 32)
		sell.custom_minimum_size = Vector2(130, 92)
		sell.pressed.connect(func():
			if have > 0:
				Game.cargo[g.id] = have - 1
				Game.add_gold(int(price * 0.9))
				AudioManager.play("coin"); _refresh(); _reopen_port())
		r.add_child(sell)
		c.add_child(r)

func _build_shipyard(c: VBoxContainer) -> void:
	c.add_child(_row("Bayrak Gemisi: %s  (Sınıf %d/5)" % [Game.ship_class().name, Game.class_idx + 1], GOLD, 36))
	var missing := Game.max_hull() - Game.hull_hp
	if missing > 1:
		var cost := int(missing * 2)
		c.add_child(_action_row("Gövde onar (-%d hasar)" % int(missing), "%d💰" % cost, func():
			if Game.spend(cost):
				Game.hull_hp = Game.max_hull()
				if is_instance_valid(_main.player): _main.player.hp = Game.hull_hp
				_refresh(); _reopen_port(), Pal.SUCCESS))
	var names := {"hull": "Gövde", "cannon": "Top", "sail": "Yelken", "hold": "Ambar"}
	for kind in ["hull", "cannon", "sail", "hold"]:
		var lv: int = Game.lvl[kind]
		if lv >= 5:
			c.add_child(_row("%s: Lv5 (MAKS)" % names[kind], Color("57c96a"), 34))
		else:
			c.add_child(_action_row("%s  Lv%d → Lv%d" % [names[kind], lv, lv + 1], "%d💰" % Game.upgrade_cost(kind), func():
				Game.upgrade(kind); _refresh(); _reopen_port()))
	var nc := Game.next_class_cost()
	if nc > 0:
		c.add_child(_action_row("Yeni gemi: %s" % Game.SHIP_CLASSES[Game.class_idx + 1].name, "%d💰" % nc, func():
			if Game.buy_next_class() and is_instance_valid(_main.player):
				_main.player.max_hp = Game.max_hull(); _main.player.hp = Game.hull_hp
				_main.player.cannons = Game.cannon_count(); _main.player.size_mult = float(Game.ship_class().size) * 2.2
			_refresh(); _reopen_port(), Pal.SEA_MID))

func _build_tavern(c: VBoxContainer) -> void:
	c.add_child(_row("Tayfa: %d / %d   ·   Moral: %d%%" % [Game.crew, Game.crew_cap(), int(Game.morale)], Color("9fd4ff"), 36))
	c.add_child(_row("Erzak: %d gün · Rom: %d gün · Borç maaş: %d💰" % [int(Game.supplies), int(Game.rum), Game.wage_owed], Color.WHITE, 30))
	c.add_child(_action_row("10 tayfa al", "120💰", func(): Game.hire_crew(10); _refresh(); _reopen_port()))
	c.add_child(_action_row("10 gün erzak", "150💰", func(): Game.buy_supplies(10); _refresh(); _reopen_port()))
	c.add_child(_action_row("5 gün rom", "110💰", func(): Game.buy_rum(5); _refresh(); _reopen_port(), Pal.SEA_MID))
	if Game.wage_owed > 0:
		c.add_child(_action_row("Maaşları öde", "%d💰" % Game.wage_owed, func(): Game.pay_wages(); _refresh(); _reopen_port(), Pal.SUCCESS))

func _build_crew(c: VBoxContainer) -> void:
	c.add_child(_row("Tayfa: %d / %d" % [Game.crew, Game.crew_cap()], GOLD, 38))
	c.add_child(_row("Moral: %d%%   %s" % [int(Game.morale), _morale_word()], _morale_col(), 34))
	c.add_child(_row("Erzak: %d gün%s" % [int(Game.supplies), "   ⚠️ AZ!" if Game.supplies < 3 else ""], Color.WHITE, 32))
	c.add_child(_row("Rom: %d gün" % int(Game.rum), Color.WHITE, 32))
	c.add_child(_row("Ödenmemiş maaş: %d 💰" % Game.wage_owed, Color("d9583b") if Game.wage_owed > Game.crew * 6 else Color.WHITE, 32))
	c.add_child(_row("Günlük gider: ~%d erzak · %d💰 maaş" % [int(Game.crew * 0.045) + 1, Game.crew * Game.daily_wage], Color(1, 1, 1, 0.7), 30))
	c.add_child(_row("Erzaksız/maaşsız kalırsan moral düşer ve tayfa İSYAN eder. Limanda Meyhane'den erzak/rom al, maaş öde.", Color("9fd4ff"), 30))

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
	c.add_child(_row("Filo: %d / 4 gemi" % Game.fleet.size(), GOLD, 38))
	if Game.fleet.is_empty():
		c.add_child(_row("Henüz filon yok. Düşman gemisini %40 canın altına düşür, sonra YAĞMALA ile filoya kat.", Color("9fd4ff"), 32))
	for f in Game.fleet:
		c.add_child(_row("• %s (%s) — gövde %d" % [Game.SHIP_CLASSES[f.class_idx].name, Game.NATIONS.get(f.nation, {"name": "?"}).name, int(f.hp)], Color.WHITE, 32))

func _build_politics(c: VBoxContainer) -> void:
	c.add_child(_row("İtibar", GOLD, 38))
	for nat in ["spain", "england", "france"]:
		var r: int = Game.rep[nat]
		var word := "Dost" if r > 20 else ("Düşman" if r <= -25 else "Tarafsız")
		var col := Color("57c96a") if r > 20 else (Color("d9583b") if r <= -25 else Color.WHITE)
		c.add_child(_row("%s %s: %d  (%s)" % [Game.NATIONS[nat].flag, Game.NATIONS[nat].name, r, word], col, 32))
	if Game.phase == "nation":
		c.add_child(_row("🏴 %s kuruldu! Düşman limanlarını FETHEDEBİLİRSİN." % Game.nation_name, Color("57c96a"), 34))
		c.add_child(_row("Fethedilen liman: %d" % Game.ports_owned, Color.WHITE, 32))
		return
	c.add_child(_row("DEVLET KURMA KOŞULLARI", GOLD, 36))
	var req := Game.state_requirements()
	for r in req.reqs:
		c.add_child(_row("%s %s  (%s)" % ["✅" if r.done else "⛔", r.text, r.val], Color("57c96a") if r.done else Color("d9583b"), 31))
	if req.ok:
		c.add_child(_action_row("Tüm koşullar sağlandı!", "BAĞIMSIZLIK", func():
			if Game.found_state("Karayip Kardeşliği"): _refresh(); _close_panel(), Pal.BRASS))
	else:
		c.add_child(_row("Korsan olarak kafana göre fetih yok. Önce yüksel: para, filo, şöhret, güçlü bayrak gemisi. Koşullar tamamlanınca bağımsızlık ilan et.", Color("9fd4ff"), 30))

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
		toast("Saldırı püskürtüldü! %d tayfa kayıp." % losses, "bad")
		Game.stats_changed.emit()
		return
	port.owned = true
	port.queue_redraw()
	Game.ports_owned += 1
	Game.crew -= int(Game.crew * 0.15)
	Game.add_gold(port.garrison * 8)
	Game.add_fame(50)
	Game.change_rep(port.nation, -20)
	toast("🏴 %s FETHEDİLDİ! +%d altın." % [port.pname, port.garrison * 8], "epic")
	Game.stats_changed.emit()

# ================= TOAST =================
func _build_toast() -> void:
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_box.position = Vector2(-460, 210)
	_toast_box.size = Vector2(920, 0)
	_toast_box.add_theme_constant_override("separation", 12)
	add_child(_toast_box)

func toast(text: String, kind: String = "info") -> void:
	var p := Panel.new()
	var col := Color(0.09, 0.10, 0.13, 0.97)
	if kind == "good": col = Color(0.09, 0.18, 0.13, 0.97)
	elif kind == "bad": col = Color(0.20, 0.10, 0.09, 0.97)
	elif kind == "epic": col = Color(0.19, 0.15, 0.07, 0.97)
	_style(p, col)
	p.custom_minimum_size = Vector2(920, 110)
	var l := _row(text, Color.WHITE, 36)
	l.position = Vector2(24, 16)
	l.size = Vector2(872, 80)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	_toast_box.add_child(p)
	p.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

# ================= OYUN SONU =================
func _build_gameover() -> void:
	_gameover = Panel.new()
	_gameover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_style(_gameover, Color(0.05, 0.02, 0.03, 0.94))
	_gameover.visible = false
	add_child(_gameover)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.position = Vector2(-360, -260)
	v.size = Vector2(720, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 30)
	_gameover.add_child(v)
	var t := _lbl("☠️  GEMİN BATTI  ☠️", 68, Color("d9583b"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(720, 0)
	v.add_child(t)
	var s := _lbl("", 40)
	s.name = "Sub"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.custom_minimum_size = Vector2(720, 0)
	v.add_child(s)
	var b := _btn("YENİDEN BAŞLA", Pal.BRASS, 48)
	b.custom_minimum_size = Vector2(520, 130)
	b.pressed.connect(func():
		Game.new_game()
		get_tree().paused = false
		get_tree().reload_current_scene())
	v.add_child(b)

func show_game_over() -> void:
	_gameover.visible = true
	var sub := _gameover.find_child("Sub", true, false) as Label
	if sub:
		sub.text = "Şöhret %d · Gün %d · Altın %d" % [Game.fame, Game.day, Game.gold]

# ---------- İç sınıf: FLOATING joystick ----------
# Dokunulan yerde belirir; parmağın yönü = geminin gideceği yön. Bırakınca kaybolur.
class _FloatJoy extends Control:
	signal moved(v: Vector2)
	var _active := false
	var _touch_id := -1
	var _base := Vector2.ZERO
	var _knob := Vector2.ZERO
	const R := 150.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		draw.connect(_redraw)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			if e.pressed and not _active:
				_start(e.index, e.position)
			elif not e.pressed and e.index == _touch_id:
				_release()
		elif e is InputEventScreenDrag and _active and e.index == _touch_id:
			_drag(e.position)
		elif e is InputEventMouseButton:
			if e.pressed: _start(-99, e.position)
			else: _release()
		elif e is InputEventMouseMotion and _active:
			_drag(e.position)

	func _start(id: int, pos: Vector2) -> void:
		_active = true; _touch_id = id; _base = pos; _knob = Vector2.ZERO
		moved.emit(Vector2.ZERO); queue_redraw()

	func _drag(pos: Vector2) -> void:
		var off := pos - _base
		if off.length() > R:
			off = off.normalized() * R
		_knob = off
		moved.emit(off / R)
		queue_redraw()

	func _release() -> void:
		_active = false; _touch_id = -1; _knob = Vector2.ZERO
		moved.emit(Vector2.ZERO); queue_redraw()

	func _redraw() -> void:
		if not _active:
			return
		draw_circle(_base, R + 26, Color(0.08, 0.13, 0.22, 0.42))
		draw_arc(_base, R + 26, 0, TAU, 48, Color(0.45, 0.6, 0.85, 0.6), 4.0)
		# yön oku
		if _knob.length() > 12:
			var dir := _knob.normalized()
			var tip := _base + dir * (R + 14)
			var perp := dir.orthogonal() * 22
			draw_colored_polygon(PackedVector2Array([tip + dir * 24, tip + perp, tip - perp]), Color(0.6, 0.85, 1.0, 0.8))
		draw_circle(_base + _knob, 70, Color(0.3, 0.5, 0.7, 0.9))
		draw_arc(_base + _knob, 70, 0, TAU, 32, Color(0.75, 0.88, 1.0), 5.0)
