extends Node3D
## Renders the shop pictures: every home item on a clear background, and a view of every home.
func _ready() -> void:
	Config.shot = true; var a := OS.get_cmdline_user_args(); var vp := get_viewport(); vp.msaa_3d = Viewport.MSAA_4X
	if a.has("items"):
		vp.transparent_bg = true; RenderingServer.set_default_clear_color(Color(0, 0, 0, 0)); var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(0.95, 0.96, 1.0); pm.sky_horizon_color = Color(0.75, 0.76, 0.80); pm.ground_horizon_color = Color(0.4, 0.4, 0.42); pm.ground_bottom_color = Color(0.2, 0.2, 0.22); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.0; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; we.environment = e; add_child(we)
		var k := DirectionalLight3D.new(); k.rotation_degrees = Vector3(-42, 35, 0); k.light_energy = 1.5; k.shadow_enabled = true; add_child(k); var cam := Camera3D.new(); cam.fov = 24; add_child(cam); cam.current = true
		for id in Homes.F:
			if a.has("only") and not a.has(id): continue
			var n := HomeIn.piece(id); var l := n.get_node_or_null("lamp"); if l: l.free()
			add_child(n); var b := Homes.box(id); var c := Vector3(b[0] + b[3], b[1] + b[4], b[2] + b[5]) * 0.5; var d := Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2]).length() * 1.32 / tan(deg_to_rad(24)) * 0.78 + 0.1; cam.look_at_from_position(c + Vector3(0.5, 0.36 if Homes.F[id][5] != "ceil" else -0.12, 0.86).normalized() * d, c); for i in 4: await get_tree().process_frame
			var im := vp.get_texture().get_image(); im.resize(256, 256, Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/brands/home_%s.png" % id); n.queue_free(); await get_tree().process_frame
	get_tree().quit()
