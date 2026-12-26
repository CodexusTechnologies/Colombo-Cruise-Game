extends Node
## Automated checks. Run with: godot --headless --path game res://tests/run_tests.tscn
var ok := 0
var bad := 0
var m
func t(name: String, cond: bool) -> void:
	if cond: ok += 1
	else: bad += 1; print("FAIL  ", name)
func frames(n: int) -> void: for i in n: await get_tree().physics_frame
func _ready() -> void:
	Profile.file = "user://test_profile.json"; Profile.d = Profile.fresh(); Profile.roll_daily(); Profile.d.first = false
	economy(); m = load("res://scenes/main.tscn").instantiate(); add_child(m)
	while not m.acts or m.acts.marks.size() < 20: await get_tree().process_frame
	world(); m.start_game(); m.traffic.set_process(false); m.traffic.clear(); m.city.stream(true); await frames(5)
	if OS.get_cmdline_user_args().has("keys"): await keys_test()
	else: await play()
	print("%d passed, %d failed" % [ok, bad]); get_tree().quit(1 if bad else 0)
func economy() -> void:
	var p := Profile; p.d.done = ["home_1", "garage_5"]; t("start money", p.d.money == p.START); t("no duplicate vehicle", p.buy("vehicle", "mynah") != ""); t("level lock", p.buy("vehicle", "comet").begins_with("Unlocks")); t("unknown item", p.buy("vehicle", "nothing") != "" and p.buy("nothing", "x") != "")
	p.d.xp = 999999; t("too expensive", p.buy("vehicle", "comet").begins_with("You need")); t("money untouched", p.d.money == p.START); p.d.money = 8000; t("exact price works", p.buy("home", "pettah_room") == "" and p.d.money == 0); t("second home purchase refused", p.buy("home", "pettah_room") != "" and p.d.homes.count("pettah_room") == 1); t("never negative", p.buy("cloth", "cap") != "" and p.d.money >= 0)
	p.d.money = 100000; t("buy tuk", p.buy("vehicle", "punchi_tuk") == "" and p.d.money == 94000); t("restyle price", p.style_price("mynah", {"paint": "0b0c0f", "finish": 2, "rim": "b08a3e"}) == 3500); t("restyle", p.restyle("mynah", {"paint": "0b0c0f", "finish": 2, "rim": "b08a3e"}) == "" and p.d.money == 90500); t("restyle same refused", p.restyle("mynah", {"paint": "0b0c0f", "finish": 2, "rim": "b08a3e"}) != ""); t("restyle not owned", p.restyle("comet", {"paint": "0b0c0f", "finish": 0, "rim": "9ea3aa"}) != "")
	t("negative earnings refused", p.earn(-50, 0) == 0); var b: int = p.d.money; t("home bonus", p.earn(1000, 0) == 1020 and p.d.money == b + 1020); p.save(); var keep: Dictionary = p.d.duplicate(true); p.load_save(); t("save and load", int(p.d.money) == int(keep.money) and p.d.vehicles.size() == 2 and p.d.homes.size() == 1); t("levels rise", Catalog.level_for(0) == 1 and Catalog.level_for(Catalog.xp_for(10)) == 10)
	for k in Catalog.VEHICLES: t("model " + k, ResourceLoader.exists("res://assets/models/vehicles/%s.glb" % k) and Vehicle.meta().has(k))
	p.d.money = 5000; p.d.xp = 40000; p.d.current = "mynah"; p.d.home = ""
	var e := Net.enc(0.5); t("voice codec", absf(Net.dec(e) - 0.5) < 0.03 and absf(Net.dec(Net.enc(-0.02)) + 0.02) < 0.003); t("chat clean", Net.clean("  a\nb  ", 10) == "a b")
