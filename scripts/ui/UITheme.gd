extends RefCounted
class_name UITheme
## Ortak, cilalı buton stili: gölge/derinlik + basınca hafif küçülme animasyonu.

static func make_button(text: String, col: Color, font: int = 44) -> Button:
	var b := Button.new()
	b.text = text
	b.clip_text = true
	b.add_theme_font_size_override("font_size", font)
	for st in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color(1, 1, 1))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_stylebox_override("normal", _sb(col, false))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.07), false))
	b.add_theme_stylebox_override("pressed", _sb(col.lightened(0.16), true))
	b.add_theme_stylebox_override("disabled", _sb(col.darkened(0.35), false))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.06))
	b.button_up.connect(func():
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1, 1), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return b

static func _sb(col: Color, pressed: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(26)
	sb.corner_detail = 8
	sb.anti_aliasing = true
	# ince üst/yan aydınlık kenar (rim ışığı) + kalın koyu alt (bevel)
	sb.border_color = col.lightened(0.5)
	sb.border_width_top = 3
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 2
	sb.set_content_margin_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	if pressed:
		sb.shadow_size = 3
		sb.shadow_offset = Vector2(0, 2)
	else:
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 8)
	return sb
