extends Node3D
## One picture of each landmark model. args: ids
func _ready() -> void:
	Config.shot = true; City.load_data(); var sky := DaySky.new(); sky.hour = 9.4; sky.paused = true; sky.cover = 0.4; add_child(sky); var cam := Camera3D.new(); cam.fov = 45; cam.far = 3000; add_child(cam); cam.make_current(); var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(900, 900); g.mesh = p; g.material_override = Mats.ground("grass", "grass_n", 0.3, 0.95); g.position.y = -0.05; add_child(g); RenderingServer.render_loop_enabled = false
	for arg in OS.get_cmdline_user_args():   # a plain id, or id@eye x,y,z,target x,y,z for a close view
		var id: String = arg.get_slice("@", 0); var at := arg.get_slice("@", 1).split_floats(",") if "@" in arg else PackedFloat64Array()
		var n: Node3D = load("res://assets/models/landmarks/%s.glb" % id).instantiate(); if id.begins_with("shop_"): Stores.dress(n, id.substr(5))
		else: Mats.apply(n)
		add_child(n); var b := AABB(); for m in n.find_children("*", "MeshInstance3D", true, false): if m.mesh: b = b.merge(m.transform * m.get_aabb())
		var s := b.size; var d := maxf(maxf(s.x, s.z) * 1.05, s.y * 1.35) + 6.0; if s.y > 150: d = 330.0
		var stat := id.begins_with("_"); if stat: d = maxf(s.x * 0.60, s.y) * 1.45
		cam.look_at_from_position(b.get_center() + Vector3(-0.42 * d, maxf(4.0 - b.get_center().y, 0.05 * d - b.get_center().y * 0.6), 0.95 * d), b.get_center() + Vector3(0, -s.y * 0.05, 0)); if stat: cam.look_at_from_position(b.get_center() + Vector3(-0.30 * d, 0.08 * d, 0.95 * d), b.get_center())
		if at.size() == 6: cam.look_at_from_position(Vector3(at[0], at[1], at[2]), Vector3(at[3], at[4], at[5]))
		sky.update(0.0)
		for k in 6: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true; for k in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/lm_%s.png" % arg); RenderingServer.render_loop_enabled = false; n.queue_free(); await get_tree().process_frame
	get_tree().quit()
