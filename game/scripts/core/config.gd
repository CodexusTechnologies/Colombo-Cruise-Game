extends Node
## Player settings and quality presets.

signal changed
var data := {"quality": -1, "master": 0.9, "music": 0.55, "sfx": 0.9, "voice": 1.0, "sens": 1.0, "invert": false, "units": 0, "touch": -1, "traffic": 1.0, "mic": false, "fullscreen": true, "clock": 24.0, "name": ""}
const FILE := "user://settings.json"
var is_mobile := OS.has_feature("mobile")
var shot := OS.get_cmdline_user_args().has("--shots")

func _enter_tree() -> void:
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary: data.merge(d, true)
	if int(data.quality) < 0: data.quality = 0 if is_mobile else 2
	for b in ["Music", "Sfx", "Voice", "Mic"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

func _ready() -> void: apply()
func touch() -> bool: return is_mobile if int(data.touch) < 0 else bool(int(data.touch))
func q() -> int: return int(data.quality)
func put(k: String, v) -> void: data[k] = v; save(); apply()
func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(data))

func apply() -> void:
	for p in [["Master", "master"], ["Music", "music"], ["Sfx", "sfx"], ["Voice", "voice"]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(p[0]), linear_to_db(clampf(float(data[p[1]]), 0.0001, 1.5)))
	if DisplayServer.get_name() != "headless":
		if not is_mobile and not shot:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		var vp := get_viewport()
		if vp:
			vp.scaling_3d_scale = [0.67, 0.85, 1.0, 1.0][q()] * ease_k
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q() < 2 and not is_mobile else Viewport.SCALING_3D_MODE_BILINEAR
			vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q()]
	changed.emit()
## keeps the picture smooth: the 3D resolution eases down on a busy scene and back up when there is room
var ease_k := 1.0
var _acc := 0.0
var _n := 0
func _process(dt: float) -> void:
	if shot or DisplayServer.get_name() == "headless": return
	_acc += dt; _n += 1
	if _acc < 2.5: return
	var fps := _n / _acc; _acc = 0.0; _n = 0; var lo := 27.0 if is_mobile else 45.0; var k := ease_k
	if fps < lo: k = maxf(0.62, k - 0.09)
	elif fps > lo * 1.28: k = minf(1.0, k + 0.05)
	if not is_equal_approx(k, ease_k): ease_k = k; get_viewport().scaling_3d_scale = [0.67, 0.85, 1.0, 1.0][q()] * ease_k
## visibility radius for detailed city chunks in metres
func view_dist() -> float: return [350.0, 550.0, 800.0, 1100.0][q()]
