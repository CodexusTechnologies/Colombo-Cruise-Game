extends Node3D
## Renders landmark or store models one by one: --shots <id>...
func _ready() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(0.3, 0.5, 0.85); pm.sky_horizon_color = Color(0.8, 0.85, 0.9); pm.ground_horizon_color = Color(0.5, 0.5, 0.5); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.1; e.ssao_enabled = true; e.ssao_radius = 2.0; we.environment = e; add_child(we)
	var k := DirectionalLight3D.new(); k.rotation_degrees = Vector3(-38, 38, 0); k.light_energy = 1.5; k.light_color = Color(1, 0.95, 0.86); k.shadow_enabled = true; k.directional_shadow_max_distance = 400.0; add_child(k)
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(3000, 3000); f.mesh = p; f.material_override = Mats.ground("paving", "paving_n", 0.33, 0.85, Color(0.8, 0.8, 0.78), 0.0, 0.2); f.position.y = -0.02; add_child(f)
	var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 42; cam.far = 3000
	for id in OS.get_cmdline_user_args():
		if id.begins_with("--"): continue
		var a := id.split("@"); var g: Node3D = load("res://assets/models/landmarks/%s.glb" % a[0]).instantiate(); Mats.apply(g);
		add_child(g); if a[0].begins_with("shop_"): Stores.dress(g, a[0].substr(5)); Stores._crew(g, a[0].substr(5)); g.set_meta("s", 1)
		var ab := AABB(); for m in g.find_children("*", "MeshInstance3D", true, false): ab = ab.merge(m.get_aabb())
		var r := ab.size.length() * 0.62; var c := ab.get_center(); var yaw := deg_to_rad(float(a[1]) if a.size() > 1 else 28.0); var z := float(a[2]) if a.size() > 2 else 1.0; c.y = lerpf(ab.size.y * 0.42, 1.8, clampf(1.0 - z, 0, 1)); var d := r * 0.62 * z / tan(deg_to_rad(21.0))
		cam.look_at_from_position(c + Vector3(sin(yaw) * d, minf(ab.size.y * 0.35, 9.0) * z + 1.0, cos(yaw) * d), c)
		for i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/mv_%s.png" % id.replace("@", "_")); g.queue_free(); await get_tree().process_frame
	get_tree().quit()
