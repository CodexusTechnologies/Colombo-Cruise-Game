extends Node3D
## Rear and side views of vehicles with the brake pedal pressed.
func _ready() -> void:
	_env(); var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 34
	for id in OS.get_cmdline_user_args():
		if id.begins_with("--"): continue
		var v := Vehicle.new().setup(id, {"paint": "c8102e", "finish": 0, "rim": "9ea3aa"}); v.remote = true; add_child(v); var pp := Person.new(); v.body.add_child(pp); pp.position = v.seat_pos(); pp.sit = 1.0; v.board(pp); var L: float = v.info.size[2]
		for q in [["r", Vector3(L * 0.55, 1.5, L * 1.35)], ["b", Vector3(L * 0.4, 1.0, L * 1.2)]]:
			v.brake = 1.0 if q[0] == "b" else 0.0
			cam.look_at_from_position(q[1], Vector3(0, 0.6, L * 0.2)); for i in 8: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("/tmp/cv_%s_%s.png" % [id, q[0]])
		v.queue_free(); await get_tree().process_frame
	get_tree().quit()
func _env() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sk := Sky.new(); var pm := ProceduralSkyMaterial.new(); pm.sky_top_color = Color(0.5, 0.65, 0.9); pm.sky_horizon_color = Color(0.85, 0.87, 0.9); pm.ground_horizon_color = Color(0.5, 0.5, 0.5); sk.sky_material = pm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.15; e.ssao_enabled = true; we.environment = e; add_child(we); var k := DirectionalLight3D.new(); k.rotation_degrees = Vector3(-42, 160, 0); k.light_energy = 1.4; k.shadow_enabled = true; k.directional_shadow_max_distance = 40.0; add_child(k)
	var f := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(200, 200); f.mesh = p; f.material_override = Mats.std(Color(0.42, 0.42, 0.44), 0.7); add_child(f)
