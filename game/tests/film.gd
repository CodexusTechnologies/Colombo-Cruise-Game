extends "res://tests/screenshots.gd"
## The start screen film: checks that every wheel of the hero stays on the road, then takes pictures.
func _ready() -> void:
	Profile.file = "user://dev_profile.json"; Profile.d = Profile.fresh(); Profile.roll_daily(); Profile.d.first = false; Config.data.quality = 1; m = load("res://scenes/main.tscn").instantiate(); add_child(m); RenderingServer.render_loop_enabled = false
	while not m.acts or m.ui.load_c and is_instance_valid(m.ui.load_c): await get_tree().process_frame
	m.set_process(false); var pic := OS.get_cmdline_user_args().has("pic")
	for i in m.REEL.size():
		var q: Array = m.REEL[i]; m.reel_i = i - 1; m.reel_next(); var bad := 0; var n := 0; var turn := 0.0; var last := 99.0
		if q[0] in ["drive", "chase"]:
			var hw: float = m.hero.info.size[0] * 0.5; var hl: float = m.hero.info.size[2] * 0.42
			while m.reel_t < q[1] - 0.06:
				m.title_cam(0.05); n += 1; var h: Vehicle = m.hero; if last < 90.0: turn = maxf(turn, absf(wrapf(h.rotation.y - last, -PI, PI)))
				last = h.rotation.y; for c in [[1, 1], [-1, 1], [1, -1], [-1, -1]]: var p := h.global_position + Basis(Vector3.UP, h.rotation.y) * Vector3(c[0] * hw, 0, c[1] * hl); if City.surface(p.x, p.z) != 1: bad += 1
			print("shot ", i, " ", q[0], " frames ", n, " wheels off the road ", bad, " biggest turn per frame ", snappedf(rad_to_deg(turn), 0.01))
		if pic: m.reel_t = q[1] * 0.45; m.title_cam(0.0); m.city.focus = m.cam.position; m.city.stream(true); m.sky.update(0.0); m.ui.film(1.0); RenderingServer.render_loop_enabled = true; await shot("film_%d" % i, 8); RenderingServer.render_loop_enabled = false
	get_tree().quit()
