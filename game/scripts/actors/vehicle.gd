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
var vis: Node3D                ## smooth picture of the vehicle between physics steps
var body: Node3D               ## sprung part that rolls and pitches
var base: Node3D               ## wheels stay flat on the road
var wheels: Array[Node3D] = []
var fork: Node3D
var steering: Node3D
var door: Node3D
var door_hole: Node3D
var door2: Node3D              ## passenger door on the kerb side
var door2_hole: Node3D
var door2_open := 0.0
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
static var nightness := 1.0
var head_m: StandardMaterial3D
var tail_m: StandardMaterial3D
var sound: AudioStreamPlayer3D
var horn_p: AudioStreamPlayer3D
var skid_p: AudioStreamPlayer3D
var bumps := 0
var drift_m := 0.0
var door_open := 0.0
var _last_v := 0.0
var side_v := 0.0              ## sideways speed, positive to the right
var yaw_v := 0.0               ## turn rate, positive to the right
var steer_f := 0.0
var tyre := 0.0                ## how hard the tyres are sliding, 0 to 1
var brake_on := false
var brake_hold := 0.0
var blink_l := false
var blink_r := false
var blink_t := 0.0
var turn_t := 0.0
var ind_l: StandardMaterial3D
var ind_r: StandardMaterial3D
var rev_m: StandardMaterial3D
var road_p: AudioStreamPlayer3D
var glow: OmniLight3D
var _a: Transform3D
var _b: Transform3D
var plate_no := -1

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
		skid_p = AudioStreamPlayer3D.new(); skid_p.bus = "Sfx"; skid_p.unit_size = 5.0; add_child(skid_p); road_p = AudioStreamPlayer3D.new(); road_p.bus = "Sfx"; road_p.unit_size = 6.0; add_child(road_p)

func visual() -> void:
	if vis: vis.queue_free()
	wheels.clear(); spot.clear()
	vis = Node3D.new(); add_child(vis); base = Node3D.new(); vis.add_child(base); body = Node3D.new(); vis.add_child(body)
	var g: Node3D = load(DIR + id + ".glb").instantiate(); body.add_child(g)
	for l in g.find_children("*", "MeshInstance3D", true, false):
		var n := String(l.name)
		if n.begins_with("wheel"): wheels.append(l)
		elif n == "fork": fork = l
		elif n == "steering": steering = l
		elif n == "door": door = l
		elif n == "door_hole": door_hole = l; l.visible = false
		elif n == "door_p": door2 = l
		elif n == "door_p_hole": door2_hole = l; l.visible = false
		if n.begins_with("wheel") and info.kind != "bike": l.reparent(base)
		elif n != "body": l.reparent(g)
	var sh := MeshInstance3D.new(); var sq := PlaneMesh.new(); sq.size = Vector2(float(info.size[0]) * (1.45 if info.kind != "bike" else 1.0), float(info.size[2]) * 1.22); sh.mesh = sq; sh.material_override = Mats.contact(); sh.position.y = 0.018; sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; base.add_child(sh)
	restyle()
	var h: Array = info.head
	for sx in ([-1.0, 1.0] if info.kind in ["car", "bus"] else [0.0]):
		var sp := SpotLight3D.new(); sp.position = Vector3(h[0] * sx, h[1], h[2]); sp.rotation.x = -0.09; sp.spot_range = 46.0; sp.light_specular = 0.25; sp.spot_angle = 36.0; sp.spot_attenuation = 0.8; sp.light_color = Color(1.0, 0.95, 0.86); sp.light_energy = 0.0; sp.visible = false; sp.shadow_enabled = false; sp.light_volumetric_fog_energy = 0.6; body.add_child(sp); spot.append(sp)
	var tl: Array = info.tail; glow = OmniLight3D.new(); glow.light_color = Color(1.0, 0.06, 0.03); glow.omni_range = 5.0; glow.light_energy = 0.0; glow.visible = false; glow.light_specular = 0.2; glow.position = Vector3(0, tl[1], float(tl[2]) + 0.5); body.add_child(glow)

