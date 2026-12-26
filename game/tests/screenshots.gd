extends Node
## Plays the real game and saves the pictures used in the README. Not shipped.
var m
func shot(n: String, wait := 14) -> void:
	RenderingServer.render_loop_enabled = false; for i in maxi(0, wait - 6): await get_tree().process_frame
	RenderingServer.render_loop_enabled = true; for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/p_%s.png" % n); RenderingServer.render_loop_enabled = false; print("shot ", n, " fps_ms ", int(1000.0 * get_process_delta_time()))
func veh(id: String, paint := "c8102e") -> void: Profile.d.vehicles[id] = {"paint": paint, "finish": 0, "rim": "9ea3aa"}; Profile.d.current = id
func at(lat: float, lon: float, h: float) -> void: m.sky.hour = h; m.sky.paused = true; m.traffic.clear(); m.spawn_at(City.ll(lat, lon)); m.city.focus = m.body.position; m.city.stream(true)
func cars(n: int, p := 6) -> void:
	for i in n: m.traffic.spawn_car(true)
	for i in p: m.traffic.spawn_person(true)
func _ready() -> void:
	RenderingServer.render_loop_enabled = false; Profile.file = "user://dev_profile.json"; Profile.d = Profile.fresh(); Profile.roll_daily(); Profile.d.first = false; m = load("res://scenes/main.tscn").instantiate(); add_child(m)
	while not m.acts or m.ui.load_c and is_instance_valid(m.ui.load_c) and m.ui.load_c.modulate.a > 0.02: await get_tree().process_frame
	var a := OS.get_cmdline_user_args(); m.city.stream(true)
	for q in a.slice(1): await call("s_" + q)
	get_tree().quit()
func s_title() -> void: await shot("title", 25)
func s_welcome() -> void: m.ui.open("welcome"); await shot("welcome", 20); m.ui.close_all()
func s_start() -> void: m.start_game(); m.city.focus = m.body.position; m.city.stream(true); m.sky.hour = 17.2; await shot("start", 20)
func s_car() -> void: m.sit_in(); m.smooth_yaw = m.car.rotation.y; m.yaw = m.car.rotation.y; await shot("car", 20)
func s_menus() -> void:
	for t in ["map", "journal", "garage", "look", "multi", "settings"]: m.ui.open("menu_" + t); await shot("menu_" + t, 12)
	m.ui.close_all()
func s_shops() -> void:
	Profile.d.xp = 30000; Profile.d.money = 250000
	for t in ["vehicle_center", "property_center", "clothing_center", "customization_center"]: m.ui.open("shop_" + t); await shot("shop_" + t, 14)
	m.ui.close_all()
func s_dbg() -> void:
	m.ui.open("menu_look"); await shot("dbg", 10)
	for p in get_tree().root.find_children("*", "SubViewportContainer", true, false): print(p.size, p.vp.size, " cam ", p.cam.global_position, p.cam.is_current(), " item ", p.item, p.item.global_position, " vis ", p.is_visible_in_tree()); p.vp.get_texture().get_image().save_png("/tmp/dbg_vp.png")
	m.ui.close_all()
func s_showroom() -> void:
	at(6.9046, 79.8666, 15.5); m.ui.hud.visible = false; m.set_process(false); m.car.visible = false; m.body.visible = false; m.traffic.clear(); m.traffic.set_process(false); var c0: Vector3 = Vector3(1280, 0.1, 1420); var ids := Catalog.VEHICLES.keys(); var cols := ["c8102e", "00b8d4", "f2a900", "2f6fd0", "0e5e4a", "f4f4f0", "c8102e", "9aa3ab", "00b8d4", "0e5e4a", "f4f4f0", "0b0c0f", "0a2a6b", "f2a900", "c8102e", "f4f4f0"]
	for i in 16:
		var v := Vehicle.new().setup(ids[i], {"paint": cols[i]}); v.remote = true; add_child(v); v.global_position = c0 + Vector3((i % 4 - 1.5) * 5.4, 0, (i / 4) * -7.0); v.rotation.y = PI + 0.5
		if i > 13: v.global_position = c0 + Vector3((i - 14.5) * 9.0, 0, -31)
	m.cam.fov = 42; m.cam.look_at_from_position(c0 + Vector3(-9, 5.5, 15), c0 + Vector3(0, 0.3, -8)); await shot("showroom", 25)
	m.cam.look_at_from_position(c0 + Vector3(-9, 1.7, 5.5), c0 + Vector3(-4, 0.8, 0)); await shot("showroom2", 8); m.cam.look_at_from_position(c0 + Vector3(3, 1.7, -9), c0 + Vector3(1.5, 0.7, -14)); await shot("showroom3", 8); m.cam.look_at_from_position(c0 + Vector3(4, 1.6, -16), c0 + Vector3(2, 0.7, -21)); await shot("showroom4", 8)
