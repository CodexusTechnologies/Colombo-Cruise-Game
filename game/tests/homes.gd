extends "res://tests/screenshots.gd"
## Furnishes homes through the same rules as the player, then takes pictures.
const PLAN := [["rug", -0.55, -0.25, 0], ["tv_wall", -0.55, -1.0, 0], ["side_board", -0.55, -0.92, 0], ["speaker", -0.86, -0.92, 0], ["corner_sofa", -0.55, 0.12, 2], ["coffee_table", -0.55, -0.32, 0], ["floor_lamp", -0.94, 0.12, 0], ["plant_palm", -0.95, -0.55, 0], ["art_city", -1.0, 0.0, 0], ["pendant", -0.50, 0.55, 0], ["dining_set", -0.40, 0.72, 0], ["fridge", 0.06, 0.94, 2], ["bookshelf", 0.10, -0.92, 0], ["ceiling_fan", -0.55, -0.15, 0], ["bed_double", 0.72, -0.60, 0], ["night_table", 0.42, -0.92, 0], ["night_table", 0.98, -0.92, 0], ["table_lamp", 0.42, -0.92, 0], ["wardrobe", 0.94, 0.42, 3], ["desk", 0.50, 0.92, 2], ["office_chair", 0.50, 0.66, 0], ["round_rug", 0.70, 0.10, 0], ["plant_big", 0.94, 0.92, 0], ["art_lotus", 0.18, -0.3, 0], ["plant_small", 0.98, -0.92, 0], ["aircon", 1.0, 0.0, 0]]
const SMALL := [["rug", -0.1, 0.1, 0], ["bed_single", 0.72, -0.35, 0], ["night_table", 0.10, -0.90, 0], ["table_lamp", 0.10, -0.90, 0], ["sofa", -0.30, -0.95, 0], ["tv", 1.0, 0.35, 0], ["tv", 0.6, -1.0, 0], ["desk", 0.55, 0.92, 2], ["office_chair", 0.55, 0.62, 0], ["plant_big", -0.92, -0.9, 0], ["art_sunset", -1.0, 0.1, 0], ["ceiling_fan", 0, 0, 0], ["coffee_table", -0.35, -0.25, 0]]
func furnish(h: HomeIn) -> int:
	var n := 0
	for q in (SMALL if h.W < 7.0 else PLAN):
		var f := h.fit(q[0], Vector3(q[1] * h.W * 0.5, 0, q[2] * h.D * 0.5), q[3])
		if f[2]: var e := [q[0], f[0].x, f[0].y, f[0].z, f[1]]; h.data.items.append(e); h.put(e); n += 1
		else: print("  no room for ", q[0], " in ", h.id)
	return n
