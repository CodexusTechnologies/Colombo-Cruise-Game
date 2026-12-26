extends "res://tests/screenshots.gd"
## People and vehicles in the street, close to the camera.
func s_close() -> void:
	if not m.playing: m.start_game()
	m.ui.hud.visible = false; at(6.9120, 79.8500, 9.3); m.sky.update(0.0); m.set_process(false); m.traffic.set_process(false); var l := Roads.lane(m.car.global_position, 6.0); var b := Basis(Vector3.UP, l[1]); m.body.visible = false; m.car.visible = false
	var ids := ["punchi_tuk", "kaputa", "monsoon", "yala"]
	for i in 4:
		var v := Vehicle.new().setup(ids[i], {"paint": ["c8102e", "2f6fd0", "f2a900", "f4f4f0"][i]}); v.remote = true; add_child(v); v.global_position = l[0] + b * Vector3([0.0, 0.2, 3.4, 3.8][i], 0, [-7.0, -14.5, -8.5, -15.0][i]); v.rotation.y = l[1] + (PI if i < 2 else 0.0) + [0.35, 0.1, 0.0, 0.0][i]; var p := Person.new(); m.traffic.rng.seed = i + 40; p.look.merge(m.traffic.random_look(), true); p.look.hat = "helmet" if i == 2 else ""; v.body.add_child(p); p.position = v.seat_pos(); p.sit = 1.0; v.board(p); v.speed = 6.0 if i == 2 else 0.0
	for i in 3: var p := Person.new(); m.traffic.rng.seed = i * 7 + 3; p.look.merge(m.traffic.random_look(), true); add_child(p); p.global_position = l[0] + b * Vector3(-3.6 - i * 0.7, 0.13, -4.4 - i * 1.6); p.rotation.y = l[1] + PI + 0.2; p.speed = [1.4, 0.0, 1.4][i]
	m.cam.fov = 48; m.cam.look_at_from_position(l[0] + b * Vector3(-0.9, 1.6, 0.6), l[0] + b * Vector3(-0.6, 1.0, -8)); await shot("close", 30); m.cam.fov = 30; m.cam.look_at_from_position(l[0] + b * Vector3(-2.6, 1.65, -1.2), l[0] + b * Vector3(-4.1, 1.35, -5.0)); await shot("face", 8)
	m.sky.rain = 0.9; m.sky.rain_goal = 0.9; m.sky.cover = 0.95; m.cam.fov = 55; m.cam.look_at_from_position(l[0] + b * Vector3(-0.9, 1.6, 0.6), l[0] + b * Vector3(-0.6, 1.0, -8)); for i in 40: m.sky.update(0.033); await get_tree().process_frame
	await shot("rainy", 1)
func s_load() -> void:   ## the picture behind the loading bar
	m.ui.visible = false; m.sky.rain = 0; m.sky.rain_goal = 0; m.sky.cover = 0.45; m.traffic.set_process(false); m.traffic.clear(); m.body.visible = false; m.car.visible = false; m.set_process(false); m.sky.hour = 17.35; m.sky.update(0.0); m.city.set_night(m.sky.night, 0.8)
	m.hero_path = m.film_road(Main_xz(City.ll(6.9128, 79.8477))); var v := Vehicle.new().setup("comet", {"paint": "c8102e", "finish": 0, "rim": "151619"}); v.remote = true; add_child(v); var a: Array = m.along(80.0); v.global_position = a[0]; v.rotation.y = a[1]; v.lights = true; var h := Basis(Vector3.UP, a[1]); m.city.focus = a[0]; m.city.stream(true); m.cam.fov = 46; m.cam.look_at_from_position(a[0] + h * Vector3(3.3, 0.95, -6.6), a[0] + h * Vector3(1.2, 1.35, 0)); await shot("load", 24); m.ui.visible = true
func Main_xz(v: Vector3) -> Vector2: return Vector2(v.x, v.z)