func restyle() -> void:
	var k := "%s%d" % [spec.paint, int(spec.finish)]
	if not _paint.has(k): _paint[k] = Mats.paint(Color(spec.paint), int(spec.finish))
	var rk := "rim" + String(spec.rim)
	if not _paint.has(rk): _paint[rk] = Mats.std(Color(spec.rim), 0.25, 0.85)
	head_m = Mats.glow(Color(0.95, 0.97, 1.0), 0.4); tail_m = Mats.glow(Color(0.17, 0.003, 0.004), 0.1); tail_m.roughness = 0.12
	ind_l = Mats.std(Color(0.95, 0.45, 0.05), 0.2); ind_r = ind_l.duplicate(); rev_m = Mats.std(Color(0.88, 0.88, 0.88), 0.15)
	for q in [ind_l, ind_r]: q.emission_enabled = true; q.emission = Color(1.0, 0.45, 0.03); q.emission_energy_multiplier = 0.0
	rev_m.emission_enabled = true; rev_m.emission = Color(1, 1, 0.95); rev_m.emission_energy_multiplier = 0.0
	if plate_no < 0: plate_no = randi() % 32
	Mats.apply(vis, {"plate_f": Mats.plate(plate_no, Color(0.96, 0.96, 0.94)), "plate_r": Mats.plate(plate_no, Color(0.98, 0.80, 0.12)), "indicator_l": ind_l, "indicator_r": ind_r, "reverse": rev_m, "paint": _paint[k], "rim": _paint[rk], "head": head_m, "tail": tail_m})

func low_roof() -> float: return clampf(float(info.seat[1]) + 0.93 - (float(info.size[1]) - 0.17), 0.0, 0.17) if info.kind not in ["bike", "tuk", "bus"] else 0.0
func fit_k() -> float: return 0.94 if info.kind == "tuk" else 1.0 - low_roof() * 0.5
func seat_pos() -> Vector3: return Vector3(info.seat[0], info.seat[1] - low_roof() * 0.55, info.seat[2])
func pseat_pos() -> Vector3: var q: Array = info.pseat; return Vector3(q[0], q[1] - low_roof() * 0.75, q[2])
func exit_pos() -> Vector3: return to_global(Vector3(info.exit[0], 0.0, info.exit[2]))
func door_of(pas: bool) -> Node3D: return door2 if pas else door
func open_door(pas: bool, k: float) -> void:
	if pas: door2_open = k
	else: door_open = k
	_doors()
func _doors() -> void:
	if door: door.basis = Basis(Vector3.UP, -door_open * 1.05); if door_hole: door_hole.visible = door_open > 0.02
	if door2: door2.basis = Basis(Vector3.UP, door2_open * 1.05); if door2_hole: door2_hole.visible = door2_open > 0.02
## the door handle in the space of the body, closed or wherever the door is now
func handle_of(pas: bool) -> Vector3: var h: Array = info.phandle if pas else info.handle; return Vector3(h[0], h[1], h[2])
func handle_now(pas: bool, inside := false) -> Vector3:
	var d := door_of(pas); var h := handle_of(pas); if inside: h += Vector3(-signf(h.x) * 0.13, 0.0, -0.12)
	return d.position + d.basis * (h - d.position)
func seat_cfg(pas := false) -> Dictionary:
	var s := pseat_pos() if pas else seat_pos()
	if pas:   # hands rest on the lap
		var room := 0.40 if info.kind != "bus" else 0.46; return {"hands": Vector3(0.10, 0.17, 0.30), "feet": Vector3(0.12, maxf(-0.44, -(s.y - (0.42 if info.kind == "tuk" else 0.34))), room), "lean": -0.12, "wheel": true, "idle": true}
	if info.kind == "bike" or info.kind == "tuk":
		var h: Array = info.hands; var f: Array = info.feet
		return {"hands": Vector3(h[0], h[1] - s.y, -(h[2] - s.z)), "feet": Vector3(f[0], f[1] - s.y + 0.06, -(f[2] - s.z)), "lean": info.lean, "astride": info.kind == "bike", "wheel": false}
	var w: Array = info.wheel; return {"hands": Vector3(0.168 if info.kind == "car" else 0.22, float(w[1]) - s.y + 0.02, -(float(w[2]) - s.z) - 0.02), "feet": Vector3(0.13, minf(-0.16, -(s.y - 0.36)) if info.kind == "car" else -0.42, 0.74 if info.kind == "car" else 0.52), "lean": (-0.16 - clampf((1.5 - float(info.size[1])) * 0.75, 0.0, 0.26)) if info.kind == "car" else -0.10, "wheel": true}

