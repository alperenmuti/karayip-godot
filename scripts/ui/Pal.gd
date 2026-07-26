extends RefCounted
class_name Pal
## Tasarım sistemi — shadcn/neutral esinli: nötr koyu zemin, İNCE KENARLIK,
## tek ölçülü amber vurgu, DÜZ yüzeyler, küçük yarıçap, minimal gölge.
## (İsimler korundu; değerler nötr/profesyonel palete güncellendi.)

# ---- Yüzeyler ----
const BG        := Color("0a0c10")   # en arka (menü zemini)
const INK       := Color("0e1116")   # durum çubuğu / sheet zemini
const SEA_DEEP  := Color("161922")   # kart/panel (surface)
const SEA_MID   := Color("1d212b")   # yükseltilmiş yüzey / ikincil buton
const SEA_LINE  := Color("2b2f3a")   # İNCE KENARLIK (shadcn imzası)
const BORDER_HI := Color("3a3f4b")   # belirgin kenarlık

# ---- Metin ----
const PARCHMENT     := Color("f1f2f5")  # birincil metin
const PARCHMENT_DIM := Color("9aa1ad")  # ikincil (muted)
const FAINT         := Color("6b7280")  # soluk
const INK_TEXT      := Color("15100a")  # açık/vurgu üstünde koyu metin

# ---- Vurgu (tek, ölçülü — amber) ----
const BRASS      := Color("d7a34a")   # birincil vurgu (altın/amber)
const BRASS_DARK := Color("a97e2f")
const ROPE       := Color("3a3f4b")   # grabber / nötr çizgi
const WOOD       := Color("1d212b")   # (eski ahşap yüzey → nötr surface)
const WOOD_LIGHT := Color("262b36")

# ---- Semantik durum ----
const DANGER       := Color("c14539")
const DANGER_LIGHT := Color("e0685a")
const SUCCESS      := Color("3f9d5f")
const SUCCESS_LIGHT:= Color("62b97e")
const INFO         := Color("5486bd")

const HULL   := Color("c14539")
const MORALE := Color("3f9d5f")

# ---- Tipografi ölçeği (1080 referans) ----
const F_XS   := 26
const F_SM   := 30
const F_MD   := 34
const F_LG   := 40
const F_TITLE:= 52
const F_HERO := 92

# ---- Boşluk (8px ritmi) ----
const S1 := 8
const S2 := 16
const S3 := 24
const S4 := 32
const S5 := 48
const S6 := 64

# ---- Köşe (küçük, shadcn) ----
const R_SM := 10
const R_MD := 14
const R_LG := 18
const R_PILL := 999

# ---- Elevation (çok hafif) ----
static func shadow(sb: StyleBoxFlat, level: int) -> void:
	sb.shadow_color = Color(0, 0, 0, 0.35)
	match level:
		1: sb.shadow_size = 3; sb.shadow_offset = Vector2(0, 2)
		2: sb.shadow_size = 6; sb.shadow_offset = Vector2(0, 3)
		_: sb.shadow_size = 0

static func panel(bg: Color, radius: int = R_MD, level: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	sb.anti_aliasing = true
	sb.border_color = SEA_LINE
	sb.set_border_width_all(2)
	if level > 0:
		shadow(sb, level)
	return sb