func brands() -> void:
	var p := Profile; p.d.goods = []; p.d.homes = []; p.d.money = 50000; p.d.xp = 0; p.buff_t = 0.0
	t("goods level lock", p.buy_good("robot").begins_with("Unlocks")); t("goods unknown", p.buy_good("nothing") != ""); t("juice sold", p.buy_good("juice_7") == "" and p.d.money == 49880 and p.d.goods.is_empty()); t("spice kept once", p.buy_good("spice_1") == "" and p.buy_good("spice_1") != "" and p.d.goods == ["spice_1"])
	p.d.goods = ["tv"]; t("kept bonus", p.earn(1000, 0) == 1025); t("boost", p.buy_good("service") == "" and p.buff_t > 200.0 and p.earn(1000, 0) == 1145); p.buff_t = 0.0; t("boost ends", p.earn(1000, 0) == 1025); p.d.goods = []
	for k in Catalog.GOODS: var g: Dictionary = Catalog.GOODS[k]; t("goods " + k, Catalog.STORES.has(g.shop) and City.meta.shops.any(func(q): return q.id == g.shop) and (g.pic[0] != "product" or ResourceLoader.exists("res://assets/brands/product_%d.png" % g.pic[1])))
	for k in Catalog.CLOTHES:
		var w: Dictionary = Catalog.CLOTHES[k].get("wear", {}); for q in ["f", "b"]: if w.has(q): t("artwork " + k, ResourceLoader.exists("res://assets/brands/wear_%s.png" % w[q]))
	t("twelve family stores", City.meta.shops.size() == 12 and City.meta.shops.all(func(q): return Stores.B.has(q.id) and ResourceLoader.exists("res://assets/brands/logo_%s.png" % Stores.brand(q.id)[1])))
	for v in Catalog.VEHICLES.values(): t("savion " + v.name, v.name.begins_with("Savion "))
	var h := 0; for c in City.meta.chunks.values(): if c.has("halt"): h += int(c.halt[1]) / 4
	t("bus halts with panels", h > 150)
func world() -> void:
	brands()
	for l in City.meta.landmarks: var g := City.ll(l.lat, l.lon); t("landmark place " + l.id, Vector2(g.x - l.x, g.z - l.z).length() < 1.0)
	t("sea in the west", City.surface(-2600, 1500) == 0); var a: Dictionary = Activities.landmark("lotus_tower"); var r := Roads.route(Vector2(-1000, -600), Vector2(a.x, a.z)); t("route exists", r.size() > 5 and Roads.length(r) > 1000.0 and Roads.length(r) < 6000.0)
	for k in m.acts.marks: t("mark on land " + k.id, City.surface(k.pos.x, k.pos.z) > 0)
	var on := 0; for l in City.meta.landmarks: if Roads.nearest(Vector2(l.x, l.z)).d < 230.0: on += 1
	t("landmarks reachable by road", on == City.meta.landmarks.size())
func press(a: String, v: bool) -> void:
	if v: Input.action_press(a)
	else: Input.action_release(a)
func auto_drive(target: Vector3, secs: float) -> bool:   ## follows the route like a careful player
	var T := 0.0; var pts: PackedVector2Array = Roads.route(m.xz(m.car.global_position), m.xz(target)); var i := 1
	while T < secs and not m.acts.cur.is_empty():
		var p: Vector2 = m.xz(m.car.global_position); while i < pts.size() - 1 and p.distance_to(pts[i]) < 9.0 + m.car.speed * 0.35: i += 1
		var to := pts[i] - p; var err := wrapf(atan2(-to.x, -to.y) - m.car.rotation.y, -PI, PI); m.touch_move = Vector2(clampf(-err * 1.8, -1, 1), 0.0) + Vector2(0.0001, 0); var end := p.distance_to(m.xz(target)); var want: float = clampf(18.0 * (1.0 - absf(err)), 3.5, 18.0); want = minf(want, 1.5 + end * 0.28)
		press("gas", m.car.speed < want and end > 3.5); press("rev", m.car.speed > want + 1.5 or end <= 3.5 and m.car.speed > 0.4); T += 1.0 / 60.0; await get_tree().physics_frame
		if end < 4.5 and m.car.speed < 0.5: break
	press("gas", false); press("rev", false); m.touch_move = Vector2.ZERO; return true
