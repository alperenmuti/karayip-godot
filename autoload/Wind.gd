extends Node
## Rüzgar sistemi: yön + şiddet + hamleler (gust) + fırtına.
## Yelken fiziğinin kalbi: rüzgara göre "point of sail" verim eğrisi.

signal changed(toward: Vector2, strength: float)

var toward: Vector2 = Vector2.RIGHT   # rüzgarın ESTİĞİ yön (birim)
var strength: float = 0.6             # 0..1 taban şiddet
var gust: float = 0.0                 # anlık ek (-0.2..+0.4)

var _target_angle: float = 0.0
var _angle: float = 0.0
var _base_strength: float = 0.6
var _gust_timer: float = 0.0
var _shift_timer: float = 0.0
var storm: bool = false
var _noise := FastNoiseLite.new()
var _nt: float = 0.0

func _ready() -> void:
	randomize()
	_angle = randf() * TAU
	_target_angle = _angle
	toward = Vector2(cos(_angle), sin(_angle))
	_noise.frequency = 0.7
	_noise.seed = randi()

func _process(delta: float) -> void:
	_nt += delta
	# Yön yavaşça kayar
	_shift_timer -= delta
	if _shift_timer <= 0.0:
		_shift_timer = randf_range(14.0, 30.0)
		_target_angle += randf_range(-0.6, 0.6)
	_angle = lerp_angle(_angle, _target_angle, clampf(delta * 0.25, 0.0, 1.0))
	toward = Vector2(cos(_angle), sin(_angle))

	# Hamleler: pürüzsüz gürültü
	gust = _noise.get_noise_1d(_nt * (1.6 if storm else 0.9)) * (0.35 if storm else 0.18)
	strength = clampf(_base_strength + gust, 0.05, 1.4)
	changed.emit(toward, strength)

func set_storm(active: bool) -> void:
	storm = active
	_base_strength = 1.05 if active else 0.6
	WaveField.set_storm(active)

## Rüzgarın GELDİĞİ yön (birim).
func from_dir() -> Vector2:
	return -toward

## Point of sail verimi (0..1). heading = geminin baktığı açı (rad).
## Rüzgara karşı (irons) ~0, apaz (beam reach) ~1, kıç rüzgarı ~0.7.
func sail_efficiency(heading: float) -> float:
	var fwd := Vector2(cos(heading), sin(heading))
	# P: baş yön ile rüzgarın geldiği yön arasındaki açı (0=tam karşı/irons, PI=tam arkadan)
	var p := absf(fwd.angle_to(from_dir()))     # 0..PI
	var pn := p / PI                              # 0..1
	# Irons ölü bölgesinden çık (yaklaşık <40°)
	var eff := smoothstep(0.20, 0.46, pn)
	# Tam kıç rüzgarında biraz düşür
	eff *= 1.0 - 0.32 * smoothstep(0.72, 1.0, pn)
	return clampf(eff, 0.0, 1.0)

## Yatma (heel) miktarı 0..1 — geminin rüzgarla yana yatması (görsel).
func heel_amount(heading: float) -> float:
	var fwd := Vector2(cos(heading), sin(heading))
	var p := absf(fwd.angle_to(from_dir())) / PI
	# En çok apazda yatar
	var side := sin(clampf(p, 0.0, 1.0) * PI)
	return clampf(side * strength * 0.9, 0.0, 1.0)

## Rüzgarın gemiyi yana ittiği kuvvet vektörü (leeway/drift).
func lateral_push(heading: float) -> Vector2:
	return toward * (heel_amount(heading) * strength)
