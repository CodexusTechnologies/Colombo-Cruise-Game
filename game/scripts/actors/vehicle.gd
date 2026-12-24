class_name Vehicle
extends CharacterBody3D
## Drivable vehicle. A bicycle model with tyre grip, weight transfer and body
## motion shared by cars, buses, tuk tuks and motorcycles.

const DIR := "res://assets/models/vehicles/"
static var META := {}
static var _paint := {}
var id := "mynah"
var info := {}
var stat := {}
var spec := {"paint": "c8102e", "finish": 0, "rim": "9ea3aa"}
var body: Node3D
var wheels: Array[Node3D] = []
var fork: Node3D
var steering: Node3D
var door: Node3D
var door_hole: Node3D
var speed := 0.0
var slip := 0.0
var throttle := 0.0
var brake := 0.0
var steer_in := 0.0
var steer := 0.0
var handbrake := false
var lights := false
var horn := false
var driven := false            ## controlled on this device
var remote := false
var driver: Person
var passenger: Person
var rpm := 0.0
var pitch := 0.0
var roll := 0.0
var bump_t := 0.0
var spot: Array[SpotLight3D] = []
var head_m: StandardMaterial3D
var tail_m: StandardMaterial3D
var sound: AudioStreamPlayer3D
var horn_p: AudioStreamPlayer3D
var skid_p: AudioStreamPlayer3D
var bumps := 0
var drift_m := 0.0
var door_open := 0.0
var _last_v := 0.0

static func meta() -> Dictionary:
	if META.is_empty(): META = JSON.parse_string(FileAccess.get_file_as_string(DIR + "vehicles.json"))
	return META

func setup(vid: String, s := {}) -> Vehicle:
	id = vid; info = meta()[vid]; stat = Catalog.VEHICLES[vid]; spec.merge(s, true); return self

func _ready() -> void:
	collision_layer = 2; collision_mask = 1 | 2 | 8; motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var sz: Array = info.size
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(sz[0] * 0.94, sz[1] * 0.7, sz[2] * 0.97); cs.shape = bx; cs.position.y = sz[1] * 0.5 + 0.12; add_child(cs)
	visual()
	if not remote or true:
		sound = AudioStreamPlayer3D.new(); sound.bus = "Sfx"; sound.unit_size = 5.0; sound.max_distance = 90.0; add_child(sound)
		horn_p = AudioStreamPlayer3D.new(); horn_p.bus = "Sfx"; horn_p.unit_size = 9.0; horn_p.max_distance = 140.0; add_child(horn_p)
		skid_p = AudioStreamPlayer3D.new(); skid_p.bus = "Sfx"; skid_p.unit_size = 5.0; add_child(skid_p)

func visual() -> void:
	if body: body.queue_free()
	wheels.clear(); spot.clear()
	body = Node3D.new(); add_child(body)
	var g: Node3D = load(DIR + id + ".glb").instantiate(); body.add_child(g)
	for l in g.find_children("*", "MeshInstance3D", true, false):
		var n := String(l.name)
		if n.begins_with("wheel"): wheels.append(l)
		elif n == "fork": fork = l
		elif n == "steering": steering = l
		elif n == "door": door = l
		elif n == "door_hole": door_hole = l; l.visible = false
		if n != "body": l.reparent(g)
	restyle()
	var h: Array = info.head
	for sx in ([-1.0, 1.0] if info.kind in ["car", "bus"] else [0.0]):
		var sp := SpotLight3D.new(); sp.position = Vector3(h[0] * sx, h[1], h[2]); sp.rotation.x = -0.09; sp.spot_range = 46.0; sp.light_specular = 0.25; sp.spot_angle = 36.0; sp.spot_attenuation = 0.8; sp.light_color = Color(1.0, 0.95, 0.86); sp.light_energy = 0.0; sp.visible = false; sp.shadow_enabled = false; sp.light_volumetric_fog_energy = 0.6; body.add_child(sp); spot.append(sp)

func restyle() -> void:
	var k := "%s%d" % [spec.paint, int(spec.finish)]
	if not _paint.has(k): _paint[k] = Mats.paint(Color(spec.paint), int(spec.finish))
	var rk := "rim" + String(spec.rim)
	if not _paint.has(rk): _paint[rk] = Mats.std(Color(spec.rim), 0.25, 0.85)
	head_m = Mats.glow(Color(0.95, 0.97, 1.0), 0.4); tail_m = Mats.glow(Color(0.75, 0.015, 0.015), 0.25)
	Mats.apply(body, {"paint": _paint[k], "rim": _paint[rk], "head": head_m, "tail": tail_m})

