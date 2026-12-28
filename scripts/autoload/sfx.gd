extends Node
## Small synthesised sound effects, so the project ships no unlicensed audio.

const RATE = 22050

var streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("SFX") < 0:
		AudioServer.add_bus()
		var idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
	streams["click"] = _tone([880.0], 0.05, false)
	streams["pickup"] = _tone([660.0, 990.0], 0.25, false)
	streams["success"] = _tone([523.0, 659.0, 784.0], 0.6, false)
	streams["fail"] = _tone([220.0, 165.0], 0.5, false)
	streams["horn"] = _tone([392.0], 0.45, false)
	streams["crash"] = _tone([70.0], 0.25, false)
	streams["engine"] = _tone([60.0], 1.0, true)
	streams["step"] = _noise(0.07, 0.25, false)
	streams["skid"] = _noise(0.3, 0.7, false)
	streams["ambience"] = _noise(3.0, 0.04, true)
	streams["shot"] = _noise(0.16, 0.55, false)
	streams["siren"] = _tone([620.0, 830.0], 1.0, true)
	Settings.changed.connect(apply_volume)
	apply_volume()


func apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Settings.master_volume, 0.0001)))
	var idx = AudioServer.get_bus_index("SFX")
	AudioServer.set_bus_mute(idx, not Settings.layer("sound"))
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(Settings.sfx_volume, 0.0001)))


func play(id: String, volume_db: float = 0.0) -> void:
	var p = AudioStreamPlayer.new()
	p.stream = streams[id]
	p.volume_db = volume_db
	p.bus = "SFX"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _tone(notes: Array, seconds: float, loop: bool) -> AudioStreamWAV:
	var count = int(RATE * seconds)
	var bytes = PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var t = float(i) / RATE
		var freq: float = notes[mini(int(float(i) / count * notes.size()), notes.size() - 1)]
		var v = sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 2.0 * t) * 0.25
		if not loop:
			v *= 1.0 - float(i) / count
		bytes.encode_s16(i * 2, int(v * 9000.0))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = count
	return s


## Filtered noise. A low "bright" value gives a soft rumble, a high one a hiss.
func _noise(seconds: float, bright: float, loop: bool) -> AudioStreamWAV:
	var count = int(RATE * seconds)
	var bytes = PackedByteArray()
	bytes.resize(count * 2)
	var rng = RandomNumberGenerator.new()
	rng.seed = count
	var smooth = 0.0
	for i in count:
		smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), bright)
		var fade = 1.0
		if loop:
			fade = minf(1.0, minf(i, count - i) / 2000.0)
		else:
			fade = 1.0 - float(i) / count
		bytes.encode_s16(i * 2, int(clampf(smooth * fade * 2.5, -1.0, 1.0) * 8000.0))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = count
	return s


const STATIONS = ["Radio off", "Kalindula FM", "Copperbelt Beats", "Savanna Gold"]
## [beats per minute, bass notes, lead notes, drum strength, lead strength]
const TUNES = [[],
	[126.0, [98.0, 98.0, 131.0, 147.0], [392.0, 494.0, 587.0, 494.0, 523.0, 659.0, 587.0, 440.0], 0.5, 0.35],
	[92.0, [55.0, 55.0, 65.4, 49.0], [220.0, 0.0, 262.0, 0.0, 196.0, 220.0, 0.0, 165.0], 0.9, 0.2],
	[72.0, [87.3, 65.4, 98.0, 73.4], [349.0, 440.0, 523.0, 440.0, 392.0, 330.0, 294.0, 330.0], 0.15, 0.3]]

var _radio: AudioStreamPlayer
var _tracks: Dictionary = {}
var _tuned: int = 0


## Station 0 is silence. Music is made here, so nothing licensed is shipped.
func tune(station: int) -> void:
	if _radio == null:
		_radio = AudioStreamPlayer.new()
		_radio.bus = "SFX"
		_radio.volume_db = -9.0
		add_child(_radio)
	if station == _tuned:
		return
	_tuned = station
	if station == 0:
		_radio.stop()
		return
	if not _tracks.has(station):
		_tracks[station] = _song(TUNES[station])
	_radio.stream = _tracks[station]
	_radio.play()


## A four bar loop: kick, snare, hat, bass line and a plucked melody.
func _song(tune_data: Array) -> AudioStreamWAV:
	var beat: float = 60.0 / tune_data[0]
	var bass: Array = tune_data[1]
	var lead: Array = tune_data[2]
	var drums: float = tune_data[3]
	var strength: float = tune_data[4]
	var count = int(RATE * beat * 16.0)
	var bytes = PackedByteArray()
	bytes.resize(count * 2)
	var rng = RandomNumberGenerator.new()
	rng.seed = count
	for i in count:
		var t = float(i) / RATE
		var in_beat = fmod(t, beat)
		var number = int(t / beat)
		var half = fmod(t, beat / 2.0)
		var v = sin(TAU * (45.0 * in_beat - 3.0 * exp(-in_beat * 30.0))) * exp(-in_beat * 14.0) * drums
		if number % 2 == 1:
			v += rng.randf_range(-1.0, 1.0) * exp(-in_beat * 22.0) * drums * 0.55
		v += rng.randf_range(-1.0, 1.0) * exp(-half * 80.0) * 0.12
		var low: float = bass[(number / 4) % bass.size()]
		v += sin(TAU * low * t) * 0.35 * (1.0 - in_beat / beat * 0.6)
		var note: float = lead[int(t / (beat / 2.0)) % lead.size()]
		if note > 0.0:
			v += (sin(TAU * note * half) + sin(TAU * note * 2.0 * half) * 0.4) * exp(-half * 7.0) * strength
		bytes.encode_s16(i * 2, int(clampf(v * 0.6, -1.0, 1.0) * 12000.0))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = count
	return s
