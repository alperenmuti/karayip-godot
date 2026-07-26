extends RefCounted
class_name UITheme
## shadcn/neutral esinli buton: DÜZ yüzey + İNCE kenarlık + küçük yarıçap,
## otomatik metin kontrastı, minimal gölge, hafif basma animasyonu.

static func make_button(text: String, col: Color, font: int = Pal.F_MD) -> Button:
	var b := Button.new()
	b.text = text
	b.clip_text = true
	b.add_theme_font_size_override("font_size", font)
	var fg := Pal.INK_TEXT if col.get_luminance() > 0.45 else Pal.PARCHMENT
	for st in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_stylebox_override("normal", _sb(col, false))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.05), false))
	b.add_theme_stylebox_override("pressed", _sb(col.darkened(0.06), true))
	b.add_theme_stylebox_override("disabled", _sb(col.darkened(0.35), false))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.button_down.connect(func():
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.97, 0.97), 0.06))
	b.button_up.connect(func():
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1, 1), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT))
	return b

static func _sb(col: Color, pressed: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(Pal.R_MD)
	sb.corner_detail = 6
	sb.anti_aliasing = true
	# ince kenarlık — koyu yüzeyde biraz açık, açık/vurgu yüzeyde biraz koyu
	sb.border_color = col.lightened(0.14) if col.get_luminance() < 0.5 else col.darkened(0.14)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(Pal.S2)
	Pal.shadow(sb, 0 if pressed else 1)
	return sb
