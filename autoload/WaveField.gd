extends Node
## Çok bileşenli (Gerstner benzeri) dalga alanı.
## Herhangi bir dünya konumunda dalga YÜKSEKLİĞİ ve EĞİMİ döndürür.
## Gemiler eğimi kullanarak yalpalar (roll/pitch), görsel katman yüksekliği kullanır.

class Wave:
	var dir: Vector2      # yayılma yönü (birim)
	var k: float          # dalga sayısı (2π/dalga boyu)
	var amp: float        # genlik
	var speed: float      # açısal hız (omega)
	var phase: float

var _waves: Array[Wave] = []
var _t: float = 0.0
var roughness: float = 1.0          # fırtınada yükselir (1.0 sakin, ~2.5 fırtına)
var _target_roughness: float = 1.0

# Dünya birimi başına dalga ölçeği. Büyük deniz için düşük frekans.
const BASE := 0.010

func _ready() -> void:
	randomize()
	_build()

func _build() -> void:
	_waves.clear()
	# 5 bileşen: birkaç büyük şişkinlik + küçük çırpıntı, rüzgar yönüne yakın.
	var comps := [
		{"len": 520.0, "amp": 9.0,  "ang": 0.0},
		{"len": 330.0, "amp": 6.0,  "ang": 0.5},
		{"len": 210.0, "amp": 4.0,  "ang": -0.7},
		{"len": 120.0, "amp": 2.4,  "ang": 1.2},
		{"len": 70.0,  "amp": 1.3,  "ang": -1.5},
	]
	for c in comps:
		var w := Wave.new()
		var a: float = c["ang"]
		w.dir = Vector2(cos(a), sin(a))
		w.k = TAU / float(c["len"])
		w.amp = float(c["amp"])
		# Deep-water dispersyon: omega = sqrt(g*k), g'yi görsel hız için ölçekliyoruz
		w.speed = sqrt(9.8 * w.k) * 26.0
		w.phase = randf() * TAU
		_waves.append(w)

func _process(delta: float) -> void:
	_t += delta
	roughness = lerp(roughness, _target_roughness, clampf(delta * 0.6, 0.0, 1.0))

func set_storm(active: bool) -> void:
	_target_roughness = 2.6 if active else 1.0

## Dalga yüksekliği (dünya konumunda). Rüzgar yönüne göre bileşenleri döndürür.
func height_at(pos: Vector2) -> float:
	var wdir := Wind.toward if Wind else Vector2.RIGHT
	var base_ang := wdir.angle()
	var h := 0.0
	for w in _waves:
		var d := w.dir.rotated(base_ang)
		var ph := d.dot(pos) * w.k + w.phase - _t * w.speed * w.k
		h += w.amp * roughness * sin(ph)
	return h

## Dalga eğimi = yükseklik gradyanı (dh/dx, dh/dy). Yalpalama için.
func slope_at(pos: Vector2) -> Vector2:
	var wdir := Wind.toward if Wind else Vector2.RIGHT
	var base_ang := wdir.angle()
	var g := Vector2.ZERO
	for w in _waves:
		var d := w.dir.rotated(base_ang)
		var ph := d.dot(pos) * w.k + w.phase - _t * w.speed * w.k
		var c := w.amp * roughness * w.k * cos(ph)
		g += d * c
	return g

## Dalga tepesinden gelen köpük yoğunluğu (0..1) — görsel için.
func foam_at(pos: Vector2) -> float:
	return clampf((height_at(pos) / (10.0 * roughness)) * 0.5 + 0.5, 0.0, 1.0)