func play() -> void:
	Engine.time_scale = 1.0
	t("on foot at start", not m.in_car and m.car != null); var p0: Vector3 = m.body.global_position; press("up", true); await frames(60); press("up", false); t("walking moves the player", m.body.global_position.distance_to(p0) > 0.8)
	m.body.global_position = m.car.exit_pos(); m.get_in(); while m.busy: await get_tree().process_frame
	t("got in", m.in_car and m.car.driver == m.me and m.me.sit == 1.0); var c0: Vector3 = m.car.global_position; press("gas", true); await frames(180); press("gas", false); t("car accelerates", m.car.speed > 6.0 and m.car.global_position.distance_to(c0) > 8.0); press("brake", true); await frames(150); press("brake", false); t("car stops", absf(m.car.speed) < 1.0); press("brake", true); await frames(4); t("brake light on", m.car.brake_on); press("brake", false); press("gas", true); await frames(40); t("brake light off", not m.car.brake_on); press("gas", false); m.car.speed = 0.0
	m.get_out(); while m.busy: await get_tree().process_frame
	t("got out", not m.in_car and m.me.get_parent() == m.body); m.sit_in()
	for id in ["trial", "tour", "park"]:
		for k in m.acts.marks: if k.kind == id: t("starts " + id, m.acts.begin(k) == "" and not m.acts.cur.is_empty()); break
		await frames(3); t("only one activity", m.acts.begin(m.acts.marks[0]) != ""); m.acts.cancel(); m.hold = false; t("cancel " + id, m.acts.cur.is_empty())
	# finish a real time challenge
	for k in m.acts.marks: if k.id == "galle_sprint": m.spawn_at(k.pos); m.sit_in(); m.city.focus = m.car.global_position; m.city.stream(true); m.acts.begin(k)
	var money: int = Profile.d.money; var cp: Vector2 = m.acts.cur.cp[-1]; await auto_drive(Vector3(cp.x, 0, cp.y), 220.0); t("time challenge finished and paid", Profile.d.money > money and Profile.stat("trials") == 1.0); m.acts.cancel()
	# parking
	for k in m.acts.marks: if k.id == "park_museum": m.spawn_at(k.pos); m.sit_in(); m.acts.begin(k)
	money = Profile.d.money; m.car.global_position = m.acts.cur.pos; m.car.rotation.y = m.acts.cur.yaw; m.car.speed = 0.0; await frames(130); t("parking paid", Profile.stat("parks") == 1.0 and Profile.d.money > money)
	# passenger ride
	var r: String = m.acts.ride(); t("ride starts", r == ""); 
	if r == "":
		money = Profile.d.money; m.car.global_position = m.acts.cur.pos; m.car.speed = 0; await frames(5); for _i in 900: if m.acts.cur.get("stage", 1) == 0: await frames(1)
		t("picked up and seated", m.acts.cur.get("stage", 0) == 1 and is_instance_valid(m.acts.cur.who) and m.acts.cur.who.get_parent() == m.car.body and m.acts.cur.who.sit == 1.0); m.hold = false; m.car.global_position = m.acts.cur.drop; await frames(5); t("ride paid", Profile.stat("rides") == 1.0 and Profile.d.money > money)
	# discovery and photo
	Profile.d.found = []; m.leave_now(); m.body.global_position = City.ll(6.9155, 79.8632); await frames(5); t("discovery", Profile.d.found.has("town_hall")); money = Profile.d.money; var th: Dictionary = Activities.landmark("town_hall"); m.photo = true; m.set_process(false); m.cam.fov = 60; m.cam.look_at_from_position(Vector3(th.x, 1.7, th.z + 95.0), Vector3(th.x, 15, th.z)); m.acts.photo(m.cam); t("photo paid", Profile.d.money > money); m.photo = false; m.set_process(true)
	m.sky.hour = 12.0; m.sky.update(0.0); t("day", m.sky.night < 0.05 and m.sky.sun.visible); m.sky.hour = 23.0; m.sky.update(0.0); t("night", m.sky.night > 0.95 and not m.sky.sun.visible)
	for id in Catalog.VEHICLES: Profile.d.vehicles[id] = {"paint": "c8102e", "finish": 0, "rim": "9ea3aa"}; m.use_vehicle(id); m.sit_in(); press("gas", true); await frames(50); press("gas", false); t("drives " + id, m.car.id == id and m.car.speed > 1.2); m.car.speed = 0.0; m.leave_now()
	m.traffic.set_process(true); await frames(420); t("traffic appears", m.traffic.cars.size() > 4); t("people appear", m.traffic.folk.size() > 3); var mv := 0; for a in m.traffic.cars: if a.v.speed > 1.0: mv += 1
	t("traffic moves", mv >= 2); for s in ["menu_map", "menu_journal", "menu_garage", "menu_look", "menu_homes", "menu_multi", "menu_settings", "menu_help", "menu_credits", "shop_vehicle_center", "shop_property_center", "shop_clothing_center", "shop_customization_center", "shop_electronics", "shop_ewowe", "shop_flaventia", "shop_agro", "shop_publications", "shop_xivix", "shop_adlab", "home_pettah_room", "welcome"]: m.ui.open(s); await frames(2); t("screen " + s, m.ui.scr != null and m.ui.scr.get_child_count() > 1)
	m.ui.close_all()
	await careers(); await seats()
