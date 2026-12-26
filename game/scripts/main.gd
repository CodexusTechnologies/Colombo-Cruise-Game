extends Node3D
## Colombo Cruise. Owns the world, the player, the camera and the session.

var city: City
var sky: DaySky
var traffic: Traffic
var acts: Activities
var ui: Hud
var cam: Camera3D
var body: CharacterBody3D
var me: Person
var car: Vehicle
var in_car := false
var busy := false
var hold := false
var playing := false
var paused := false
var photo := false
var bench := false
var yaw := 0.0
var pitch := -0.18
var look_t := 9.0
var cam_mode := 0
var cam_dist := 5.0
var zoom := 1.0
var dest := Vector3.INF
var dest_name := ""
var dest_user := false
var dest_left := 0.0
var route := PackedVector2Array()
var route_t := 0.0
var remotes := {}
var touch_move := Vector2.ZERO
var touch_btn := {}
var benches: PackedVector3Array = []
var net_t := 0.0
var world_t := 0.0
var step_t := 0.0
var orbit := 0.0
var smooth_d := 0.0
var smooth_b := 0
var area := ""
var boost_t := 0.0
var smooth_yaw := 0.0
var shake := 0.0
var home: HomeIn          ## set while you are inside one of your homes

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 10; keys(); get_tree().root.title = "Colombo Cruise"
	cam = Camera3D.new(); cam.far = 9000.0; cam.near = 0.12; cam.fov = 62.0; add_child(cam); cam.current = true
	ui = Hud.new(); ui.main = self; add_child(ui); ui.boot()
	await ui.step(0.08, "Reading the map of Colombo"); City.load_data(); await ui.step(0.22, "Drawing the roads"); Roads.init(); await ui.step(0.36, "Raising the skyline")
	sky = DaySky.new(); add_child(sky); sky.hour = 17.45; var c0 := City.new(); add_child(c0); await ui.step(0.66, "Opening the stores"); city = c0; reel_next(); title_cam(0.0); city.focus = cam.position
	traffic = Traffic.new(); traffic.main = self; add_child(traffic); acts = Activities.new(); add_child(acts); acts.setup(self)
	for h in Catalog.PROPERTIES: var p: Dictionary = Catalog.PROPERTIES[h]; var l := Roads.nearest(xz(City.ll(p.lat, p.lon)), 7.5); var n := Vector2(l.dir.y, -l.dir.x); var q: Vector2 = l.p + n * (l.w * 0.5 + 2.0); acts.mark("home", h, p.name, Vector3(q.x, 0, q.y), Color("b48cff"), 1)
	for k in City.meta.chunks: var c: Dictionary = City.meta.chunks[k]; if c.has("bench"): var a := City.floats(c.bench); for i in range(0, a.size(), 3): benches.append(Vector3(a[i], a[i + 2], a[i + 1]))
	Net.world.connect(func(w): if not Net.hosting: apply_world(w))
	Net.event.connect(go_event); Net.players_changed.connect(sync_remotes); Net.left.connect(sync_remotes); Profile.inventory_changed.connect(on_inventory)
	await ui.step(0.8, "Switching on the lights"); city.stream(); var n0 := 0
	while not city.ready_around(200.0) and n0 < 500: n0 += 1; await get_tree().process_frame; ui.step(minf(0.98, 0.8 + n0 * 0.002), "Polishing the paint")
	reel_t = 0.0; acts.visible = false; ui.ready_title()

