extends RefCounted
class_name Pal
## Nautical/korsan tasarım sistemi — tek doğruluk kaynağı (semantik token'lar).
## Renk, tipografi ölçeği, boşluk ritmi (8px), köşe yarıçapı, elevation.

# ---- RENK (semantik) ----
const INK        := Color("0a1622")   # en koyu — durum çubuğu / sheet zemini
const SEA_DEEP   := Color("0c2035")   # panel zemini
const SEA_MID    := Color("15364f")   # yüzey / satır
const SEA_LINE   := Color("2c4a63")   # kenar/ayraç

const PARCHMENT     := Color("ece0c8") # birincil metin (koyu üstünde)
const PARCHMENT_DIM := Color("a99e86") # ikincil metin
const INK_TEXT      := Color("0e1a26") # açık üstünde metin

const BRASS      := Color("e8b24a")   # birincil vurgu (altın)
const BRASS_DARK := Color("a9781f")
const ROPE       := Color("cBA274")   # ikincil vurgu (halat/tan)
const WOOD       := Color("5a3b22")
const WOOD_LIGHT := Color("7a5230")

const DANGER       := Color("bf3f2b")  # ateş / negatif
const DANGER_LIGHT := Color("e0654a")
const SUCCESS      := Color("3f9a54")  # aksiyon / pozitif
const SUCCESS_LIGHT:= Color("6fbf72")
const INFO         := Color("3f7fb0")  # bilgi (mavi)

const HULL   := Color("d9583b")        # gövde barı
const MORALE := Color("57c96a")        # moral barı

# ---- TİPOGRAFİ ÖLÇEĞİ (1080 referans) ----
const F_XS   := 26
const F_SM   := 30
const F_MD   := 34
const F_LG   := 40
const F_TITLE:= 52
const F_HERO := 92

# ---- BOŞLUK (8px ritmi) ----
const S1 := 8
const S2 := 16
const S3 := 24
const S4 := 32
const S5 := 48
const S6 := 64

# ---- KÖŞE ----
const R_SM := 12
const R_MD := 20
const R_LG := 28
const R_PILL := 999

# ---- ELEVATION (gölge ölçeği) ----
static func shadow(sb: StyleBoxFlat, level: int) -> void:
	sb.shadow_color = Color(0, 0, 0, 0.45)
	match level:
		1: sb.shadow_size = 6;  sb.shadow_offset = Vector2(0, 4)
		2: sb.shadow_size = 12; sb.shadow_offset = Vector2(0, 8)
		3: sb.shadow_size = 20; sb.shadow_offset = Vector2(0, 12)
		_: sb.shadow_size = 0

static func panel(bg: Color, radius: int = R_MD, level: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 8
	sb.anti_aliasing = true
	if level > 0:
		shadow(sb, level)
	return sb