func s_look() -> void: m.ui.open("shop_clothing_center"); await shot("look", 12); m.ui.close_all()
func s_scenes() -> void:
	m.ui.hud.visible = false
	veh("punchi_tuk", "2f6fd0"); at(6.9372, 79.8500, 9.4); cars(10, 14); m.sit_in(); m.smooth_yaw = m.car.rotation.y; m.yaw = m.car.rotation.y + 0.5; m.look_t = 0; m.pitch = -0.12; for i in 25: m.look_t = 0; await get_tree().process_frame
	await shot("pettah", 6)
	veh("comet", "f2a900"); m.leave_now(); at(6.9040, 79.8497, 17.75); cars(6, 6); m.sit_in(); m.yaw = m.car.rotation.y + 0.55; m.pitch = -0.08; for i in 25: m.look_t = 0; await get_tree().process_frame
	await shot("marine", 6)
	veh("royale", "0b0c0f"); m.leave_now(); at(6.9200, 79.8468, 20.6); cars(12, 6); m.sit_in(); m.car.lights = true; m.yaw = m.car.rotation.y + 0.3; m.pitch = -0.08; for i in 25: m.look_t = 0; await get_tree().process_frame
	await shot("night", 6)
	m.sky.rain = 0.9; m.sky.rain_goal = 0.9; for i in 25: m.look_t = 0; await get_tree().process_frame
	await shot("rain", 40); m.sky.rain = 0; m.sky.rain_goal = 0
func s_people() -> void:
	m.ui.hud.visible = false; at(6.9366, 79.8527, 9.6); m.sky.update(0.0); m.city.set_night(0.0, 0.8); m.body.visible = false; m.set_process(false); m.traffic.set_process(false); var l := Roads.lane(m.car.global_position, 6.0); var f := Vector3(-sin(l[1]), 0, -cos(l[1])); var r := Vector3(-f.z, 0, f.x); m.car.visible = false
	for i in 6:
		var p := Person.new(); m.traffic.rng.seed = i * 7 + 3; p.look.merge(m.traffic.random_look(), true); add_child(p); p.global_position = l[0] + f * (6.0 + (i % 3) * 1.1) + r * (i * 0.9 - 1.6); p.rotation.y = l[1] + PI + (i - 2.5) * 0.15; p.speed = [1.4, 0.0, 1.4, 0.0, 1.3, 1.5][i]; p.phase = i * 0.21; if i == 1: p.play_emote("ayubowan", 100); if i == 3: p.play_emote("wave", 100)
	m.cam.fov = 40; m.cam.look_at_from_position(l[0] + Vector3(0, 1.55, 0) + r * 0.5, l[0] + f * 8.0 + Vector3(0, 1.2, 0) + r * 0.6); await shot("people", 8); m.cam.fov = 60; m.cam.look_at_from_position(l[0] + Vector3(0, 2.2, 0) - f * 25.0, l[0] - f * 55.0 + Vector3(0, 4.0, 0)); await shot("shops", 10)
	m.set_process(true); m.traffic.set_process(true); m.body.visible = true; m.car.visible = true
func s_ntest() -> void:
	m.ui.hud.visible = false; veh("royale", "0b0c0f"); at(6.9200, 79.8468, 20.6); m.sit_in(); m.car.lights = true; m.yaw = m.car.rotation.y + 0.3; m.pitch = -0.08; for i in 25: m.look_t = 0; await get_tree().process_frame
	var o := func(x): return
	m.sky.env.ssr_enabled = false; m.look_t = 0; await shot("n1", 3); m.car.lights = false; m.look_t = 0; await shot("n2", 3); for l in m.city.lamp_nodes: l.light_specular = 0.0
	m.look_t = 0; await shot("n3", 3); m.sky.moon.light_energy = 0; m.sky.moon.light_specular = 0; m.set_process(false); m.sky.moon.visible = false; await shot("n4", 3)