## every job of every business is started, walked through and paid
func careers() -> void:
	await homes_test()
	await keys_test()
	t("eleven careers", Careers.ORDER.size() == 11 and Careers.B.size() == 11); m.traffic.set_process(false); m.traffic.clear(); m.leave_now(); Profile.d.rep = {}
	t("rank lock", m.acts.work("xivix", "x5") != "" and m.acts.cur.is_empty()); t("unknown job", m.acts.work("xivix", "zz") != "")
	for b in Careers.ORDER:
		t("store of " + b, City.meta.shops.any(func(q): return q.id == b)); t("five jobs " + b, Careers.B[b].jobs.size() == 5)
		for j in Careers.B[b].jobs:
			Profile.d.rep[b] = Careers.STEP[4]; m.hold = false; var money: int = Profile.d.money; var jobs := Profile.stat("jobs"); var r: String = m.acts.work(b, j.id); t("starts " + j.name, r == ""); var guard := 0
			if j.kind == "drive": m.car.speed = 0.0; m.sit_in()
			while m.acts.cur.get("kind", "") == "job" and guard < 60:
				guard += 1; var s: Dictionary = m.acts.cur.steps[m.acts.cur.i]
				match s.k:
					"play": m.body.global_position = s.pos; t("prompt " + j.name, m.acts.job_prompt() != ""); m.acts.cur.score.append(0.9); m.acts.next_step()
					"photo": m.acts.cur.score.append(0.9); m.acts.next_step()
					"collect": for q in s.pts: m.body.global_position = Vector3(q.x, 0.1, q.z); m.acts.tick(0.016)
					"drive": m.car.global_position = s.pos; m.car.speed = 0.0; m.acts.tick(0.016)
					_: m.body.global_position = s.pos; if m.in_car: m.car.global_position = s.pos; m.car.speed = 0.0
				if s.k == "go": m.acts.tick(0.016)
			t("paid " + j.name, m.acts.cur.is_empty() and Profile.d.money > money and Profile.stat("jobs") == jobs + 1.0); if m.in_car: m.leave_now()
	Profile.d.rep = {"flaventia": 58}; Careers.add("flaventia", 5); t("rank up", Careers.rank("flaventia") == 2); t("rank lowers prices", Profile.price("juice_7") == 115); t("wage grows", Careers.wage("flaventia", Careers.job("flaventia", "f1")) > 520)
	for k in MiniGame.NAME: m.ui.play(k, 5, "ewowe", func(_s): pass); await get_tree().process_frame; await get_tree().process_frame; t("task " + k, m.ui.scr.find_children("*", "MiniGame", true, false).size() == 1 or m.ui.scr.get_child_count() > 1)
	m.ui.close_all(); m.ui.open("phone"); for a in ["home", "calls", "texts", "jobs", "gallery", "bank", "store", "music", "weather", "calc"]: m.ui.phone.go(a); await get_tree().process_frame; t("phone " + a, m.ui.phone.screen.get_child_count() > 0)
	for w in Careers.ORDER + ["taxi", "roadside", "family"]: m.ui.phone.go("talk", [w, "offer"]); await get_tree().process_frame
	var was: String = Profile.d.look.get("sex", "male"); var sets := []
	for sx in ["male", "female"]:
		Profile.d.look["sex"] = sx; var l := Careers.ORDER.map(func(b): return Phone.nm(b)); l.append(Phone.nm("taxi")); l.append(Phone.nm("family")); sets.append(l); m.ui.phone.go("talk", ["ewowe", "offer"]); await get_tree().process_frame; await get_tree().process_frame; var words := ""
		for x in m.ui.phone.screen.find_children("*", "Label", true, false): words += x.text
		t("contacts of " + sx, l.size() == 13 and words.contains(Phone.nm("ewowe")))
	t("two sets of contacts", sets[0].all(func(n): return not sets[1].has(n))); Profile.d.look["sex"] = was
	Phone.ring = {"who": "adlab", "left": 5.0, "beep": 1.0}; m.ui.phone.go("incoming"); await get_tree().process_frame; Phone.miss(); t("missed call leaves a message", Profile.d.texts[0][0] == "adlab" and Phone.ring.is_empty()); m.ui.close_all()
	t("ewowe range", Catalog.GOODS.values().filter(func(g): return g.shop == "ewowe").size() >= 18); for g in Catalog.GOODS.values(): if g.pic[0] == "item": t("picture " + g.name, ResourceLoader.exists("res://assets/brands/item_%s.png" % g.pic[1]))
	m.body.global_position = City.ll(6.9256, 79.8455); m.me.jump(false); await frames(20); t("jump", m.me.clip == "jump"); await frames(90); t("lands", m.me.clip == "")
