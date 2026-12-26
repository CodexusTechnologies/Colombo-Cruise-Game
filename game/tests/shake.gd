extends Node
## Drives with an uneven frame rate and measures how much the car jitters on screen.
var m; var log := []; var rec := false
func _ready() -> void:
	process_priority = 1000
	Profile.file = "user://dev_profile.json"; Profile.d = Profile.fresh(); Profile.roll_daily(); Profile.d.first = false; m = load("res://scenes/main.tscn").instantiate(); add_child(m)
	while not m.acts or m.ui.load_c and is_instance_valid(m.ui.load_c): await get_tree().process_frame
	m.start_game(); m.traffic.set_process(false); m.traffic.clear()
	for id in ["mynah", "comet", "punchi_tuk", "monsoon", "cityline"]:
		Profile.d.vehicles[id] = {"paint": "c8102e", "finish": 0, "rim": "9ea3aa"}; Profile.d.current = id; m.spawn_at(City.ll(6.9128, 79.8477)); 
		if not m.in_car: m.sit_in()
		m.yaw = m.car.rotation.y; m.look_t = 9.0; log.clear(); rec = false; Input.action_press("gas")
		for i in 260: OS.delay_usec(randi_range(1000, 22000)); await get_tree().process_frame
		rec = true
		for i in 240: OS.delay_usec(randi_range(1000, 22000)); await get_tree().process_frame
		rec = false; Input.action_release("gas"); var s := Vector3.ZERO; var wst := 0.0
		for i in range(2, log.size()): var a: Vector3 = log[i] - 2.0 * log[i - 1] + log[i - 2]; s += a.abs(); wst = maxf(wst, a.length())
		s /= log.size(); print("%s speed %.1f jitter mm side %.2f up %.2f along %.2f worst %.1f" % [id, m.car.speed * 3.6, s.x * 1000, s.y * 1000, s.z * 1000, wst * 1000])
	get_tree().quit()
func _process(_dt: float) -> void:
	if rec: log.append(m.cam.global_transform.affine_inverse() * m.car.body.global_position)