func view(n: String, id: String, off: Vector3, up: float, h: float, fov := 60.0) -> void:
	var l: Dictionary = Activities.landmark(id); m.set_process(false); m.traffic.set_process(false); m.body.visible = false; m.car.visible = false; m.ui.hud.visible = false; m.sky.hour = h; m.sky.paused = true; m.sky.update(0.0); m.city.set_night(m.sky.night, 0.88); m.cam.fov = fov; var c := Vector3(l.x, 0, l.z) + off; m.cam.look_at_from_position(c, Vector3(l.x, up, l.z)); m.city.focus = c; m.city.stream(true); await shot(n, 14)
func s_land() -> void:
	await view("lotus", "lotus_tower", Vector3(-330, 45, 150), 150, 18.25, 66); await view("town_hall", "town_hall", Vector3(35, 7, 112), 20, 9.0, 56); await view("independence", "independence_hall", Vector3(-58, 9, 34), 8, 16.9, 50); await view("mosque", "red_mosque", Vector3(12, 4, 46), 12, 9.5, 58); await view("parliament", "old_parliament", Vector3(-62, 12, 40), 10, 16.6, 60); await view("skyline", "one_galle_face", Vector3(-560, 60, 420), 60, 17.6, 58); await view("lake", "seema_malaka", Vector3(-75, 9, -60), 4, 17.0, 60); await view("lotus_night", "lotus_tower", Vector3(-420, 30, 60), 140, 20.0, 62)
	await view("museum", "national_museum", Vector3(20, 9, -88), 8, 9.2, 55); await view("pokuna", "nelum_pokuna", Vector3(-30, 22, -85), 8, 9.0, 55)
func s_race() -> void:
	veh("tharu", "00b8d4"); m.set_process(true); at(6.9100, 79.8480, 16.6); m.body.visible = true; m.car.visible = true; m.traffic.set_process(true); m.sit_in(); m.ui.hud.visible = true; Profile.d.xp = 6000; m.ui._xp()
	for k in m.acts.marks: if k.id == "marine_breeze": m.acts.begin(k)
	m.acts.cur.t = 0.01; m.hold = false; m.smooth_yaw = m.car.rotation.y; m.yaw = m.car.rotation.y; m.car.speed = 17.0; Input.action_press("gas"); for i in 26: await get_tree().process_frame
	await shot("race", 1); Input.action_release("gas"); m.acts.cancel()
func s_retake() -> void:
	await view("town_hall", "town_hall", Vector3(35, 7, 112), 20, 9.0, 56); for i in 30: m.sky.update(0.0); await get_tree().process_frame
	await shot("town_hall", 1); await view("parliament", "old_parliament", Vector3(-62, 12, 40), 10, 16.6, 60); await view("lotus", "lotus_tower", Vector3(-330, 45, 150), 150, 18.25, 66); await view("lotus_night", "lotus_tower", Vector3(-420, 30, 60), 140, 20.0, 62); await view("mosque", "red_mosque", Vector3(12, 4, 46), 12, 9.5, 58); await s_race()
## places the camera with a store or bus halt local offset
func store(n: String, id: String, off: Vector3, aim: Vector3, h: float, fov := 55.0) -> void:
	var g: Node3D = m.city.shop_nodes[id]; await free_cam(n, g.global_transform, off, aim, h, fov)
func free_cam(n: String, t: Transform3D, off: Vector3, aim: Vector3, h: float, fov := 55.0, wait := 14) -> void:
	m.set_process(false); m.traffic.set_process(false); if m.body: m.body.visible = false; m.car.visible = false; m.ui.hud.visible = false
	m.sky.hour = h; m.sky.paused = true; m.sky.update(0.0); m.city.set_night(m.sky.night, 0.88); m.cam.fov = fov; m.cam.look_at_from_position(t * off, t * aim); m.city.focus = t * off; m.city.stream(true); m.city.grass.tick(m.city.focus, true); for i in 3: Stores.tick(m.city.shop_nodes, m.city.focus, m.city)
	if m.sky.has_method("settle"): m.sky.settle()
	await shot(n, wait)
func halt(k: int) -> Transform3D:
	var l := []; for c in City.meta.chunks.values(): if c.has("halt"): var a := City.floats(c.halt); for i in range(0, a.size(), 4): l.append(Transform3D(Basis(Vector3.UP, a[i + 2]), Vector3(a[i], 0.13, a[i + 1])))
	return l[k % l.size()]
