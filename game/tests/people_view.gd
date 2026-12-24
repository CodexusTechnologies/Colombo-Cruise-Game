extends Node3D
## Renders the clothing collection and the walk, jog and run cycles.
func env() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(0.5, 0.65, 0.9); pm.sky_horizon_color = Color(0.85, 0.87, 0.9); pm.ground_horizon_color = Color(0.5, 0.5, 0.5); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.15; e.ssao_enabled = true; we.environment = e; add_child(we); var k := DirectionalLight3D.new(); k.rotation_degrees = Vector3(-42, 160, 0); k.light_energy = 1.4; k.shadow_enabled = true; k.directional_shadow_max_distance = 40.0; add_child(k)
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(200, 200); f.mesh = p; f.material_override = Mats.std(Color(0.42, 0.42, 0.44), 0.7); add_child(f)
func _ready() -> void:
	env(); var cam := Camera3D.new(); add_child(cam); cam.current = true; var a := OS.get_cmdline_user_args(); var tops := ["v_jersey", "v_jersey_cocoa", "v_college", "v_blush", "v_script", "v_polo", "v_pinstripe", "v_dark", "v_tank", "v_bloom", "v_train"]; var bots := ["v_wash", "v_linen", "jeans", "v_wash", "jeans", "v_linen", "trousers", "trousers", "v_track", "v_lilac", "v_track"]
	if a.has("wear") or a.has("close"):
		for i in tops.size(): var p := Person.new(); var l := Profile.look(); l.top = tops[i]; l.bot = bots[i]; l.sex = "female" if i in [0, 1, 2, 3, 4, 9] else "male"; l.hairstyle = "long" if l.sex == "female" else "short"; l.skin = 2 + i % 2; p.look = Profile.resolve(l); add_child(p); p.position = Vector3((i - 5) * -0.72, 0, (i % 2) * 0.35); p.rotation.y = PI if i > 8 else 0.0
		cam.fov = 30; cam.look_at_from_position(Vector3(0, 1.25, -9.2), Vector3(0, 0.9, 0)); await done("wear")
	if a.has("close"):
		for k in 3:
			cam.fov = 26; var x := (k * 3.6 - 3.6) * -0.8; cam.look_at_from_position(Vector3(x, 1.25, -4.6), Vector3(x, 1.12, 0)); await done("close%d" % k)
	if a.has("gait"):
		for c in get_children(): if c is Person: c.queue_free()
		for r in 3:
			for i in 9: var p := Person.new(); var l := Profile.look(); l.top = ["v_jersey", "v_dark", "v_tank"][r]; l.bot = ["v_wash", "jeans", "v_track"][r]; p.look = Profile.resolve(l); add_child(p); p.position = Vector3((i - 4) * -1.15, 0, 0) + Vector3(0, 0, r * 0.01); p.position.y = -r * 2.15; p.rotation.y = PI / 2; p.speed = [1.4, 2.4, 4.0][r]; p._v = p.speed; p.phase = i / 8.0; p._pose(0.0); p.set_process(false)
		for c in get_children(): if c is MeshInstance3D: c.visible = false
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 6.8; cam.look_at_from_position(Vector3(0, -1.15, -12), Vector3(0, -1.15, 0)); await done("gait")
	get_tree().quit()
func done(n: String) -> void:
	for i in 5: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/pv_%s.png" % n)
