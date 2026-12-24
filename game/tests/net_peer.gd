extends Node
## Two process LAN check. args: host | join
var m
func _ready() -> void:
	var host := OS.get_cmdline_user_args().has("host"); Profile.file = "user://net_%s.json" % ("a" if host else "b"); Profile.d = Profile.fresh(); Profile.roll_daily(); Profile.d.first = false; Profile.d.name = "Nimal" if host else "Kavindi"
	if host: Profile.d.vehicles["punchi_tuk"] = {"paint": "c8102e", "finish": 0, "rim": "9ea3aa"}; Profile.d.current = "punchi_tuk"
	m = load("res://scenes/main.tscn").instantiate(); add_child(m); while not m.acts or m.acts.marks.size() < 20: await get_tree().process_frame
	var tag := "HOST " if host else "JOIN "; Net.chat.connect(func(f, t, s): print(tag, "chat [", f, "] ", t)); Net.status.connect(func(t, s): print(tag, "status ", s, ": ", t)); Net.event.connect(func(e): print(tag, "event ", e))
	var ev := {}
	if host: Net.host("Sunday Cruise"); m.start_game(); m.sky.hour = 15.0
	else:
		Net.listen(true); var n := 0; while Net.sessions.is_empty() and n < 600: await get_tree().process_frame; n += 1
		print(tag, "found ", Net.sessions); if Net.sessions.is_empty(): get_tree().quit(1); return
		Net.join(Net.sessions.keys()[0]); while Net.state != "online": await get_tree().process_frame
		m.start_game()
	m.traffic.set_process(false); var T0 := Time.get_ticks_msec(); var said := false; var started := false; var spoke := false
	while Time.get_ticks_msec() - T0 < (26000 if host else 30000):
		await get_tree().process_frame; var s := (Time.get_ticks_msec() - T0) / 1000.0
		if s > 4 and not said: said = true; Net.say("Hello from " + Profile.d.name)
		if s > 5 and s < 8 and not host and Engine.get_process_frames() % 4 == 0: var b := PackedByteArray(); b.resize(800); b.fill(140); Net._voice.rpc(b); if not spoke: spoke = true; m.emote("wave")
		if s > 6 and s < 6.05: for id in m.remotes: print(tag, "sees ", Net.players[id].name, " car ", m.remotes[id].car.id, " at ", m.remotes[id].p.global_position.round(), " me ", m.player_pos().round(), " hour ", snappedf(m.sky.hour, 0.1), " emote ", m.remotes[id].p.emote, " talking ", Net.is_talking(id) or Net.talking.has(id))
		if host and s > 8 and not started: started = true; Net.start_event({"kind": "race", "id": "galle_sprint"})
		if s > 13 and s < 13.05: print(tag, "race on ", m.acts.cur.get("name", "none"), " in car ", m.in_car, " remote inside ", m.remotes.values().map(func(r): return r.inside))
		if s > 14 and s < 14.05 and not m.acts.cur.is_empty(): m.acts.cur.i = m.acts.cur.cp.size() - 1; var c: Vector2 = m.acts.cur.cp[-1]; m.car.global_position = Vector3(c.x, 0, c.y)
	print(tag, "ping ", Net.pings, " voices ", Net._voices.size(), " done"); get_tree().quit()
