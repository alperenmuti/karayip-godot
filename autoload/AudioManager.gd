extends Node
## Prosedürel SFX — harici asset yok. 16-bit PCM WAV'ları kodla üretir.
## cannon, hit, splash, creak, ui, explosion.

const RATE := 22050
var _players: Array[AudioStreamPlayer] = []
var _idx := 0
var _bank := {}
var _music: AudioStreamPlayer

func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_bank["cannon"] = _boom(0.45, 70.0, 0.9)
	_bank["explosion"] = _boom(0.9, 45.0, 1.0)
	_bank["hit"] = _crack(0.16, 0.7)
	_bank["splash"] = _noise_burst(0.35, 0.25, 900.0)
	_bank["creak"] = _tone(0.30, 180.0, 0.18, true)
	_bank["ui"] = _tone(0.05, 660.0, 0.25, false)
	_bank["coin"] = _tone(0.10, 990.0, 0.3, false)

func play(name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _bank.has(name):
		return
	var p := _players[_idx]
	_idx = (_idx + 1) % _players.size()
	p.stream = _bank[name]
	p.volume_db = volume_db
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.play()

# ---- Üreteçler ----
func _make(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

func _boom(dur: float, freq: float, punch: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env: float = exp(-t * (5.0 + 8.0 * (1.0 - punch)))
		var body := sin(TAU * freq * t) * 0.6
		var rumble := (randf() * 2.0 - 1.0) * 0.5 * exp(-t * 9.0)
		s[i] = (body + rumble) * env * 0.9
	return _make(s)

func _crack(dur: float, amp: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env: float = exp(-t * 40.0)
		s[i] = (randf() * 2.0 - 1.0) * env * amp
	return _make(s)

func _noise_burst(dur: float, amp: float, cutoff: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var prev := 0.0
	var a := clampf(cutoff / RATE, 0.0, 1.0)
	for i in n:
		var t := float(i) / RATE
		var env: float = exp(-t * 6.0) * (1.0 - exp(-t * 60.0))
		var white := randf() * 2.0 - 1.0
		prev = lerp(prev, white, a)   # basit alçak-geçiren
		s[i] = prev * env * amp
	return _make(s)

func _tone(dur: float, freq: float, amp: float, wobble: bool) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env: float = min(t * 30.0, 1.0) * exp(-t * 6.0)
		var f := freq * (1.0 + (0.08 * sin(t * 30.0) if wobble else 0.0))
		s[i] = sin(TAU * f * t) * env * amp
	return _make(s)
