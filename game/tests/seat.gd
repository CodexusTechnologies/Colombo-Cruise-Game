extends Node3D
func _ready() -> void:
	for sex in ["male", "female"]:
		for id in Catalog.VEHICLES:
			var v := Vehicle.new().setup(id, {}); v.remote = true; add_child(v); var p := Person.new(); p.look.sex = sex; v.body.add_child(p); p.position = v.seat_pos(); p.sit = 1.0; v.board(p); for i in 4: await get_tree().process_frame
			var h := p.skel.global_transform * p.skel.get_bone_global_pose(p.skel.find_bone("head")).origin
			print("%s %s head %.2f z %.2f top %.2f roof %.2f seat %s" % [sex, id, h.y, h.z, h.y + p._info[sex].top - p._info[sex].head[1], v.info.size[1], v.seat_pos()]); v.queue_free()
	get_tree().quit()
