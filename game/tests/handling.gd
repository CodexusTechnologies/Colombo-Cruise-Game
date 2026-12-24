extends Node3D
## Measures steering feel, symmetry, tyre sound triggers and brake lights.
func _ready() -> void:
	Profile.file = "user://test_profile.json"; var bad := 0
	for id in ["mynah", "comet", "cityline", "punchi_tuk", "monsoon"]:
		for kmh in [20.0, 50.0, 90.0]:
			var r := []
			for d in [1.0, -1.0]:
				var v := Vehicle.new().setup(id); add_child(v); v.snap_to(Vector3(-9000, 0, 0), 0.0); v.driven = true; v.driver = Person.new(); v.speed = kmh / 3.6; var peak := 0.0; var jerk := 0.0; var last := 0.0; var ty := 0.0; var t90 := 0.0
				for f in 150:
					v.steer_in = d; v.throttle = 0.35; await get_tree().physics_frame; var w: float = v.yaw_v; jerk = maxf(jerk, absf(w - last) * 60.0); last = w; peak = maxf(peak, absf(w)); ty = maxf(ty, v.tyre)
				var w0 := absf(v.yaw_v); r.append([w0, peak / maxf(w0, 0.01), jerk, ty, v.speed / maxf(w0, 0.001), rad_to_deg(v.body.rotation.z), v.speed]); v.driver.free(); v.driver = null; v.queue_free()
			var sym := absf(r[0][0] - r[1][0]) < 0.01; if not sym or r[0][3] > 0.25 and kmh < 60 or r[0][1] > 1.6: bad += 1
			print("%-11s %3d km/h  yaw %.2f  overshoot %.2f  ang acc %.1f  tyre %.2f  radius %.1f m  roll %.1f / %.1f  symmetric %s" % [id, kmh, r[0][0], r[0][1], r[0][2], r[0][3], r[0][4], r[0][5], r[1][5], sym])
	var v := Vehicle.new().setup("mynah"); add_child(v); v.snap_to(Vector3(-9000, 0, 0), 0.0); v.driven = true; var p := Person.new(); v.driver = p; v.speed = 15.0; var off := 0; var lit := []
	for f in 240: v.brake = 1.0; await get_tree().physics_frame; if f > 3 and not v.brake_on and v.speed >= -0.2: off += 1
	lit.append(["brake to stop, frames off", off]); v.brake = 0.0; for f in 30: await get_tree().physics_frame
	lit.append(["released", v.brake_on]); v.handbrake = true; for f in 5: await get_tree().physics_frame
	lit.append(["hand brake at rest", v.brake_on]); v.handbrake = false; v.speed = 14.0; for f in 40: v.throttle = 0.5; await get_tree().physics_frame
	lit.append(["driving", v.brake_on]); v.handbrake = true; v.steer_in = 1.0; var mt := 0.0; for f in 70: await get_tree().physics_frame; mt = maxf(mt, v.tyre)
	lit.append(["drift tyre sound", snappedf(mt, 0.01)]); print(lit); print("problems ", bad); p.free(); get_tree().quit()