func seat_pos() -> Vector3: return Vector3(info.seat[0], info.seat[1], info.seat[2])
func exit_pos() -> Vector3: return to_global(Vector3(info.exit[0], 0.0, info.exit[2]))
func seat_cfg() -> Dictionary:
	var s := seat_pos()
	if info.kind == "bike" or info.kind == "tuk":
		var h: Array = info.hands; var f: Array = info.feet
		return {"hands": Vector3(h[0], h[1] - s.y, -(h[2] - s.z)), "feet": Vector3(f[0], f[1] - s.y + 0.06, -(f[2] - s.z)), "lean": info.lean, "astride": info.kind == "bike", "wheel": false}
	return {"hands": Vector3(0.17, 0.37 if info.kind == "car" else 0.40, 0.46 if info.kind == "car" else 0.44), "feet": Vector3(0.13, minf(-0.16, -(s.y - 0.36)) if info.kind == "car" else -0.42, 0.74 if info.kind == "car" else 0.52), "lean": (-0.16 - clampf((1.5 - float(info.size[1])) * 0.75, 0.0, 0.26)) if info.kind == "car" else -0.10, "wheel": true}

func _physics_process(dt: float) -> void:
	if remote: _visual(dt); return
	if not driven: throttle = 0.0; steer_in = 0.0; handbrake = absf(speed) < 0.5; brake = 0.35
	var top: float = stat.top / 3.6; var acc: float = stat.acc; var grip: float = stat.grip * (0.86 if Sfx.wet > 0.4 else 1.0)
	var bike: bool = info.kind == "bike"
	# engine, brakes and drag
	var a := 0.0
	if throttle > 0.0: a = acc * throttle * (1.0 - pow(clampf(speed / top, 0.0, 1.0), 1.6)) if speed >= -0.3 else 11.0 * throttle
	if brake > 0.0:
		if speed > 0.4: a -= 10.5 * brake * grip
		elif driven: a -= acc * 0.55 * brake * (1.0 if speed > -8.5 else 0.0)
	speed += a * dt; speed -= signf(speed) * minf(absf(speed), (0.28 + 0.0011 * speed * speed + (7.0 if handbrake else 0.0)) * dt)
	if not driven and absf(speed) < 0.4: speed = 0.0
	# steering eases as speed rises
	var mx := deg_to_rad(36.0 if info.kind != "bus" else 42.0) / (1.0 + absf(speed) * (0.085 if not bike else 0.10))
	steer = lerpf(steer, steer_in * mx, clampf(dt * (7.5 if absf(steer_in) > 0.05 else 10.0), 0.0, 1.0))
	var yaw_rate := -speed * tan(steer) / float(info.base); var lat_max := 9.2 * grip * (0.45 if handbrake and absf(speed) > 6.0 else 1.0)
	var lat := absf(yaw_rate * speed); var over := maxf(0.0, lat - lat_max)
	if lat > lat_max: yaw_rate *= lerpf(1.0, lat_max / lat, 0.6 if handbrake else 0.85)
	var target_slip := clampf(yaw_rate * absf(speed) * 0.02 * (3.2 if handbrake else (1.0 + over * 0.12)), -0.62, 0.62)
	slip = lerpf(slip, target_slip, clampf(dt * (4.0 if absf(target_slip) > absf(slip) else 3.0), 0.0, 1.0))
	rotate_y(yaw_rate * dt)
	var fwd := -global_basis.z.rotated(Vector3.UP, -slip)
	velocity = fwd * speed; velocity.y = 0.0
	if absf(slip) > 0.16 and absf(speed) > 7.0: drift_m += absf(speed) * dt
	var before := velocity
	if absf(speed) > 0.02:
		var hit := move_and_collide(velocity * dt)
		if hit:
			var n := hit.get_normal(); n.y = 0.0; n = n.normalized(); var into := maxf(0.0, -before.normalized().dot(n)) if before.length() > 0.1 else 0.0
			var col := hit.get_collider()
			if absf(speed) * into > 2.5 and bump_t <= 0.0: Sfx.play_at("bump", global_position, clampf(absf(speed) * into / 14.0, 0.15, 1.0)); bumps += 1; bump_t = 0.6
			if col is Vehicle and not col.driven and not col.remote: col.nudge(before * into * 0.35)
			speed *= 1.0 - into * 0.92
			move_and_collide(hit.get_remainder().slide(n) * 0.9 + n * 0.02)
			if into > 0.7 and absf(speed) < 2.0: speed = -signf(before.dot(fwd)) * 0.6
	bump_t -= dt
	global_position.y = 0.0
	pitch = lerpf(pitch, clampf((speed - _last_v) / dt * (0.0058 if not bike else 0.004), -0.05, 0.05), dt * 5.0); _last_v = speed
	var lateral := yaw_rate * speed
	roll = lerpf(roll, clampf(lateral * 0.0062, -0.06, 0.06) if not bike else clampf(-atan(lateral / 9.8) * -1.0, -0.8, 0.8), dt * (5.0 if not bike else 6.5))
	_visual(dt)