func mem(t: String) -> void: print("mem ", t, " static ", OS.get_static_memory_usage() / 1000000, " video ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6), " tex ", int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1e6), " buf ", int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1e6), " near ", m.city.near.size())
func inside(id: String) -> void:
	Config.data.quality = 1
	mem("before")
	m.ui.close_all(); if m.home: m._drop_home()
	if not Profile.d.homes.has(id): Profile.d.homes.append(id)
	m.home = HomeIn.new(); m.add_child(m.home); m.home.setup(m, id);
	if OS.get_cmdline_user_args().has("noprobe"): for l in m.home.find_children("*", "ReflectionProbe", true, false): l.free()
	if OS.get_cmdline_user_args().has("noglow"): for l in m.home.find_children("*", "OmniLight3D", true, false): m.home.glow.erase(l); l.free()
	m.cam.global_position = m.home.global_position + Vector3(0, 1.6, 0); m.city.focus = m.cam.global_position; m.city.stream(true); print("site ", id, " ", m.home.global_position); mem("after"); await get_tree().process_frame; mem("frame 1"); await get_tree().process_frame; mem("frame 2"); m.car.visible = false; m.sky.indoor = true; m.body.global_position = m.home.door() + Vector3(0.4, 0, -0.6)
func s_estates() -> void:
	Profile.d.money = 900000; Profile.d.xp = 60000; m.start_game(); m.ui.hud.visible = false; m.set_process(false); m.traffic.set_process(false); m.traffic.clear(); m.body.visible = false
	for id in Catalog.PROPERTIES:
		if OS.get_cmdline_user_args().has("only") and not OS.get_cmdline_user_args().has("+" + id): continue
		await inside(id); print(id, " placed ", furnish(m.home), " comfort ", Homes.comfort(id), " stars ", Homes.stars(id)); m.sky.hour = {"sky_penthouse": 15.6, "bamba_flat": 17.0, "lake_loft": 9.0}.get(id, 10.0); m.sky.update(0.0); var h: HomeIn = m.home; m.ui.hud.modulate.a = 0.0; m.cam.fov = 68; var g := h.global_position; m.cam.fov = 74; m.cam.look_at_from_position(g + (Vector3(minf(h.split_x() - 0.45, -h.W * 0.42 + 6.0), 1.6, minf(h.D * 0.10, -h.D * 0.5 + 5.4)) if h.W > 7.0 else Vector3(-h.W * 0.42, 1.55, h.D * 0.44)), g + (Vector3(-h.W * 0.40, 0.75, -h.D * 0.36) if h.W > 7.0 else Vector3(h.W * 0.2, 1.0, -h.D * 0.35))); await shot("est_" + id, 12)
func s_design() -> void:
	if not m.playing: await s_estates()
	await inside("gardens_villa"); if m.home.data.items.is_empty(): furnish(m.home)
	m.sky.hour = 10.0; m.sky.update(0.0); m.set_process(true); Homes.add_stock("sofa", 1); m.ui.open("design"); m.home.orb.x = 0.5; await shot("design", 14); m.home.hold_item("armchair"); m.home.move_ghost(Vector2(1000, 560)); await shot("design2", 6); m.ui.close_all(); m.body.visible = true; m.yaw = -0.5; m.pitch = -0.12; m.ui.hud.modulate.a = 1.0; m.ui.hud.visible = true; await shot("home_walk", 16)

func s_weave() -> void:
	Profile.d.money = 900000; m.start_game(); m.ui.hud.visible = false; m.set_process(false); m.traffic.set_process(false); m.traffic.clear(); m.body.visible = false
	await inside("pettah_room"); furnish(m.home); m.sky.hour = 10.0; m.sky.update(0.0); m.sky.set_process(false); var h: HomeIn = m.home; var g := h.global_position; m.cam.fov = 74; m.cam.look_at_from_position(g + Vector3(-h.W * 0.42, 1.55, h.D * 0.44), g + Vector3(h.W * 0.2, 1.0, -h.D * 0.35)); var e: Environment = m.sky.env
	e.ssil_enabled = false; await shot("w_ssil", 12); e.ssil_enabled = true; e.ssr_enabled = false; await shot("w_ssr", 8); e.ssr_enabled = true; e.ssao_enabled = false; await shot("w_ssao", 8); e.ssao_enabled = true; m.sky.sun.shadow_enabled = false; await shot("w_sun", 8)
func rss() -> int: var o := []; OS.execute("grep", ["VmRSS", "/proc/%d/status" % OS.get_process_id()], o); return int(String(o[0]).split(":")[1].strip_edges().split(" ")[0]) / 1000
func s_leak() -> void:
	if not m.playing: m.start_game()
	for i in 6: print("LEAK street ", rss()); for k in 5: await get_tree().process_frame
	if OS.get_cmdline_user_args().has("noindoor"): m.sky.set_meta("x", 1)
	await inside("pettah_room"); if m.sky.has_meta("x"): m.sky.indoor = false
	print("LEAK in ", rss()); m.body.global_position = m.home.global_position; m.set_process(true); m.traffic.set_process(false)
	for i in 14: print("LEAK home ", rss(), " objects ", Performance.get_monitor(Performance.OBJECT_COUNT), " video ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6), " draw ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)); for k in 1: await get_tree().process_frame
	for l in m.home.find_children("*", "ReflectionProbe", true, false): l.free()
	for i in 6: print("LEAK no probe ", rss()); for k in 5: await get_tree().process_frame