func s_shop3() -> void:
	Profile.d.money = 64250; Profile.d.xp = 9000; Profile.d.rep = {"flaventia": 190, "ewowe": 75, "xivix": 70, "clothing_center": 20, "agro": 330}; m.traffic.set_process(false); m.set_process(false)
	for q in [["menu_map", "menu_map"], ["menu_journal", "menu_journal"], ["menu_careers", "careers"], ["shop_ewowe", "shop_ewowe"], ["shop_vehicle_center", "shop_vehicle_center"], ["shop_property_center", "shop_property_center"], ["shop_clothing_center", "shop_clothing_center"], ["shop_customization_center", "shop_customization_center"], ["menu_multi", "menu_multi"]]: m.ui.open(q[0]); await shot(q[1], 5)
	m.ui.biz = "flaventia"; m.ui.open("menu_careers"); await shot("jobs", 5); m.ui.close_all()
	m.ui.open("phone"); await shot("phone", 6); Phone.ring = {}; m.ui.phone.go("talk", ["ewowe", "offer"]); await shot("phone_call", 6); m.ui.close_all()
	for k in [["route", "xivix", "task_robot"], ["style", "clothing_center", "task_style"], ["network", "codexus", "task_network"]]: m.ui.play(k[0], 2, k[1], func(_s): pass); await shot(k[2], 6)
	m.ui.close_all()

func s_tasks() -> void:
	Config.data.quality = 0; for k in [["style", "clothing_center", "task_style"], ["network", "codexus", "task_network"]]: m.ui.play(k[0], 2, k[1], func(_s): pass); await shot(k[2], 4)
	m.ui.close_all()
func s_places() -> void:   ## landmarks where they stand in the city
	if not m.playing: m.start_game()
	m.set_process(false); m.traffic.set_process(false)
	for q in ([["murugan_kovil", Vector3(-7, 3, 34), 9, 9.3], ["bamba_kovil", Vector3(-7, 3, 36), 8, 9.3], ["seema_malaka", Vector3(-6, 5, 48), 3, 9.3]] if OS.get_cmdline_user_args().has("b") else [["scots_kirk", Vector3(6, 4, 44), 9, 9.3], ["christ_church", Vector3(-20, 4, 48), 9, 9.3], ["sambodhi_chaithya", Vector3(-30, 6, 62), 22, 9.3]] if OS.get_cmdline_user_args().has("c") else [["dewatagaha", Vector3(-10, 4, 36), 8, 9.3], ["park_buddha", Vector3(-6, 3, 24), 4, 9.3], ["captains_kovil", Vector3(-9, 3, 36), 9, 9.3], ["murugan_kovil", Vector3(-7, 3, 34), 9, 9.3], ["bamba_kovil", Vector3(-7, 3, 36), 8, 9.3], ["red_mosque", Vector3(-10, 3, 36), 12, 9.3], ["seema_malaka", Vector3(-26, 9, 52), 3, 9.3], ["gangaramaya", Vector3(16, 8, 44), 5, 9.3], ["christ_church", Vector3(-20, 4, 48), 9, 9.3], ["scots_kirk", Vector3(6, 4, 44), 9, 9.3], ["sambodhi_chaithya", Vector3(-30, 6, 62), 22, 9.3], ["nelum_pokuna", Vector3(-46, 7, 78), 9, 9.2]]): m.sky.rain = 0.0; m.sky.rain_goal = 0.0; m.sky.cover = 0.4; var l: Dictionary = Activities.landmark(q[0]); await view(q[0], q[0], (q[1] as Vector3).rotated(Vector3.UP, deg_to_rad(l.rot)), q[2], 15.4 if sin(deg_to_rad(l.rot)) < -0.3 else 9.3, 62)

func s_go() -> void:
	if not m.playing: m.start_game()

func near(n: String, id: String, eye: Vector3, at_: Vector3, fov: float, hour: float) -> void:   ## a close look, measured from the middle of the landmark
	await view("_", id, Vector3(0, 40, 90), 8, hour, fov); var l: Dictionary = Activities.landmark(id); var b := Basis(Vector3.UP, deg_to_rad(l.rot)); var o := Vector3(l.x, 0.1, l.z); m.cam.look_at_from_position(o + b * eye, o + b * at_); m.city.focus = o + b * eye; await shot(n, 10)

