extends Node3D
## Street level pictures for checking materials. args: hour rain then lat,lon,yaw,up triples
func _ready() -> void:
	Config.shot = true; City.load_data(); Roads.init(); var a := OS.get_cmdline_user_args(); var sky := DaySky.new(); sky.hour = float(a[0]); sky.paused = true; sky.rain = float(a[1]); sky.rain_goal = sky.rain; sky.cover = maxf(0.4, sky.rain); add_child(sky); var c := City.new(); add_child(c); var cam := Camera3D.new(); cam.fov = 62; cam.far = 4000; add_child(cam); cam.make_current(); RenderingServer.render_loop_enabled = false
	for i in range(2, a.size()):
		var q := a[i].split(","); var l := Roads.lane(City.ll(float(q[0]), float(q[1])), 6.0); var y: float = l[1] + deg_to_rad(float(q[2])); var p: Vector3 = l[0] + Vector3(0, float(q[3]), 0); cam.global_position = p; cam.rotation = Vector3(deg_to_rad(float(q[4]) if q.size() > 4 else -3.0), y, 0); c.focus = p; c.stream(true)
		sky.update(0.0); c.set_night(sky.night, 0.8); c.grass.tick(p, true); c._lamps()
		for k in 20: await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 7: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("/tmp/lk_%d.png" % (i - 2)); RenderingServer.render_loop_enabled = false
	get_tree().quit()