## getting in and out of every kind of vehicle, and nobody's head through a roof
func seats() -> void:
	m.city.focus = m.car.global_position; m.city.stream(true)
	for id in ["punchi_tuk", "monsoon", "samanala", "cityline", "comet", "yala"]:
		m.use_vehicle(id); if m.in_car: m.leave_now()
		m.body.global_position = m.car.to_global(Vector3(-2.6, 0, 3.0)); m.get_in(); var g := 0
		while m.busy and g < 1800: g += 1; await get_tree().process_frame
		t("sits in " + id, m.in_car and m.me.sit == 1.0 and m.me.position.distance_to(m.car.seat_pos()) < 0.05)
		var hb: int = m.me.skel.find_bone("head"); var top: float = (m.car.body.global_transform.affine_inverse() * m.me.skel.global_transform * m.me.skel.get_bone_global_pose(hb)).origin.y + 0.21; if m.car.info.kind != "bike": t("head below the roof of %s (%.2f of %.2f)" % [id, top, m.car.info.size[1]], top < float(m.car.info.size[1]) - 0.02)
		m.get_out(); g = 0; while m.busy and g < 1800: g += 1; await get_tree().process_frame
		t("leaves " + id, not m.in_car and m.me.get_parent() == m.body and m.me.reach.is_empty())