func s_holy() -> void:   ## statues and carvings from close by
	if not m.playing: m.start_game()
	m.sky.rain = 0.0; m.sky.rain_goal = 0.0; m.sky.cover = 0.35
	if OS.get_cmdline_user_args().has("samadhi"):
		await near("h_buddha", "park_buddha", Vector3(1.5, 2.6, 21), Vector3(0, 4.6, -3), 42, 9.6)
		await near("h_buddha2", "park_buddha", Vector3(-3.0, 6.0, 5.5), Vector3(0, 6.3, -3), 50, 9.6)
		await near("h_pool", "park_buddha", Vector3(0, 2.4, -101), Vector3(0, 7, 0), 46, 15.6)
		return
	if not OS.get_cmdline_user_args().has("late"): await near("h_buddha", "park_buddha", Vector3(1.5, 2.6, 21), Vector3(0, 4.6, -3), 42, 9.6)
	if not OS.get_cmdline_user_args().has("late"): await near("h_kovil", "murugan_kovil", Vector3(-3, 2.2, 25), Vector3(0, 6.6, 8), 62, 15.6)
	await near("h_kailasa", "captains_kovil", Vector3(-3, 9, 28), Vector3(0, 10.5, 4), 50, 9.6)
	await near("h_lake", "seema_malaka", Vector3(5, 5.0, 26), Vector3(-6, 3, 4), 60, 9.0)
	await near("h_images", "gangaramaya", Vector3(1.5, 6.6, 1.5), Vector3(-9, 3.4, -13), 60, 9.6)
	await near("h_temple", "gangaramaya", Vector3(4, 3.2, 27), Vector3(-6, 6, 5), 66, 9.6)

func s_doc() -> void:   ## stores and the map for the guide
	if not m.playing: m.start_game()
	m.ui.open("menu_map"); await shot("menu_map", 8); m.ui.close_all(); m.set_process(false); m.traffic.set_process(false); m.ui.hud.visible = false; m.body.visible = false; m.car.visible = false
	await store("st_wear", "clothing_center", Vector3(-15, 3.2, 27), Vector3(0, 4.6, 8), 16.6); await store("st_cars_night", "vehicle_center", Vector3(16, 2.6, 27), Vector3(0, 4.6, 8), 19.6); await free_cam("halt", halt(20), Vector3(-6.5, 1.9, 6.0), Vector3(1.0, 1.4, 0), 9.5)

func s_galle() -> void:   ## the hotel, the pier, the flag and the help page
	if not m.playing: m.start_game()
	m.sky.rain = 0.0; m.sky.rain_goal = 0.0; m.sky.cover = 0.35
	await near("g_hotel", "galle_face_hotel", Vector3(-14, 3.2, 82), Vector3(0, 7, 0), 58, 9.2); await near("g_sea", "galle_face_hotel", Vector3(110, 26, 70), Vector3(0, 4, 0), 52, 15.4)
	await near("g_pier", "galle_face_pier", Vector3(-26, 9, -66), Vector3(3, 6, 0), 62, 16.6); await near("g_deck", "galle_face_pier", Vector3(0, 2.9, 27), Vector3(4, 5, -40), 62, 15.0); await near("g_flag", "galle_face_pier", Vector3(20, 22, -62), Vector3(27, 29, -42), 30, 9.0)
	m.set_process(true); m.ui.hud.visible = true; m.ui.open("menu_help"); await shot("g_help", 8); m.ui.open("menu_map"); await shot("menu_map", 8); m.ui.close_all()

func s_calls() -> void:
	if not m.playing: m.start_game()
	m.ui.open("phone"); m.ui.phone.go("calls"); await shot("phone_list", 6); m.ui.phone.go("talk", ["ewowe", "offer"]); await shot("phone_call", 6); m.ui.close_all()
