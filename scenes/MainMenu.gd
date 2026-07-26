extends Control
## Giriş menüsü: animasyonlu deniz + başlık + oyunun ne olduğu + BAŞLA / NASIL OYNANIR.

var _howto: Panel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_sea()
	_build_menu()
	_build_howto()
	var args := OS.get_cmdline_user_args()
	if "--howto" in args:
		_howto.visible = true
	if "--play" in args:
		call_deferred("_start_game")
	elif "--shot" in args:
		_menu_shot()

func _menu_shot() -> void:
	await get_tree().create_timer(1.4).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("C:/Users/user/AppData/Local/Temp/claude/C--Users-user/c48cee7d-d125-4544-8703-382c0910a5c0/scratchpad/shot.png")
	get_tree().quit()

func _build_sea() -> void:
	var sea := ColorRect.new()
	sea.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("view_size", Vector2(1080, 1920))
	mat.set_shader_parameter("zoom", 1.0)
	mat.set_shader_parameter("roughness", 1.1)
	mat.set_shader_parameter("time_of_day", 0.42)
	sea.material = mat
	add_child(sea)
	# karartma
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.1, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

func _build_menu() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.position = Vector2(-460, -560)
	v.custom_minimum_size = Vector2(920, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 26)
	add_child(v)

	v.add_child(_center(IconRect.new("skull", 176, Pal.PARCHMENT)))
	v.add_child(_title("KARAYİP", 104, Pal.BRASS))
	v.add_child(_title("Korsan İmparatorluğu", 50, Pal.PARCHMENT))

	var desc := _para(
		"Karayipler'de bir korsan kaptanısın. İspanya, İngiltere ve Fransa donanmaları, " +
		"rakip korsanlar ve tüccar gemileri denizde. Yağmala, ticaret yap, gemini ve filonu " +
		"büyüt, tayfanı doyur. Yeterince güçlenince bağımsızlığını ilan et, kendi devletini " +
		"kur ve limanları fethet.")
	desc.custom_minimum_size = Vector2(900, 0)
	var descwrap := _card(desc, Vector2(920, 300))
	v.add_child(descwrap)

	v.add_child(_spacer(20))
	var start := _button("BAŞLA", Pal.BRASS, 56)
	start.custom_minimum_size = Vector2(620, 150)
	start.pressed.connect(_start_game)
	v.add_child(_center(start))

	var howto := _button("NASIL OYNANIR", Pal.SEA_MID, 42)
	howto.custom_minimum_size = Vector2(620, 120)
	howto.pressed.connect(func(): _howto.visible = true)
	v.add_child(_center(howto))

	var quit := _button("ÇIKIŞ", Pal.SEA_MID, 40)
	quit.custom_minimum_size = Vector2(620, 110)
	quit.pressed.connect(func(): get_tree().quit())
	v.add_child(_center(quit))

func _start_game() -> void:
	Game.new_game()
	get_tree().change_scene_to_file("res://scenes/Main.tscn")

# ---- nasıl oynanır ----
func _build_howto() -> void:
	_howto = Panel.new()
	_howto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.065, 0.98)
	_howto.add_theme_stylebox_override("panel", sb)
	_howto.visible = false
	add_child(_howto)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.position = Vector2(-460, -640)
	v.custom_minimum_size = Vector2(920, 0)
	v.add_theme_constant_override("separation", 28)
	_howto.add_child(v)

	v.add_child(_title("NASIL OYNANIR", 60, Color("f4d160")))
	v.add_child(_para("[b]Hareket:[/b] Ekranın soluna dokun — parmağını bıraktığın yerde dümen belirir. Parmağını hangi yöne kaydırırsan gemi o yöne döner ve yol alır. Uzağa kaydır = hızlı."))
	v.add_child(_para("[b]Ateş:[/b] Sağ alttaki [color=#e0857a]İSKELE / SANCAK[/color] butonları sol/sağ borda toplarını ateşler."))
	v.add_child(_para("[b]🔥[/b] gemideki yangını söndürür."))
	v.add_child(_para("[b]Limana yaklaş[/b] → yeşil [color=#8fd6a0]Limana Gir[/color] butonu: Pazar (ticaret), Tersane (yükseltme/onarım), Meyhane (tayfa/erzak/maaş)."))
	v.add_child(_para("[b]≡[/b] menüsü: Tayfa · Filo · Siyaset. Tayfanı doyur yoksa isyan çıkar."))
	v.add_child(_para("[b]Amaç:[/b] Düşmanı %40 canın altına düşür → yağmala/filoya kat. Yüksel, koşulları sağla, [color=#f4d160]bağımsızlık ilan et[/color], sonra limanları fethet."))

	v.add_child(_spacer(20))
	var close := _button("← GERİ", Pal.SEA_MID, 44)
	close.custom_minimum_size = Vector2(520, 120)
	close.pressed.connect(func(): _howto.visible = false)
	v.add_child(_center(close))

# ---- yardımcılar ----
func _title(text: String, font: int, col: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(920, 0)
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	return l

func _para(text: String) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.custom_minimum_size = Vector2(900, 0)
	r.add_theme_font_size_override("normal_font_size", 34)
	r.add_theme_font_size_override("bold_font_size", 34)
	r.add_theme_color_override("default_color", Color(0.92, 0.94, 0.98))
	return r

func _card(inner: Control, size: Vector2) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.086, 0.10, 0.13, 0.86)
	sb.set_corner_radius_all(Pal.R_MD)
	sb.border_color = Pal.SEA_LINE
	sb.set_border_width_all(2)
	sb.set_content_margin_all(24)
	p.add_theme_stylebox_override("panel", sb)
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 24; inner.offset_top = 24; inner.offset_right = -24; inner.offset_bottom = -24
	p.add_child(inner)
	return p

func _center(c: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.custom_minimum_size = Vector2(920, 0)
	h.add_child(c)
	return h

func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

func _button(text: String, col: Color, font: int) -> Button:
	return UITheme.make_button(text, col, font)
