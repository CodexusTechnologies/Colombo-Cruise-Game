extends Node3D
## Natural light portraits, front and side.
func _ready() -> void:
	Config.shot = true; City.load_data(); var sky := DaySky.new(); sky.hour = 8.6; sky.paused = true; sky.cover = 0.4; add_child(sky); var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); g.mesh = pm; g.material_override = Mats.std(Color(0.42, 0.40, 0.37)); add_child(g); var cam := Camera3D.new(); add_child(cam); cam.make_current(); cam.fov = 17
	var i := 0
	for q in [["male", 2, "v_polo"], ["female", 1, "v_college"], ["male", 4, "shirt"], ["female", 3, "v_jersey"]]:
		var p := Person.new(); var l := Profile.look(); l.sex = q[0]; l.skin = q[1]; l.top = q[2]; l.hairstyle = "short" if q[0] == "male" else "long"; p.look = Profile.resolve(l); add_child(p); p.position = Vector3((i - 1.5) * 0.62, 0, 0); p.rotation.y = PI / 2 - 0.25 + (i % 2) * 0.35 ; i += 1
	for k in 3:
		var a: Array = [[Vector3(-3.4, 1.62, 0.5), Vector3(0, 1.55, 0)], [Vector3(0, 1.6, 0), Vector3.ZERO], [Vector3.ZERO, Vector3.ZERO]][0]; if k > 0: break
		for c in get_children(): if c is Person: c.position = Vector3(0, 0, c.position.x)
		cam.look_at_from_position(a[0], a[1]); sky.update(0.0); for f in 12: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/face_a.png"); cam.fov = 9; for n in 2: cam.look_at_from_position(Vector3(-2.7, 1.62, -0.9 + n * 0.62), Vector3(0, 1.60 if n == 0 else 1.48, -0.93 + n * 0.62)); for f in 5: await get_tree().process_frame; if true: get_viewport().get_texture().get_image().save_png("/tmp/face_%d.png" % n)
	get_tree().quit()