func nudge(v: Vector3) -> void:
	var f := v.dot(-global_basis.z); speed = clampf(speed + f, -4.0, 6.0)

var _spin := 0.0
func _visual(dt: float) -> void:
	_spin = fposmod(_spin - speed * dt / float(info.wheel_r), TAU)
	for w in wheels:
		var n := String(w.name); var front := n == "wheel_f" or n.begins_with("wheel_f"); var left := n.ends_with("l")
		var b := Basis(Vector3.RIGHT, _spin * (-1.0 if left else 1.0))
		if left: b = Basis(Vector3.UP, PI) * b
		if front and info.kind in ["bike", "tuk"]: w.basis = Basis(Vector3.UP, -steer * 1.0) * b
		elif front: w.basis = Basis(Vector3.UP, -steer) * b
		else: w.basis = b
	if fork: fork.basis = Basis(Vector3(0, 0.95, 0.31 if info.kind == "bike" else 0.12).normalized(), -steer)
	if steering: steering.basis = Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, steer * 4.5)
	if door:
		door.basis = Basis(Vector3.UP, -door_open * 1.05); if door_hole: door_hole.visible = door_open > 0.02
	var idle := sin(Time.get_ticks_msec() * 0.05) * 0.0006 if driven and stat.engine != "ev" else 0.0
	body.rotation = Vector3(pitch, 0.0, roll if info.kind != "bike" else roll); body.position.y = idle - absf(pitch) * 0.25
	if info.kind == "bike" and not driver and not remote: body.rotation.z = 0.12
	if driver: driver.steer = steer / 0.6
	head_m.emission_energy_multiplier = 7.0 if lights else 0.4
	tail_m.emission_energy_multiplier = 7.0 if brake > 0.1 and (driven or remote) and speed > 0.2 else (2.2 if lights else 0.25)
	for s in spot: s.visible = lights and (driven or Config.q() >= 2); s.light_energy = 5.0 if driven else 2.2
	var on := driver != null
	var r := absf(speed) / (float(stat.top) / 3.6); var gear := fmod(r * 5.0, 1.0) if r < 0.98 else 1.0
	rpm = lerpf(rpm, (0.16 + 0.62 * gear + 0.22 * throttle) if stat.engine != "ev" else r * 1.1 + 0.05, clampf(dt * 7.0, 0.0, 1.0))
	if sound:
		if on and not sound.playing: sound.stream = Sfx.engine(stat.engine); sound.play()
		elif not on and sound.playing: sound.stop()
		if on: sound.pitch_scale = 0.55 + rpm * 1.5; sound.volume_db = linear_to_db(0.16 + 0.34 * throttle + 0.12 * r) - (10.0 if stat.engine == "ev" else 4.0)
		if horn and not horn_p.playing: horn_p.stream = Sfx.horn(info.kind); horn_p.play()
		elif not horn and horn_p.playing: horn_p.stop()
		var sk := absf(slip) > 0.17 and absf(speed) > 7.0
		if sk and not skid_p.playing: skid_p.stream = Sfx.get_s("skid"); skid_p.volume_db = -12.0; skid_p.play()
		elif not sk and skid_p.playing: skid_p.stop()

func board(p: Person) -> void:
	driver = p; p.seat_cfg = seat_cfg()
