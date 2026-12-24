extends Node
## Sound playback, looping ambience and music.

const D := "res://assets/audio/"
var wet := 0.0
var _c := {}
var amb := {}
var music: AudioStreamPlayer

func _ready() -> void:
	music = AudioStreamPlayer.new(); music.stream = get_s("music"); music.bus = "Music"; music.volume_db = -8.0; add_child(music); music.play()
	for n in ["sea", "city", "birds", "night", "rain"]:
		var p := AudioStreamPlayer.new(); p.stream = get_s(n); p.bus = "Sfx"; p.volume_db = -80.0; add_child(p); amb[n] = p

func get_s(n: String) -> AudioStream:
	if _c.has(n): return _c[n]
	var s: AudioStream
	if n in ["music", "sea", "city", "birds", "night", "rain"]: s = load(D + n + ".ogg"); s.loop = true
	else:
		s = load(D + n + ".wav")
		if n.begins_with("eng_") or n.begins_with("horn_") or n in ["skid", "road"]: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = int(s.get_length() * s.mix_rate)
	_c[n] = s; return s
func engine(e: String) -> AudioStream: return get_s("eng_" + e)
func horn(k: String) -> AudioStream: return get_s("horn_" + k)
func ui(n: String) -> void:
	var p := AudioStreamPlayer.new(); p.stream = get_s(n); p.bus = "Sfx"; p.volume_db = -6.0; add_child(p); p.play(); p.finished.connect(p.queue_free)
func play_at(n: String, at: Vector3, v := 1.0) -> void:
	var p := AudioStreamPlayer3D.new(); p.stream = get_s(n); p.bus = "Sfx"; p.unit_size = 6.0; p.volume_db = linear_to_db(maxf(v, 0.01)); p.pitch_scale = randf_range(0.93, 1.07); add_child(p); p.global_position = at; p.play(); p.finished.connect(p.queue_free)
func level(n: String, v: float) -> void:
	var p: AudioStreamPlayer = amb[n]; p.volume_db = linear_to_db(maxf(0.0001, v))
	if v > 0.01 and not p.playing: p.play(randf() * 5.0)
	elif v <= 0.005 and p.playing: p.stop()