func s_ads() -> void:
	await store("st_wear", "clothing_center", Vector3(-15, 3.2, 27), Vector3(0, 4.6, 8), 16.6); await store("st_wear_in", "clothing_center", Vector3(0, 1.9, 9.5), Vector3(-6, 1.7, -4), 16.6, 70); await store("st_cars_night", "vehicle_center", Vector3(16, 2.6, 27), Vector3(0, 4.6, 8), 19.6)
	await free_cam("halt", halt(20), Vector3(-6.5, 1.9, 6.0), Vector3(1.0, 1.4, 0), 9.5); await free_cam("halt_night", halt(20), Vector3(6.0, 1.9, 6.5), Vector3(0.0, 1.5, 0), 19.8)
	var tg := Transform3D(Basis(), City.ll(6.9262, 79.8452)); await free_cam("green", tg, Vector3(0, 1.7, 0), Vector3(40, 8, -60), 16.8, 62)
	await free_cam("street", halt(60), Vector3(3, 1.8, 5.0), Vector3(60, 9, 3), 17.2, 62)
func s_title2() -> void:
	await shot("title0", 40)
	for i in [1, 2, 3, 4, 6]: m.reel_i = i - 1; m.reel_next(); m.city.focus = m.reel_at(i); m.city.stream(true); m.reel_t = 3.0; await shot("title%d" % i, 10)
func s_brand() -> void:
	Profile.d.xp = 30000; Profile.d.money = 250000; Profile.d.goods = ["spice_1"]
	for t in ["flaventia", "ewowe", "clothing_center", "vehicle_center", "publications"]: m.ui.open("shop_" + t); await shot("shop_" + t, 14)
	m.ui.open("menu_journal"); await shot("menu_journal", 10); m.ui.close_all()
func s_near() -> void:
	await store("st_wear", "clothing_center", Vector3(-15, 3.2, 27), Vector3(0, 4.6, 8), 16.6); await store("st_wear_in", "clothing_center", Vector3(3, 1.75, 6.5), Vector3(-9, 1.5, 1), 16.6, 62); await store("st_cars_night", "vehicle_center", Vector3(16, 2.6, 27), Vector3(0, 4.6, 8), 19.6); await store("st_juice", "flaventia", Vector3(7, 1.7, 1), Vector3(16, 1.5, -2), 10.0, 60); await store("st_books", "publications", Vector3(-2, 1.8, 7), Vector3(9, 1.3, -4), 10.0, 62)
	await free_cam("halt", halt(20), Vector3(-6.5, 1.9, 6.0), Vector3(1.0, 1.4, 0), 9.5)
	var l: Dictionary = Activities.landmark("town_hall"); await free_cam("park", Transform3D(Basis(), Vector3(l.x, 0, l.z + 150)), Vector3(0, 1.5, 0), Vector3(-10, 9, -100), 16.4, 58)

func s_ui2() -> void:
	Profile.d.money = 48250; Profile.d.xp = 9000; Profile.d.rep = {"flaventia": 190, "ewowe": 75, "xivix": 20}; Profile.d.texts = [["flaventia", "Two more orders came in. Can you help?"]]
	m.ui.open("menu_careers"); await shot("u_careers", 5); m.ui.biz = "flaventia"; m.ui.open("menu_careers"); await shot("u_jobs", 5); m.ui.biz = ""
	m.ui.open("menu_journal"); await shot("u_journal", 5); m.ui.open("shop_ewowe"); await shot("u_ewowe", 5); m.ui.open("shop_flaventia"); await shot("u_flav", 5); m.ui.close_all()
	m.ui.open("phone"); await shot("u_phone", 5); m.ui.phone.go("calls"); await shot("u_calls", 5); m.ui.phone.go("jobs", "xivix"); await shot("u_pjobs", 5); m.ui.phone.go("talk", ["ewowe", "offer"]); await shot("u_talk", 5); m.ui.phone.go("store"); await shot("u_pstore", 5); m.ui.phone.go("weather"); await shot("u_pwea", 5); m.ui.close_all()
func s_games() -> void:
	m.traffic.clear(); Config.data.quality = 0
	for k in MiniGame.NAME: m.ui.play(k, 2, Careers.ORDER[hash(k) % Careers.ORDER.size()], func(_s): pass); await shot("g_" + k, 8)
	m.ui.close_all()
