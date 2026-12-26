extends "res://tests/car_view.gd"
## Honest close ups: people, drivers in every kind of vehicle and motion strips.
func _ready() -> void:
	_env(); var cam := Camera3D.new(); add_child(cam); cam.current = true; cam.fov = 30; var a := OS.get_cmdline_user_args()
	if a.has("tuk"):
		for id in ["punchi_tuk", "nil_tuk", "samanala", "monsoon", "cityline", "mynah", "kaputa", "yala"]:
			if not Catalog.VEHICLES.has(id): continue
			var v := Vehicle.new().setup(id, {}); v.remote = true; add_child(v); var pp := Person.new(); v.body.add_child(pp); pp.position = v.seat_pos(); pp.sit = 1.0; v.board(pp)
			for q in [["f", Vector3(2.8, 1.5, -5.4)], ["s", Vector3(6.4, 1.5, -0.3)]]:
				cam.look_at_from_position(q[1], Vector3(0, 0.95, 0)); await snap("au_%s_%s" % [id, q[0]])
			v.queue_free(); await get_tree().process_frame
	if a.has("face"):
		for i in 2:
			var p := Person.new(); var l := Profile.look(); l.sex = ["male", "female"][i]; l.hairstyle = ["short", "long"][i]; l.top = ["v_polo", "v_jersey"][i]; p.look = Profile.resolve(l); add_child(p); p.position.x = (i - 0.5) * -0.6; p.rotation.y = PI
		cam.fov = 14; cam.look_at_from_position(Vector3(0.4, 1.6, 2.6), Vector3(0, 1.55, 0)); await snap("au_face"); cam.fov = 26; cam.look_at_from_position(Vector3(0.8, 1.4, 4.6), Vector3(0, 0.95, 0)); await snap("au_body")
		for c in get_children(): if c is Person: c.queue_free()
	if a.has("gait"):
		for r in 4:
			for i in 9:
				var p := Person.new(); var l := Profile.look(); l.top = "v_dark"; l.bot = "jeans"; p.look = Profile.resolve(l); add_child(p); p.position = Vector3((i - 4) * -1.15, -r * 2.15, 0); p.rotation.y = PI / 2 if r < 2 else PI; p.speed = [1.5, 4.3][r % 2]; p._v = p.speed; p.phase = i / 8.0; p._pose(0.0); p.set_process(false)
		for c in get_children(): if c is MeshInstance3D: c.visible = false
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 9.0; cam.look_at_from_position(Vector3(0, -2.3, -12), Vector3(0, -2.3, 0)); await snap("au_gait")
	if a.has("jump"):
		for r in 2:
			for i in 9:
				var p := Person.new(); var l := Profile.look(); l.top = "v_dark"; l.bot = "jeans"; p.look = Profile.resolve(l); add_child(p); p.position = Vector3((i - 4) * -1.15, -r * 2.4, 0); p.rotation.y = PI / 2; p.speed = [0.0, 3.4][r]; p._v = p.speed; p._pose(0.0); p._stand = p.skel.get_bone_pose_position(0).y; p.clip = ["jump", "leap"][r]; p.clip_t = 0.05 + i * 0.125; p._pose(0.0); p.set_process(false)
		for c in get_children(): if c is MeshInstance3D: c.visible = false
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 6.2; cam.look_at_from_position(Vector3(0, -0.2, -12), Vector3(0, -0.2, 0)); await snap("au_jump"); cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		for c in get_children(): if c is Person: c.queue_free()
		for c in get_children(): if c is MeshInstance3D: c.visible = true
	if a.has("board"):
		for id in ["kaputa", "punchi_tuk", "monsoon"]:
			var v := Vehicle.new().setup(id, {}); v.remote = true; add_child(v); var p := Person.new(); var l := Profile.look(); l.top = "v_polo"; p.look = Profile.resolve(l); v.body.add_child(p); p.position = Boarding.spot(v); p.rotation.y = 1.0; go(p, v); var sd := Boarding.side(v)
			cam.fov = 34; cam.look_at_from_position(Vector3(sd * 4.6, 1.5, -2.6), Vector3(sd * 0.5, 0.8, 0)); RenderingServer.render_loop_enabled = false
			for k in 12:
				for i in 8: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true; for i in 3: await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png("/tmp/bd_%s_%d.png" % [id, k]); RenderingServer.render_loop_enabled = false
			v.queue_free()
		RenderingServer.render_loop_enabled = true
	get_tree().quit()
func go(p: Person, v: Vehicle) -> void: await Boarding.enter(p, v); v.board(p)
func snap(n: String) -> void:
	for i in 6: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/%s.png" % n)
