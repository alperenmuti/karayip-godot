extends Node
## Deniz dalgası alanı (rüzgardan bağımsız). Yükseklik + eğim verir; gemiler yalpalar.
## Sabit bir kabarma (swell) yönü var; fırtınada dalgalar büyür.

class Wave:
	var dir: Vector2
	var k: float
	var amp: float
	var speed: float
	var phase: float

var _waves: Array[Wave] = []
var _t: float = 0.0
var roughness: float = 1.0
var _target_roughness: float = 1.0
var swell := Vector2(0.7, 0.7).normalized()   # sabit kabarma yönü

func _ready() -> void:
	randomize()
	var comps := [
		{"len": 560.0, "amp": 8.0, "ang": 0.0},
		{"len": 340.0, "amp": 5.5, "ang": 0.6},
		{"len": 220.0, "amp": 3.5, "ang": -0.7},
		{"len": 130.0, "amp": 2.0, "ang": 1.3},
	]
	for c in comps:
		var w := Wave.new()
		var a: float = c["ang"]
		w.dir = Vector2(cos(a), sin(a))
		w.k = TAU / float(c["len"])
		w.amp = float(c["amp"])
		w.speed = sqrt(9.8 * w.k) * 24.0
		w.phase = randf() * TAU
		_waves.append(w)

func _process(delta: float) -> void:
	_t += delta
	roughness = lerp(roughness, _target_roughness, clampf(delta * 0.6, 0.0, 1.0))

func set_storm(active: bool) -> void:
	_target_roughness = 2.4 if active else 1.0

func height_at(pos: Vector2) -> float:
	var base := swell.angle()
	var h := 0.0
	for w in _waves:
		var d := w.dir.rotated(base)
		h += w.amp * roughness * sin(d.dot(pos) * w.k + w.phase - _t * w.speed * w.k)
	return h

func slope_at(pos: Vector2) -> Vector2:
	var base := swell.angle()
	var g := Vector2.ZERO
	for w in _waves:
		var d := w.dir.rotated(base)
		g += d * (w.amp * roughness * w.k * cos(d.dot(pos) * w.k + w.phase - _t * w.speed * w.k))
	return g