func homes_test() -> void:
	var keep: Dictionary = Profile.d.duplicate(true); Profile.d.money = 200000; Profile.d.xp = 60000; Profile.d.homes = ["bamba_flat"]; Profile.d.rooms = {}; Profile.d.stock = {}; Profile.d.given = []
	for id in Homes.F: t("model and picture of " + id, ResourceLoader.exists("res://assets/models/home/%s.glb" % id) and ResourceLoader.exists("res://assets/brands/home_%s.png" % id) and Homes.price_of(id) > 0 and Homes.name_of(id) != "")
	for id in Catalog.PROPERTIES: t("rooms of " + id, Homes.SHELL.has(id) and ResourceLoader.exists("res://assets/brands/estate_%s.jpg" % id))
	var cash: int = Profile.d.money; t("buy furniture", Homes.buy("sofa") == "" and Homes.stock("sofa") == 1 and Profile.d.money < cash); Profile.d.money = 0; t("no money no sofa", Homes.buy("sofa") != "" and Homes.stock("sofa") == 1); Profile.d.money = 200000
	m.enter_home("bamba_flat"); var n := 0
	while (not m.home or m.busy) and n < 900: n += 1; await get_tree().process_frame
	t("inside the home", m.home != null and absf(m.body.global_position.y - m.home.global_position.y) < 0.5)
	if not m.home: Profile.d = keep; return
	var h: HomeIn = m.home; m.ui.open("design"); h.hold_item("sofa"); h.ghost_rot = 0; var f := h.fit("sofa", Vector3(-1.6, 0, 0.0), 0); h.ghost.position = f[0]; h.ghost_ok = f[2]; t("sofa fits", f[2]); t("place it", h.place() and Homes.stock("sofa") == 0 and h.data.items.size() == 1); t("no two things in one spot", not h.fit("armchair", Vector3(-1.6, 0, 0.0), 0)[2]); t("lamp needs a table", not h.fit("table_lamp", Vector3(0, 0, 2.0), 0)[2]); t("stays inside the walls", absf(h.fit("rug", Vector3(40, 0, 0), 0)[0].x) < h.W * 0.5)
	await home_keys(h)
	t("comfort counts", Homes.comfort("bamba_flat") > 0); h.hold_item("sofa", 0); h.store_ghost(); t("store it away", h.data.items.is_empty() and Homes.stock("sofa") >= 1); m.ui.close_all(); await get_tree().create_timer(0.6).timeout; t("designer closes", not h.design)
	m.leave_home(); n = 0
	while (m.home or m.busy) and n < 2000: n += 1; await get_tree().process_frame
	t("outside again", m.home == null and m.car.visible and m.body.global_position.y < 2.0); t("clothes fit the body", not Catalog.fits("sarong", "female") and Catalog.fits("polo", "female") and not Catalog.fits("v_blush", "male"))
	for l in City.meta.landmarks:
		var bad := 0; for e in Roads.E: if e.w > 7.0: for q in e.p: var o := Vector2(q.x - l.x, q.y - l.z).rotated(deg_to_rad(l.rot)); if absf(o.x) < l.w * 0.5 - 4.0 and absf(o.y) < l.d * 0.5 - 4.0: bad += 1
		t("no road through " + l.id, bad == 0)
	Profile.d = keep

func key(k: int, hold := 1) -> void:   ## a real key press that travels through the whole input chain
	for on in [true, false]:
		var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
		for i in (hold if on else 2): await get_tree().process_frame