static func xz(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
func keys() -> void:
	var K := {"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "run": [KEY_SHIFT], "brake": [KEY_SPACE], "use": [KEY_E, KEY_ENTER], "camera": [KEY_C], "lights": [KEY_L], "horn": [KEY_H], "map": [KEY_M], "chat": [KEY_T], "talk": [KEY_V], "photo": [KEY_P], "menu": [KEY_ESCAPE, KEY_TAB], "reset": [KEY_R], "ride": [KEY_G], "call": [KEY_B], "emote1": [KEY_1], "emote2": [KEY_2], "emote3": [KEY_3], "cancel": [KEY_X], "phone": [KEY_N]}
	var J := {"use": JOY_BUTTON_Y, "brake": JOY_BUTTON_A, "run": JOY_BUTTON_LEFT_STICK, "camera": JOY_BUTTON_RIGHT_STICK, "horn": JOY_BUTTON_LEFT_SHOULDER, "lights": JOY_BUTTON_DPAD_UP, "map": JOY_BUTTON_BACK, "menu": JOY_BUTTON_START, "photo": JOY_BUTTON_DPAD_DOWN, "ride": JOY_BUTTON_DPAD_LEFT, "call": JOY_BUTTON_DPAD_RIGHT, "reset": JOY_BUTTON_X, "cancel": JOY_BUTTON_B, "phone": JOY_BUTTON_RIGHT_SHOULDER}
	for a in K:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.25)
		for k in K[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if J.has(a): var b := InputEventJoypadButton.new(); b.button_index = J[a]; InputMap.action_add_event(a, b)
	for q in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]: var m := InputEventJoypadMotion.new(); m.axis = q[1]; m.axis_value = q[2]; InputMap.action_add_event(q[0], m)
	for q in [["gas", JOY_AXIS_TRIGGER_RIGHT], ["rev", JOY_AXIS_TRIGGER_LEFT]]: InputMap.add_action(q[0], 0.05); var m := InputEventJoypadMotion.new(); m.axis = q[1]; m.axis_value = 1.0; InputMap.action_add_event(q[0], m)

# ---------- session ----------
func start_game() -> void:
	if playing: return
	if hero: hero.queue_free(); hero = null
	city.hint = Vector3.INF; acts.visible = true; var look := Profile.resolve(Profile.look()); body = CharacterBody3D.new(); body.collision_layer = 4; body.collision_mask = 1 | 2; body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING; var cs := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = 0.28; cp.height = 1.7; cs.shape = cp; cs.position.y = 0.9; body.add_child(cs); add_child(body); me = Person.new(); me.look = look; body.add_child(me)
	var at := City.ll(6.9256, 79.8455); var hm: String = Profile.d.home
	if hm != "": var p: Dictionary = Catalog.PROPERTIES[hm]; at = City.ll(p.lat, p.lon)
	spawn_at(at)
	if Net.on and not Net.hosting: var k := absi(Net.my_id()) % 5 + 1; var bk := car.global_basis.z * 8.0 * k; car.global_position += bk; body.global_position += bk; ground(body)
	sky.hour = float(Profile.d.hour); sky.speed = 1.0; playing = true; city.focus = body.position; ui.enter_game()
	if Net.on and not Net.hosting: apply_world(Net.last_world)
	for i in 8: traffic.spawn_car(true); 
	for i in 6: traffic.spawn_person(true)
	sync_remotes(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not Config.touch() and not Config.shot else Input.MOUSE_MODE_VISIBLE

func spawn_at(p: Vector3) -> void:
	var l := Roads.lane(p, 7.5, 1.4); place_car(l[0], l[1]); var side := Vector3(cos(l[1]), 0, -sin(l[1])); if in_car: in_car = false; car.driver = null; car.driven = false; me.sit = 0.0; me.reach.clear(); me.head_yaw = 0.0; me.reparent(body, false); me.position = Vector3.ZERO; me.rotation = Vector3.ZERO
	body.global_position = car.global_position - side * 3.4 + car.global_basis.z * 0.5; ground(body); body.rotation.y = l[1] - 0.5; yaw = l[1] - 0.45; smooth_yaw = yaw
func place_car(p: Vector3, y: float) -> void:
	var id: String = Profile.d.current; var sp: Dictionary = Profile.d.vehicles[id]
	if car and (car.id != id or car.spec.paint != sp.paint or car.spec.rim != sp.rim or int(car.spec.finish) != int(sp.finish)):
		if in_car: me.get_parent().remove_child(me); body.add_child(me)
		car.queue_free(); car = null
		if in_car: _make_car(); sit_in(); car.snap_to(p, y); return
	if not car: _make_car()
	car.snap_to(p, y)
func _make_car() -> void: car = Vehicle.new().setup(Profile.d.current, Profile.d.vehicles[Profile.d.current]); add_child(car)
func sit_in() -> void:
	if me.get_parent(): me.reparent(car.body, false)
	else: car.body.add_child(me)
	foot_v = 0.0; me.position = car.seat_pos(); me.rotation = Vector3.ZERO; me.sit = 1.0; me.speed = 0.0; car.board(me); car.driven = true; in_car = true; body.process_mode = Node.PROCESS_MODE_DISABLED
	if car.info.kind == "bike": me.look.hat = "helmet"; me.dress()
func on_inventory() -> void:
	if not playing: return
	me.look = Profile.resolve(Profile.look()); if me.look.sex != _sex: _sex = me.look.sex; me.build()
	else: me.dress()
	if car: place_car(car.global_position, car.rotation.y)
	Net.refresh_me()
var _sex := "male"
func use_vehicle(id: String) -> void:
	if not Profile.d.vehicles.has(id): return
	Profile.d.current = id; Profile.save()
	if playing: var was := in_car; if was: leave_now()
	if playing: bring_car(); Net.refresh_me()
func leave_now() -> void: car.driver = null; car.driven = false; in_car = false; me.reach.clear(); me.head_yaw = 0.0; me.reparent(body, false); me.position = Vector3.ZERO; me.rotation = Vector3.ZERO; me.sit = 0.0; body.process_mode = Node.PROCESS_MODE_INHERIT; body.global_position = car.exit_pos(); ground(body); me.look = Profile.resolve(Profile.look()); me.dress()
var lamp: SpotLight3D
func torch(on: bool) -> void:
	if not lamp: lamp = SpotLight3D.new(); lamp.spot_range = 22.0; lamp.spot_angle = 26.0; lamp.light_energy = 5.0; lamp.light_color = Color(1, 0.96, 0.86); me.add_child(lamp); lamp.position = Vector3(0.2, 1.2, -0.3); lamp.rotation.x = -0.12
	lamp.visible = on
## now and then a boss calls when you are free
var ring_t := 100.0
func calls(dt: float) -> void:
	if not Phone.ring.is_empty():
		Phone.ring.left -= dt; Phone.ring.beep -= dt
		if Phone.ring.beep <= 0.0: Phone.ring.beep = 2.2; Sfx.ui("ring")
		if Phone.ring.left <= 0.0: Phone.miss(); ui.toast("Missed call", "There is a new message on your phone", "call")
	elif acts.cur.is_empty() and not ui.blocking() and not photo and not Config.shot:
		ring_t -= dt
		if ring_t <= 0.0: ring_t = randf_range(210.0, 380.0); var b: String = Careers.ORDER[randi() % Careers.ORDER.size()]; Phone.ring = {"who": b, "left": 16.0, "beep": 0.0}; ui.toast(Careers.B[b].boss + " is calling", "%s. Press N to answer" % Careers.B[b].name if not Config.touch() else Careers.B[b].name + ". Open your phone to answer", "call")
func bring_car() -> void:
	if in_car or busy or home: return
	var l := Roads.lane(body.global_position, 6.0, 1.2); place_car(l[0], l[1]); Sfx.ui("check"); ui.toast("Your vehicle is here", Catalog.VEHICLES[car.id].name, "place")
func travel(p: Vector3) -> void:
	if not acts.cur.is_empty(): ui.toast("Finish your activity first", "", "info"); return
	ui.fade(func(): _drop_home(); spawn_at(p); city.focus = body.position; traffic.clear())
func rest(h: float) -> void: ui.fade(func(): sky.hour = h; sky.update(0.0); Profile.d.hour = h; Profile.save())
func ground(n: Node3D) -> void: n.global_position.y = City.height(n.global_position.x, n.global_position.z)

# ---------- queries used by other systems ----------
func player_pos() -> Vector3: return car.global_position if in_car else body.global_position
func focus_pos() -> Vector3: return player_pos() if playing else cam.global_position
func vehicles() -> Array:
	var o := []; if car: o.append(car)
	for r in remotes.values(): if is_instance_valid(r.car): o.append(r.car)
	return o
func walkers() -> Array:
	var o := []; if playing and not in_car: o.append(body.global_position)
	for r in remotes.values(): if not r.inside: o.append(r.p.global_position)
	return o
func set_dest(p: Vector3, n: String, user := true) -> void: dest = p; dest_name = n; dest_user = user; route = Roads.route(xz(player_pos()), xz(p)); dest_left = Roads.length(route); route_t = 0.0
func clear_dest() -> void: dest = Vector3.INF; route = PackedVector2Array(); dest_left = 0.0

# ---------- input ----------
func active() -> bool: return playing and not ui.blocking() and not busy
func _unhandled_input(e: InputEvent) -> void:
	if not playing: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not ui.blocking(): look(e.relative * 0.0026)
	elif e is InputEventMouseButton and e.pressed and not ui.blocking():
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = clampf(zoom * 0.9, 0.12 if photo else 0.6, 1.8)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = clampf(zoom * 1.1, 0.12 if photo else 0.6, 1.8)
		elif e.button_index == MOUSE_BUTTON_LEFT and photo: snap()
		elif not Config.touch(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e.is_action_pressed("menu") and not e.is_echo(): ui.toggle_menu(); get_viewport().set_input_as_handled(); return
	if ui.scr != null and not ui.chat_open and not e.is_echo() and (e.is_action_pressed("map") and ui.scr_name == "menu_map" or e.is_action_pressed("phone") and ui.scr_name == "phone"): ui.toggle_menu(); get_viewport().set_input_as_handled(); return   # the same key closes it again
	if ui.blocking() or e.is_echo(): return
	for a in ["use", "camera", "lights", "map", "chat", "photo", "reset", "ride", "call", "emote1", "emote2", "emote3", "cancel", "phone"]: if e.is_action_pressed(a): do(a); get_viewport().set_input_as_handled(); return
func look(d: Vector2) -> void: var s: float = Config.data.sens * (zoom if photo else 1.0); yaw -= d.x * s; pitch = clampf(pitch - d.y * s * (-1.0 if Config.data.invert else 1.0), -1.2, 1.1 if photo else 0.45); look_t = 0.0
func do(a: String) -> void:
	match a:
		"use":
			if photo: snap()
			elif not busy: use()
		"camera": cam_mode = (cam_mode + 1) % 3; Sfx.ui("hover")
		"lights": if in_car: car.lights = not car.lights; Sfx.ui("click")
		"map":
			if not home: ui.open("map")
			else: ui.toast("The map opens outside", "Go out of the front door first", "map")
		"phone": ui.open("phone")
		"chat": ui.focus_chat()
		"photo": photo = not photo; zoom = 1.0; ui.photo_mode(photo); Sfx.ui("click"); me.visible = not (photo and not in_car)
		"reset": if in_car and absf(car.speed) < 4.0: var l := Roads.lane(car.global_position, 6.0); place_car(l[0], l[1])
		"ride": if acts.cur.is_empty() and not home: var r := acts.ride(); if r != "": ui.toast("Not yet", r, "info")
		"call": bring_car()
		"emote1": emote("wave")
		"emote2": emote("ayubowan")
		"emote3": emote("dance")
		"cancel": acts.cancel()
func emote(n: String) -> void: if not in_car: me.play_emote(n, 3.2 if n != "dance" else 8.0)
func snap() -> void:
	Sfx.ui("shutter"); ui.flash(); acts.photo(cam)
	if Config.shot: return
	ui.visible = false; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); ui.visible = true; DirAccess.make_dir_recursive_absolute("user://photos"); im.save_jpg("user://photos/colombo_%d.jpg" % Time.get_unix_time_from_system(), 0.92)
func prompt() -> Array:   ## what the use key does right now
	if busy or not playing: return []
	if bench: return ["use", "Stand up"]
	if home: return home.prompt()
	var jp := acts.job_prompt(); if jp != "": return ["job", jp]
	var m := acts.nearest_mark(player_pos())
	if in_car: return ["mark", {"trial": "Start ", "park": "Start ", "tour": "Start ", "shop": "Enter ", "home": "Visit "}[m.kind] + m.name, m] if not m.is_empty() and absf(car.speed) < 6.0 else (["use", "Get out"] if absf(car.speed) < 1.5 else [])
	if not m.is_empty(): return ["mark", {"trial": "Start ", "park": "Start ", "tour": "Start ", "shop": "Enter ", "home": "Visit "}[m.kind] + m.name, m]
	if car and body.global_position.distance_to(car.global_position) < 3.2 + car.info.size[2] * 0.4: return ["use", "Get in " + car.stat.name]
	for b in benches: if Vector2(b.x - body.global_position.x, b.z - body.global_position.z).length() < 1.7: return ["bench", "Sit and enjoy the view", b]
	return []
func use() -> void:
	var p := prompt(); if p.is_empty(): return
	if p[0] == "mark":
		if p[2].kind == "shop": ui.open("shop_" + p[2].id)
		elif p[2].kind == "home": ui.open("home_" + p[2].id)
		else: var r := acts.begin(p[2]); if r != "": ui.toast("Not yet", r, "info"); Sfx.ui("back")
	elif p[0] == "job": acts.play_step()
	elif p[0] == "home": home.use(p[2])
	elif bench: stand()
	elif p[0] == "bench": sit_bench(p[2])
	elif in_car: get_out()
	else: get_in()
func sit_bench(b: Vector3) -> void:
	busy = true; bench = true; body.process_mode = Node.PROCESS_MODE_DISABLED; var y := City.height(b.x, b.z); var t := create_tween().set_parallel(); me.seat_cfg = {"hands": Vector3(0.13, 0.12, 0.30), "feet": Vector3(0.12, -0.43, 0.43), "lean": -0.10, "wheel": true}; me.speed = 0.0
	var ry := -b.y; var back := Vector3(sin(ry), 0, cos(ry)); t.tween_property(body, "global_position", Vector3(b.x, y + 0.50, b.z) + back * 0.10, 0.9).set_trans(Tween.TRANS_SINE); body.rotation.y = lerp_angle(body.rotation.y, ry, 1.0); yaw = ry; t.tween_property(me, "sit", 1.0, 0.9); await t.finished; busy = false
func stand() -> void:
	busy = true; var f := -body.global_basis.z; var t := create_tween().set_parallel(); var p := body.global_position + f * 0.7; p.y = City.height(p.x, p.z); t.tween_property(me, "sit", 0.0, 0.7); t.tween_property(body, "global_position", p, 0.7); await t.finished; bench = false; body.process_mode = Node.PROCESS_MODE_INHERIT; busy = false
func enter_home(id: String) -> void:
	if not acts.cur.is_empty(): ui.toast("Finish your activity first", "", "info"); return
	ui.close_all(); ui.fade(func():
		if home: home.queue_free()
		if in_car: leave_now()
		Profile.d.home = id; clear_dest(); traffic.clear(); home = HomeIn.new(); add_child(home); home.setup(self, id); car.visible = false; sky.indoor = true; body.global_position = home.door() + Vector3(0, 0, -0.5); body.rotation.y = 0.0; yaw = 0.0; pitch = -0.12; foot_v = 0.0; me.visible = true; ui.area_card(Catalog.PROPERTIES[id].name))
func leave_home(to := Vector3.INF) -> void:
	if not home: return
	var p: Dictionary = Catalog.PROPERTIES[home.id]; var at := City.ll(p.lat, p.lon) if to == Vector3.INF else to
	ui.fade(func(): _drop_home(); spawn_at(at); city.focus = body.position)
func _drop_home() -> void: if home: home.queue_free(); home = null; car.visible = true; sky.indoor = false
func floor_y(p: Vector3) -> float: return home.global_position.y if home else City.height(p.x, p.z)
func get_in() -> void:
	busy = true; body.process_mode = Node.PROCESS_MODE_DISABLED; var v := car; me.reach.clear(); await Boarding.walk(body, me, Boarding.path(v, body.global_position))
	if v.info.kind == "bike": me.look.hat = "helmet"; me.dress()
	me.reparent(v.body, true); me.rotation.x = 0.0; me.rotation.z = 0.0; await Boarding.enter(me, v); sit_in(); smooth_yaw = v.rotation.y; yaw = v.rotation.y; look_t = 9.0; busy = false
	car.lights = sky.night > 0.35; ui.tip("drive")
func get_out() -> void:
	busy = true; var v := car; v.driven = false; v.speed = 0.0; v.driver = null; v.horn = false; await Boarding.leave(me, v); var to := v.body.to_global(me.position); to.y = City.height(to.x, to.z)
	body.global_position = to; body.global_rotation = Vector3(0, me.global_rotation.y, 0); me.reparent(body, false); me.position = Vector3.ZERO; me.rotation = Vector3.ZERO; in_car = false; body.process_mode = Node.PROCESS_MODE_INHERIT
	if v.info.kind == "bike": me.look = Profile.resolve(Profile.look()); me.dress()
	busy = false; foot_v = 0.0

# ---------- every frame ----------
func _process(dt: float) -> void:
	if not city: return
	sky.update(dt); city.set_night(sky.night, fposmod(Time.get_ticks_msec() * 0.00002 + 0.86, 1.0))
	if not playing: title_cam(dt); ambience(); return
	Profile.buff_t = maxf(0.0, Profile.buff_t - dt); drive_input(); walk(dt); if car and car.driven: car.show_now(dt)
	camera(dt); ambience(); acts.tick(dt); calls(dt); travel_stats(dt); network(dt)
	if not Net.on or Net.hosting: sky.weather_tick(dt)
	if dest != Vector3.INF:
		route_t -= dt
		if route_t <= 0.0: route_t = 1.0; route = Roads.route(xz(player_pos()), xz(dest)); dest_left = Roads.length(route)
		if dest_user and xz(player_pos()).distance_to(xz(dest)) < 22.0: ui.toast("You have arrived", dest_name, "place"); Sfx.ui("check"); clear_dest()
## ---------- the film behind the start screen ----------
const REEL := [["drive", 9.0, [6.9128, 79.8477], [6.8960, 79.8527]], ["orbit", 8.0, "lotus_tower"], ["chase", 8.5, [6.9262, 79.8447], [6.9120, 79.8492]], ["dolly", 7.5, "independence_hall", [-24, 2.0, 62], [-13, 3.4, 57], [-9, 7.5, 10]], ["dolly", 7.5, "town_hall", [44, 2.4, 112], [30, 5.0, 104], [6, 14, 0]], ["orbit", 8.0, "one_galle_face"]]
var hero: Vehicle
var reel_i := -1
var reel_t := 0.0
var hero_path := PackedVector2Array()
func reel_next() -> void:
	reel_i = (reel_i + 1) % REEL.size(); reel_t = 0.0; var q: Array = REEL[reel_i]; hero_path = PackedVector2Array(); if hero: hero.visible = false
	if q[0] in ["drive", "chase"]:
		hero_path = film_road(xz(City.ll(q[2][0], q[2][1])))
		if hero: hero.queue_free()
		hero = Vehicle.new().setup("comet" if q[0] == "drive" else "nelum_e", {"paint": "c8102e" if q[0] == "drive" else "f4f4f0", "finish": 0, "rim": "151619"}); hero.remote = true; add_child(hero); hero.lights = true
	city.hint = Vector3.INF if Config.shot else reel_at((reel_i + 1) % REEL.size())
func reel_at(i: int) -> Vector3:
	var q: Array = REEL[i]; if q[0] in ["drive", "chase"]: var fr := film_road(xz(City.ll(q[2][0], q[2][1]))) if not Config.shot else PackedVector2Array(); return Vector3(fr[20].x, 0, fr[20].y) if fr.size() > 20 else City.ll(q[2][0], q[2][1])
	for l in City.meta.landmarks + City.meta.shops: if l.id == q[2]: return Vector3(l.x, 0, l.z)
	return Vector3.ZERO
## the hero keeps to the middle of its own lane: the route is offset by a quarter of
## each road's width, smoothed, and pulled in wherever a wheel would leave the tar
## a long straight road near a place where the whole drive stays between the kerbs
func film_road(near: Vector2) -> PackedVector2Array:
	var l := []; for k in Roads.E.size(): var e: Dictionary = Roads.E[k]; if e.w >= 10.0 and e.len > 185.0: l.append([near.distance_to(Roads.at(k, e.len * 0.5)[0]), k])
	l.sort_custom(func(a, b): return a[0] < b[0]); var best := PackedVector2Array(); var bs := 1e9
	for q in l.slice(0, 60):
		for f in 2:
			var pts: PackedVector2Array = Roads.E[q[1]].p.duplicate(); if f: pts.reverse()
			var p := lane_path(pts); var bad := 0.0; var keep := hero_path; hero_path = p
			for i in 80:
				var a := along(30.0 + i * 1.6); var b := Basis(Vector3.UP, a[1]); for c in [[1.05, 2.3], [-1.05, 2.3], [1.05, -2.3], [-1.05, -2.3]]: var s: Vector3 = a[0] + b * Vector3(c[0], 0, c[1]); if not tar(xz(s)): bad += 1.0
			hero_path = keep; if bad < bs: bs = bad; best = p
			if bad == 0.0: return best
	return best
func lane_path(rt: PackedVector2Array) -> PackedVector2Array:
	var d := PackedVector2Array(); for i in rt.size() - 1: var n := maxi(1, int(rt[i].distance_to(rt[i + 1]) / 2.0)); for k in n: d.append(rt[i].lerp(rt[i + 1], float(k) / n))
	var c := PackedVector2Array()
	for i in d.size():
		var a := Vector2.ZERO; for k in range(-7, 8): a += d[clampi(i + k, 0, d.size() - 1)]
		c.append(a / 15.0)
	var o := PackedVector2Array()
	for i in c.size():
		var u := (c[mini(i + 2, c.size() - 1)] - c[maxi(i - 2, 0)]).normalized(); var l := Vector2(u.y, -u.x); var n := Roads.nearest(c[i], 7.0); var off: float = float(n.get("w", 9.0)) * 0.25
		while off > 0.2 and not (tar(c[i] + l * (off + 1.3) + u * 2.6) and tar(c[i] + l * (off + 1.3) - u * 2.6)): off -= 0.2
		o.append(c[i] + l * off)
	for _r in 3: for i in range(1, o.size() - 1): o[i] = o[i - 1] * 0.25 + o[i] * 0.5 + o[i + 1] * 0.25
	return o
static func tar(p: Vector2) -> bool: return City.surface(p.x, p.y) == 1
func along(d: float) -> Array:
	var i := clampi(int(d / 2.0), 0, maxi(0, hero_path.size() - 4)); if hero_path.size() < 5: return [Vector3.ZERO, 0.0]
	var p := hero_path[i].lerp(hero_path[i + 1], fposmod(d, 2.0) / 2.0); var u := (hero_path[mini(i + 3, hero_path.size() - 1)] - hero_path[maxi(i - 1, 0)]).normalized(); return [Vector3(p.x, 0, p.y), atan2(-u.x, -u.y)]
func title_cam(dt: float) -> void:
	if reel_i < 0: return
	reel_t += dt; sky.speed = 0.25; if sky.hour > 18.45 and sky.hour < 19.0: sky.hour = 17.3
	var q: Array = REEL[reel_i]; var T: float = q[1]; if reel_t >= T: reel_next(); q = REEL[reel_i]; T = q[1]
	var k := reel_t / T; ui.film(clampf(minf(reel_t / 0.45, (T - reel_t) / 0.45), 0.0, 1.0)); var c := reel_at(reel_i)
	match q[0]:
		"drive", "chase":
			var v := 13.0; var d := 34.0 + reel_t * v; var a := along(d); var b := along(d + 6.0); hero.global_position = a[0]; hero.rotation.y = lerp_angle(hero.rotation.y, a[1], 1.0 - exp(-dt * 5.0)) if reel_t > 0.1 else a[1]; hero.speed = v; hero.steer = clampf(wrapf(b[1] - a[1], -PI, PI), -0.4, 0.4); hero.visible = true
			var h := Basis(Vector3.UP, hero.rotation.y); var off := Vector3(lerpf(3.6, 2.2, k), lerpf(0.75, 1.15, k), lerpf(-7.4, -5.2, k)) if q[0] == "drive" else Vector3(lerpf(-3.4, 2.6, k), lerpf(1.1, 1.9, k), lerpf(6.4, 7.6, k)); cam.fov = 44.0 if q[0] == "drive" else 50.0
			cam.look_at_from_position(hero.global_position + h * off, hero.global_position + Vector3(0, 0.75, 0) + h * (Vector3(1.9, 0.15, 0) if q[0] == "drive" else Vector3(-1.4, 0.5, -6.0)))
		"orbit": var far := 330.0 if q[2] == "lotus_tower" else 360.0; var a2 := (-2.05 if q[2] == "lotus_tower" else -1.9) + k * 0.22; cam.fov = 50.0; cam.look_at_from_position(c + Vector3(sin(a2) * far, lerpf(38, 60, k), cos(a2) * far), c + Vector3(0, 128 if q[2] == "lotus_tower" else 60, 0) + Vector3(cos(a2), 0, -sin(a2)) * 70.0)
		"dolly":
			var l := Activities.landmark(q[2]); var b2 := Basis(Vector3.UP, deg_to_rad(l.rot)); var v3 := func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
			cam.fov = 46.0; cam.look_at_from_position(c + b2 * v3.call(q[3]).lerp(v3.call(q[4]), k), c + b2 * v3.call(q[5]))
		"store": var g: Node3D = city.shop_nodes[q[2]]; cam.fov = 50.0; var t3 := g.global_transform; cam.look_at_from_position(t3 * Vector3(lerpf(-25, -17, k), lerpf(1.7, 2.6, k), lerpf(29, 27, k)), t3 * Vector3(lerpf(-9, -5, k), 5.6, 8))
func inp() -> Vector2:
	if not active() or photo: return Vector2.ZERO
	var v := Input.get_vector("left", "right", "up", "down"); return v if touch_move == Vector2.ZERO else touch_move
func pressed(a: String) -> bool: return active() and (Input.is_action_pressed(a) or touch_btn.get(a, false))
func drive_input() -> void:
	if not in_car: return
	var v := inp(); var kb := touch_move == Vector2.ZERO
	car.steer_in = v.x if active() else 0.0; var g := 0.0; var b := 0.0
	if Config.touch() and not kb or Config.touch(): g = 1.0 if touch_btn.get("gas", false) else 0.0; b = 1.0 if touch_btn.get("rev", false) else 0.0
	if active() and not photo: g = maxf(g, maxf(Input.get_action_strength("gas"), Input.get_action_strength("up") if kb and not Input.is_joy_button_pressed(0, JOY_BUTTON_INVALID) else 0.0)); b = maxf(b, maxf(Input.get_action_strength("rev"), Input.get_action_strength("down") if kb else 0.0))
	if hold or busy or paused: g = 0.0; b = 1.0 if car.speed > 0.4 else 0.0
	if not active(): g = 0.0; b = 0.35 if car.speed > 0.5 else 0.0
	car.throttle = g; car.brake = b; car.handbrake = pressed("brake") or hold; car.horn = pressed("horn")
	if City.surface(car.global_position.x, car.global_position.z) == 0 and not acts.landmark("galle_face_pier").is_empty(): var l := Roads.lane(car.global_position, 6.0); place_car(l[0], l[1])
var foot_v := 0.0
var jump_ok := true
var block_k := 1.0
func walk(dt: float) -> void:
	if in_car or busy or bench: return
	var v := inp(); var run := pressed("run") or v.length() > 0.96 and touch_move != Vector2.ZERO; var goal := (4.3 if run else 1.5) * (1.22 if boost_t > 0.0 else 1.0) * minf(1.0, v.length()); var dir := Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw)
	boost_t = maxf(0.0, boost_t - dt)
	if v.length() > 0.08:
		# people turn faster when slow and arc round when running
		var want := atan2(-dir.x, -dir.z); var d := wrapf(want - body.rotation.y, -PI, PI); body.rotation.y += clampf(d * 7.0, -1.0, 1.0) * lerpf(6.5, 4.2, clampf(foot_v / 4.0, 0.0, 1.0)) * dt if absf(d) > 0.02 else d
		goal *= clampf(1.15 - absf(d) * 0.45, 0.25, 1.0); me.emote_t = 0.0 if me.emote_t > 0.4 else me.emote_t
	else: goal = 0.0
	if pressed("brake") and me.clip == "" and jump_ok: me.jump(foot_v > 1.9); jump_ok = false; Sfx.play_at("step", body.global_position, 0.2)
	if not pressed("brake"): jump_ok = true
	if me.clip == "jump" and me.clip_t < 0.35: goal *= 0.35
	foot_v = move_toward(foot_v, goal, dt * (3.4 if goal > foot_v else 5.2)); dir = -body.global_basis.z; var sp := foot_v
	var before := body.global_position; body.velocity = dir * sp; body.move_and_slide()
	if not home and City.surface(body.global_position.x, body.global_position.z) == 0 and not city.on_pier(body.global_position): body.global_position = before
	if home: body.global_position.y = home.global_position.y
	else: body.global_position.y = lerpf(body.global_position.y, City.height(body.global_position.x, body.global_position.z) if city.pier_y(body.global_position) < 0.0 else city.pier_y(body.global_position), clampf(dt * 14.0, 0, 1))
	me.speed = xz(body.global_position - before).length() / maxf(dt, 0.001)
	if me.speed > 0.4 and me.clip == "": step_t -= dt * me.speed; if step_t <= 0.0: step_t = Person.stride(me.speed) * 0.5; Sfx.play_at("step", body.global_position, 0.25)
	Profile.bump("walk", me.speed * dt); Profile.daily("walk", me.speed * dt)
func camera(dt: float) -> void:
	if home and home.design: return
	look_t += dt; var js := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if js.length() > 0.15 and active(): look(js * dt * 2.4)
	var piv: Vector3; var dist := 3.4 * zoom; var fov := 60.0
	if photo: piv = (me.global_position + Vector3(0, 1.62, 0)) if not in_car else car.vis.global_position + Vector3(0, car.info.size[1] + 0.4, 0); cam.fov = lerpf(cam.fov, 62.0 * zoom, dt * 10.0); cam.global_position = piv; cam.rotation = Vector3(pitch, yaw, 0); return
	if in_car or car and busy and me.get_parent() == car.body:
		var sz: Array = car.info.size; var spd := absf(car.speed); if look_t > 1.6 and spd > 1.5: smooth_yaw = lerp_angle(smooth_yaw, car.vis.global_rotation.y - clampf(car.slip, -0.5, 0.5) * 0.45 - car.steer * 0.12 if car.speed > -1.0 else car.vis.global_rotation.y, 1.0 - exp(-dt * 4.2)); yaw = lerp_angle(yaw, smooth_yaw, 1.0 - exp(-dt * 7.0)); pitch = lerpf(pitch, -0.13, dt * 2.0)
		else: smooth_yaw = yaw
		if cam_mode == 2 and in_car:
			var s := car.seat_pos(); cam.global_transform = car.body.global_transform * Transform3D(Basis.from_euler(Vector3(pitch + 0.10, wrapf(yaw - car.vis.global_rotation.y, -PI, PI), 0)), s + Vector3(0, 0.66, -0.06)); cam.fov = lerpf(cam.fov, 74.0, dt * 5.0); me.visible = false; return
		me.visible = true; piv = car.vis.global_position + Vector3(0, sz[1] * 0.82 + 0.15, 0); dist = (sz[2] * 0.82 + 2.5) * zoom * (1.55 if cam_mode == 1 else 1.0) + spd * 0.035; fov = 60.0 + clampf(spd * 0.33, 0.0, 17.0)
	else: me.visible = true; piv = body.global_position + Vector3(0, 1.5 if not bench else 0.9, 0) + Vector3(0.35, 0, 0).rotated(Vector3.UP, yaw); dist *= 1.5 if cam_mode == 1 else (0.62 if cam_mode == 2 else 1.0); dist *= 0.72 if home else 1.0
	cam_dist = lerpf(cam_dist, dist, clampf(dt * 6.0, 0, 1)); var b := Basis.from_euler(Vector3(pitch, yaw, 0)); var to := piv + b.z * cam_dist; var q := PhysicsRayQueryParameters3D.create(piv, to, 1); var h := get_world_3d().direct_space_state.intersect_ray(q)
	# walls push the camera in gently and thin poles never make it jump
	var free := 1.0 if h.is_empty() else clampf((h.position - piv).length() / cam_dist * 0.94, 0.12, 1.0); block_k = lerpf(block_k, free, 1.0 - exp(-dt * (16.0 if free < block_k else 2.6))); to = piv + b.z * cam_dist * block_k
	to.y = maxf(to.y, floor_y(to) + 0.25); cam.global_position = to; cam.global_basis = b; cam.fov = lerpf(cam.fov, fov, clampf(dt * 4.0, 0, 1))
func ambience() -> void:
	var p := cam.global_position; var sea := 0.0; var gr := 0.0
	for r in [12.0, 45.0, 110.0]:
		for a in 6: var s := City.surface(p.x + cos(a * TAU / 6) * r, p.z + sin(a * TAU / 6) * r); sea += 0.055 * (45.0 / (r + 20.0)) * float(s == 0); gr += 0.04 * float(s == 4)
	Sfx.level("sea", clampf(sea, 0.0, 0.5)); Sfx.level("city", 0.10 + 0.08 * (1.0 - sky.night)); Sfx.level("birds", clampf(0.04 + gr, 0.0, 0.3) * (1.0 - sky.night) * (1.0 - sky.rain)); Sfx.level("night", 0.12 * sky.night * (1.0 - sky.rain)); Sfx.level("rain", sky.rain * 0.55)
var _sv := 0.0
func travel_stats(dt: float) -> void:
	if home: return
	if in_car:
		var d := absf(car.speed) * dt; Profile.bump("dist", d); Profile.daily("drive", d)
		if car.bumps != smooth_b: smooth_b = car.bumps; smooth_d = 0.0
		smooth_d += d; if smooth_d > float(Profile.d.stats.get("smooth", 0.0)): Profile.d.stats["smooth"] = smooth_d
	var p := player_pos(); var ar := City.area_name(p); if ar != area: area = ar; ui.area_card(ar)
	if ar == "Galle Face" and sky.hour > 17.7 and sky.hour < 18.3: Profile.daily("sunset")
	_sv += dt; if _sv > 12.0: _sv = 0.0; Profile.d.hour = sky.hour; Profile.check(); Profile.save()

# ---------- shared sessions ----------
func apply_world(w: Dictionary) -> void:
	if not playing: return
	var h := float(w.get("hour", 8.0)); if absf(wrapf(h - sky.hour, -12.0, 12.0)) > 0.06: sky.hour = fposmod(h, 24.0)
	sky.rain_goal = clampf(float(w.get("rain", 0.0)), 0.0, 1.0); sky.cover_goal = clampf(float(w.get("cover", 0.4)), 0.0, 1.0)
func network(dt: float) -> void:
	if not Net.on: return
	net_t -= dt; world_t -= dt; Net.ptt = pressed("talk")
	if net_t <= 0.0:
		net_t = 0.05; var p := player_pos(); var c := car.global_position; var em := ["", "wave", "ayubowan", "dance"].find(me.emote) if me.emote_t > 0.0 else (4 if me.clip != "" else 0)
		Net.send_state(PackedFloat32Array([p.x, p.z, car.rotation.y if in_car else body.rotation.y, me.speed, 1.0 if in_car else (2.0 if bench else 0.0), c.x, c.z, car.rotation.y, car.speed, car.steer, (1.0 if car.lights else 0.0) + (2.0 if car.horn else 0.0) + (4.0 if car.brake > 0.1 else 0.0), em]))
	if Net.hosting and world_t <= 0.0: world_t = 2.0; Net.push_world({"hour": sky.hour, "rain": sky.rain_goal, "cover": sky.cover_goal, "event": {}})
	for id in remotes: move_remote(id, dt)
func sync_remotes() -> void:
	for id in remotes.keys(): if not Net.players.has(id) or not playing: remotes[id].root.queue_free(); remotes.erase(id)
	if not playing or not Net.on: return
	for id in Net.players:
		if id == Net.my_id(): continue
		var i: Dictionary = Net.players[id]; var sig := JSON.stringify([i.look, i.veh, i.spec])
		if remotes.has(id): if remotes[id].sig == sig: continue
		if remotes.has(id): remotes[id].root.queue_free()
		var root := Node3D.new(); add_child(root); var p := Person.new(); var lk := Profile.look(); lk.merge(i.look, true); p.look = Profile.resolve(lk); root.add_child(p); var v := Vehicle.new().setup(i.veh, i.spec); v.remote = true; root.add_child(v); v.global_position.y = -50.0
		var t := Label3D.new(); t.text = i.name; t.font = Ui.F_BOLD; t.font_size = 44; t.pixel_size = 0.0045; t.outline_size = 12; t.outline_modulate = Color(0, 0.05, 0.15, 0.8); t.billboard = BaseMaterial3D.BILLBOARD_ENABLED; t.no_depth_test = true; t.fixed_size = false; root.add_child(t); remotes[id] = {"root": root, "p": p, "car": v, "tag": t, "inside": false, "sig": sig, "em": 0}
func move_remote(id: int, dt: float) -> void:
	var s := Net.sample(id); var r: Dictionary = remotes[id]
	if s.is_empty(): r.root.visible = false; return
	r.root.visible = true; var v: Vehicle = r.car; var p: Person = r.p; var inside := int(s[4]) == 1; v.global_position = Vector3(s[5], 0, s[6]); v.rotation.y = s[7]; v.speed = s[8]; v.steer = s[9]; var fl := int(s[10]); v.lights = fl & 1; v.horn = (fl & 2) != 0; v.brake = 1.0 if fl & 4 else 0.0
	if inside != r.inside:
		r.inside = inside
		if inside: p.reparent(v.body, false); p.position = v.seat_pos(); p.rotation = Vector3.ZERO; v.board(p); create_tween().tween_property(p, "sit", 1.0, 0.5)
		else: v.driver = null; p.reparent(r.root, false); create_tween().tween_property(p, "sit", 0.0, 0.5)
	if not inside: p.global_position = Vector3(s[0], City.height(s[0], s[1]) + (0.5 if int(s[4]) == 2 else 0.0), s[1]); p.rotation = Vector3(0, s[2], 0); p.speed = s[3]; p.sit = move_toward(p.sit, 1.0 if int(s[4]) == 2 else 0.0, dt * 2.0)
	if int(s[11]) != r.em:
		r.em = int(s[11])
		if r.em == 4: p.jump(p.speed > 1.9)
		elif r.em > 0: p.play_emote(["", "wave", "ayubowan", "dance"][clampi(r.em, 0, 3)], 3.0)
	r.tag.global_position = Vector3(s[0], (float(v.info.size[1]) + 0.7) if inside else 2.15, s[1]); r.tag.modulate = Color("00e5ff") if Net.is_talking(id) else Color.WHITE; p.talk = 1.0 if Net.is_talking(id) else 0.0
func go_event(e: Dictionary) -> void:
	if not playing or String(e.get("kind", "")) != "race": return
	for t in Activities.TRIALS:
		if t[0] == e.get("id", ""):
			if not acts.cur.is_empty(): acts.cancel()
			Net.results.clear(); ui.close_all(); ui.fade(func():
				if bench: bench = false; me.sit = 0.0; body.process_mode = Node.PROCESS_MODE_INHERIT
				var ids := Net.players.keys(); ids.sort(); var k := maxi(0, ids.find(Net.my_id())); var l := Roads.lane(City.ll(t[3][0][0], t[3][0][1]), 9.0); var b := Vector3(sin(l[1]), 0, cos(l[1])); place_car(l[0] + b * (k / 2) * 9.0 + Vector3(b.z, 0, -b.x) * (3.2 if k % 2 else 0.0), l[1])
				if not in_car: sit_in()
				smooth_yaw = l[1]; yaw = l[1]; acts.race("Group cruise: " + t[1], t[3], t[4], t[0], true); acts.cur.t = -6.0; acts.cur.par = 9999.0; hold = true)
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST or w == NOTIFICATION_APPLICATION_PAUSED: if playing: Profile.d.hour = sky.hour; Profile.save()
	if w == NOTIFICATION_WM_GO_BACK_REQUEST and playing: ui.toggle_menu()