func _physics_process(dt: float) -> void:
	if remote: return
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
	# ---- steering: a smooth hand on the wheel, less angle the faster you go
	var L: float = info.base; var lf := L * 0.5; var lr := L - lf; var av := absf(speed); var G := 9.81; var mu := 1.02 * grip
	var rate := (3.4 if absf(steer_in) > absf(steer_f) and signf(steer_in) == signf(steer_f + steer_in * 0.001) else 5.2) / (1.0 + av * 0.018)
	steer_f = move_toward(steer_f, steer_in, rate * dt); var eased := signf(steer_f) * pow(absf(steer_f), 1.25)
	var lock := deg_to_rad(35.0 if info.kind != "bus" else 44.0); var mx := minf(lock, atan(L * mu * G * 0.92 / maxf(1.0, av * av)) + deg_to_rad(2.2))
	var aim := eased * mx
	if av > 7.0 and not bike: aim += clampf(atan2(side_v, av), -0.35, 0.35) * 0.55   # gentle help to catch a slide
	steer = lerpf(steer, clampf(aim, -lock, lock), 1.0 - exp(-dt * 14.0))
	# ---- tyres: front and rear grip build up, peak and fade
	var steps := 4; var h := dt / steps; var slide := 0.0
	for i in steps:
		var wk := speed * tan(steer) / L; var vk := wk * lr
		if av > 1.2 and speed > 0.0:
			var af := atan2(side_v + lf * yaw_v, speed) - steer; var ar := atan2(side_v - lr * yaw_v, speed); var rear := (0.42 if handbrake and av > 5.0 else 1.1) * (1.0 - 0.12 * throttle * float(stat.acc > 9.0))
			var ff := -mu * G * (lr / L) * sin(1.35 * atan(9.0 * af)); var fr := -mu * rear * G * (lf / L) * sin(1.35 * atan(10.5 * ar))
			var dv := side_v + (ff * cos(steer) + fr - speed * yaw_v) * h; var dw := yaw_v + (lf * ff - lr * fr) / (lf * lr * 1.15) * h
			var k := smoothstep(2.0, 6.0, av); side_v = lerpf(vk, dv, k); yaw_v = lerpf(wk, dw, k); slide = maxf(slide, maxf(absf(ar) - 0.15, absf(af) - 0.19) * smoothstep(5.0, 9.0, av))
		else: side_v = lerpf(side_v, vk, 0.35); yaw_v = lerpf(yaw_v, wk, 0.35)
	if bike: side_v *= 0.9; slide *= 0.4
	slip = atan2(side_v, maxf(2.0, av)); tyre = lerpf(tyre, clampf(slide * 6.0, 0.0, 1.0), 1.0 - exp(-dt * (12.0 if slide * 6.0 > tyre else 7.0)))
	speed -= speed * minf(0.6, absf(slip) * 0.9) * dt
	var yaw_rate := -yaw_v; rotate_y(yaw_rate * dt); var fwd := -global_basis.z
	velocity = fwd * speed + global_basis.x * side_v; velocity.y = 0.0
	if absf(slip) > 0.14 and av > 7.0: drift_m += av * dt
	var before := velocity
	if absf(speed) > 0.02:
		var hit := move_and_collide(velocity * dt)
		if hit:
			var n := hit.get_normal(); n.y = 0.0; n = n.normalized(); var into := maxf(0.0, -before.normalized().dot(n)) if before.length() > 0.1 else 0.0
			var col := hit.get_collider()
			if absf(speed) * into > 2.5 and bump_t <= 0.0: Sfx.play_at("bump", global_position, clampf(absf(speed) * into / 14.0, 0.15, 1.0)); bumps += 1; bump_t = 0.6
			if col is Vehicle and not col.driven and not col.remote: col.nudge(before * into * 0.35)
			speed *= 1.0 - into * 0.92; side_v *= 0.3; yaw_v *= 0.4
			move_and_collide(hit.get_remainder().slide(n) * 0.9 + n * 0.02)
			if into > 0.7 and absf(speed) < 2.0: speed = -signf(before.dot(fwd)) * 0.6
	bump_t -= dt
	global_position.y = 0.0
	pitch = lerpf(pitch, clampf((speed - _last_v) / dt * (0.0058 if not bike else 0.004), -0.05, 0.05), dt * 5.0); _last_v = speed
	var lateral := yaw_rate * speed
	roll = lerpf(roll, clampf(-lateral * (0.0052 if info.kind != "bus" else 0.0075), -0.065, 0.065) if not bike else clampf(atan(lateral / 9.8), -0.8, 0.8), 1.0 - exp(-dt * (5.5 if not bike else 6.5)))
	_a = _b; _b = global_transform
	if _a.origin.distance_to(_b.origin) > 4.0: _a = _b

func nudge(v: Vector3) -> void:
	var f := v.dot(-global_basis.z); speed = clampf(speed + f, -4.0, 6.0)

func _process(dt: float) -> void:
	if not body: return
	if driven: return   # the vehicle you drive is drawn right before the camera moves, see Main
	show_now(dt)
func show_now(dt: float) -> void:
	if not remote and is_physics_processing(): vis.global_transform = _a.interpolate_with(_b, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)) if _b != Transform3D() else global_transform
	else: vis.transform = Transform3D()
	_visual(dt)