func down(k: int, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func home_keys(h: HomeIn) -> void:
	for id in Catalog.PROPERTIES:
		var s := HomeIn.site(id); var pr: Dictionary = Catalog.PROPERTIES[id]; var c := City.ll(pr.lat, pr.lon); t("home stands in the city " + id, City.surface(s.x, s.z) != 0 and Vector2(s.x - c.x, s.z - c.z).length() < 400.0 and s.y > 6.0); var clear := true
		for k in City.meta.chunks.values():
			if not k.has("bld"): continue
			var a := City.floats(k.bld)
			for o in range(0, a.size(), 8): if Vector2(a[o] - s.x, a[o + 1] - s.z).length() < maxf(a[o + 2], a[o + 3]) * 0.5 + 5.0 and HomeIn.roof_top(int(a[o + 6]), a[o + 2], a[o + 3], a[o + 5]) > s.y - 0.3: clear = false
		t("nothing pokes into " + id, clear)
	var d: Designer = m.ui.scr.get_child(m.ui.scr.get_child_count() - 1); var cash: int = Profile.d.money; var before: int = h.data.items.size()
	for b in d.find_children("*", "Button", true, false): if b.text.begins_with("Rs") and not b.disabled: b.pressed.emit(); break
	await get_tree().process_frame; await get_tree().process_frame; var one := cash - int(Profile.d.money); t("bought one thing", one > 0 and h.ghost != null); var got := h.ghost_id
	h.settle(h.fit_near(got, Vector3(1.4, 0, 1.0), 0)); var x0 := h.ghost.position; await key(KEY_RIGHT); t("arrow keys move it", h.ghost.position.distance_to(x0) > 0.04 and h.ghost.position.distance_to(x0) < 0.2); var r0 := h.ghost_rot; await key(KEY_R); t("R turns it", h.ghost_rot == (r0 + 1) % 4 or HomeIn.F(got) == "wall")
	var at := h.ghost.position; await key(KEY_ENTER); t("Enter places it where it is", h.data.items.size() == before + 1 and Vector2(h.data.items[-1][1] - at.x, h.data.items[-1][3] - at.z).length() < 0.02); t("Enter does not buy again", cash - int(Profile.d.money) == one)
	h.hold_item(got, before); await key(KEY_X); t("X cancels", h.ghost == null and h.data.items.size() == before + 1); h.hold_item(got, before); await key(KEY_DELETE); t("Delete stores it", h.data.items.size() == before and Homes.stock(got) == 1)
	m.ui.close_all(); await get_tree().create_timer(0.3).timeout; m.body.global_position = h.global_position + Vector3(0.2, 0, 1.8); m.yaw = PI / 2; down(KEY_W, true); await get_tree().create_timer(0.5).timeout; t("walking legs move at home", m.me.speed > 0.6); down(KEY_W, false); await get_tree().create_timer(0.7).timeout; t("standing still at home", m.me.speed < 0.1)
	await key(KEY_SPACE, 3); t("jump at home", m.me.clip != ""); await get_tree().create_timer(1.4).timeout; await key(KEY_1); t("wave at home", m.me.emote == "wave"); m.ui.open("design"); await get_tree().process_frame
## every key of the help page
func keys_test() -> void:
	m.ui.close_all(); m.acts.cancel(); m.spawn_at(City.ll(6.9128, 79.8477)); await get_tree().create_timer(0.4).timeout; m.city.stream(true); var p0: Vector3 = m.body.global_position
	for q in [[KEY_W, "W"], [KEY_UP, "up arrow"]]: p0 = m.body.global_position; down(q[0], true); await get_tree().create_timer(0.6).timeout; t("key walk " + q[1], m.me.speed > 0.6 or m.body.global_position.distance_to(p0) > 0.2); down(q[0], false)
	m.me.clip = ""; await key(KEY_SPACE, 3); t("key Space jumps", m.me.clip != ""); await get_tree().create_timer(1.4).timeout; var cm: int = m.cam_mode; await key(KEY_C); t("key C", m.cam_mode != cm)
	await key(KEY_M); t("key M opens the map", m.ui.scr_name == "menu_map"); await key(KEY_M); t("key M closes the map", m.ui.scr == null); await key(KEY_N); t("key N opens the phone", m.ui.scr_name == "phone"); await key(KEY_N); t("key N closes the phone", m.ui.scr == null)
	await key(KEY_ESCAPE); t("key Esc opens the menu", m.ui.scr != null); await key(KEY_ESCAPE); t("key Esc closes it", m.ui.scr == null); await key(KEY_TAB); t("key Tab opens the menu", m.ui.scr != null); await key(KEY_TAB); t("key Tab closes it", m.ui.scr == null); m.ui.close_all()
	await key(KEY_P); t("key P photo mode", m.photo); await key(KEY_P); t("key P leaves", not m.photo); await key(KEY_T); t("key T chat", m.ui.chat_open); await key(KEY_ESCAPE); t("Esc leaves chat", not m.ui.chat_open)
	for q in [[KEY_1, "wave"], [KEY_2, "ayubowan"], [KEY_3, "dance"]]: m.me.emote_t = 0.0; await key(q[0]); t("key " + q[1], m.me.emote == q[1])
	m.me.emote_t = 0.0; m.car.global_position += Vector3(30, 0, 0); var far: float = m.car.global_position.distance_to(m.body.global_position); await key(KEY_B); t("key B brings the vehicle", m.car.global_position.distance_to(m.body.global_position) < far)
	down(KEY_V, true); await get_tree().process_frame; t("key V talk", m.pressed("talk")); down(KEY_V, false); m.sit_in(); await get_tree().process_frame; var li: bool = m.car.lights; await key(KEY_L); t("key L lights", m.car.lights != li); down(KEY_H, true); await get_tree().process_frame; await get_tree().process_frame; t("key H horn", m.car.horn); down(KEY_H, false)
	down(KEY_W, true); down(KEY_A, true); await get_tree().create_timer(0.5).timeout; t("key W drives", m.car.throttle > 0.9 and m.car.steer_in < -0.5); down(KEY_W, false); down(KEY_A, false); down(KEY_S, true); down(KEY_SPACE, true); await get_tree().process_frame; await get_tree().process_frame; t("key S and Space brake", m.car.brake > 0.9 and m.car.handbrake); down(KEY_S, false); down(KEY_SPACE, false)
	m.car.speed = 0.0; m.car.global_position += Vector3(6, 0, 6); var off: Vector3 = m.car.global_position; await key(KEY_R); t("key R back to the road", m.car.global_position.distance_to(off) > 0.5); m.acts.cancel(); await key(KEY_G); t("key G passenger ride", not m.acts.cur.is_empty()); await key(KEY_X); t("key X stops it", m.acts.cur.is_empty())
	m.car.speed = 0.0; await key(KEY_E); var n := 0
	while (m.in_car or m.busy) and n < 2000: n += 1; await get_tree().process_frame
	t("key E gets out", not m.in_car); await get_tree().process_frame; await key(KEY_ENTER); n = 0
	while (not m.in_car or m.busy) and n < 3000: n += 1; await get_tree().process_frame
	t("key Enter gets in", m.in_car); m.leave_now()
	var l: Dictionary = Activities.landmark("galle_face_pier"); var b := Basis(Vector3.UP, deg_to_rad(l.rot)); var o := Vector3(l.x, 0, l.z); t("pier begins on land and ends over water", City.surface((o + b * Vector3(0, 0, -33)).x, (o + b * Vector3(0, 0, -33)).z) != 0 and City.surface((o + b * Vector3(0, 0, 10)).x, (o + b * Vector3(0, 0, 10)).z) == 0)
	m.body.global_position = o + b * Vector3(0, 0.1, -37); m.yaw = deg_to_rad(l.rot) + PI; m.body.rotation.y = m.yaw; m.city.stream(true); down(KEY_W, true); down(KEY_SHIFT, true); await get_tree().create_timer(9.0).timeout; down(KEY_W, false); down(KEY_SHIFT, false); var q2: Vector3 = b.inverse() * (m.body.global_position - o); t("walk along the pier", q2.z > -8.0 and absf(m.body.global_position.y - 1.2) < 0.15)
	var gh: Dictionary = Activities.landmark("galle_face_hotel"); var gb := Basis(Vector3.UP, deg_to_rad(gh.rot)); for c in [[-43, -21], [43, -21], [43, 21], [-43, 21], [0, 0]]: var w := Vector3(gh.x, 0, gh.z) + gb * Vector3(c[0], 0, c[1]); t("hotel stands on land", City.surface(w.x, w.z) != 0 and City.surface(w.x, w.z) != 1)