func snap_to(p: Vector3, y: float) -> void:
	global_position = p; rotation.y = y; speed = 0.0; side_v = 0.0; yaw_v = 0.0; slip = 0.0; steer_f = 0.0; steer = 0.0; _a = global_transform; _b = _a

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
	if steering: steering.basis = Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, steer / 0.6 * -1.32)
	_doors()
	var idle := 0.0
	body.rotation = Vector3(pitch, 0.0, roll if info.kind != "bike" else roll); body.position.y = idle - absf(pitch) * 0.25
	if info.kind == "bike" and not driver and not remote: body.rotation.z = 0.12
	if driver:
		driver.steer = clampf(steer / 0.6, -1.0, 1.0); driver.head_yaw = lerpf(driver.head_yaw, 62.0 if speed < -0.6 and info.kind != "bike" else 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if info.kind == "bike": driver.reach["foot.L"] = [Vector3(-0.34, 0.0, float(info.seat[2]) - 0.10), 1.0 - smoothstep(0.6, 2.4, absf(speed))]   # a foot down when standing still
	head_m.emission_energy_multiplier = 7.0 if lights else 0.4
	# brake lights react to the pedal or hand brake at any speed and never flicker
	var braking := driver != null and ((brake > 0.04 and speed > -0.25) or (handbrake and driven))
	if braking: brake_hold = 0.22
	brake_hold -= dt; brake_on = brake_hold > 0.0
	tail_m.emission = Color(1.0, 0.02, 0.015); tail_m.emission_energy_multiplier = lerpf(tail_m.emission_energy_multiplier, 4.2 if brake_on else (0.8 if lights else 0.10), clampf(dt * 25.0, 0.0, 1.0)); glow.visible = brake_on and (driven or Config.q() >= 2); glow.light_energy = 0.7 if brake_on else 0.0
	rev_m.emission_energy_multiplier = 3.0 if driver and speed < -0.25 else 0.0
	# indicators follow the steering wheel and switch off after the turn
	if driver and driven: turn_t = clampf(turn_t + dt * (1.0 if absf(steer_f) > 0.55 and absf(speed) < 14.0 and absf(speed) > 0.5 else -0.8), 0.0, 1.0); blink_l = turn_t > 0.35 and (steer_f < 0.0 or blink_l and steer_f < 0.3); blink_r = turn_t > 0.35 and not blink_l
	blink_t = fmod(blink_t + dt, 0.72); var on_b := blink_t < 0.38; ind_l.emission_energy_multiplier = 5.0 if blink_l and on_b and driver else 0.0; ind_r.emission_energy_multiplier = 5.0 if blink_r and on_b and driver else 0.0
	for s in spot: s.visible = lights and (driven or Config.q() >= 2); s.light_energy = (5.0 if driven else 2.2) * lerpf(0.12, 1.0, nightness)
	var on := driver != null
	var r := absf(speed) / (float(stat.top) / 3.6); var gear := fmod(r * 5.0, 1.0) if r < 0.98 else 1.0
	rpm = lerpf(rpm, (0.16 + 0.62 * gear + 0.22 * throttle) if stat.engine != "ev" else r * 1.1 + 0.05, clampf(dt * 7.0, 0.0, 1.0))
	if sound:
		if on and not sound.playing: sound.stream = Sfx.engine(stat.engine); sound.play()
		elif not on and sound.playing: sound.stop()
		if on: sound.pitch_scale = 0.55 + rpm * 1.5; sound.volume_db = linear_to_db(0.16 + 0.34 * throttle + 0.12 * r) - (10.0 if stat.engine == "ev" else 4.0)
		if horn and not horn_p.playing: horn_p.stream = Sfx.horn(info.kind); horn_p.play()
		elif not horn and horn_p.playing: horn_p.stop()
		# tyres only sing when they really slide, and swell in and out softly
		if tyre > 0.08 and not skid_p.playing: skid_p.stream = Sfx.get_s("skid"); skid_p.play(randf() * 2.0)
		if skid_p.playing: skid_p.volume_db = linear_to_db(maxf(0.0002, tyre * 0.32)); skid_p.pitch_scale = clampf(0.86 + absf(speed) * 0.006, 0.86, 1.12); if tyre < 0.02: skid_p.stop()
		if driven and road_p:
			if not road_p.playing: road_p.stream = Sfx.get_s("road"); road_p.play()
			road_p.volume_db = linear_to_db(maxf(0.0002, clampf(absf(speed) / 45.0, 0.0, 1.0) * 0.45 + absf(yaw_v) * minf(absf(speed), 12.0) * 0.006)); road_p.pitch_scale = 0.8 + absf(speed) * 0.012
		elif road_p and road_p.playing: road_p.stop()

func board(p: Person) -> void:
	driver = p; p.seat_cfg = seat_cfg(); p.fit = fit_k()
