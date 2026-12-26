class_name Boarding
## Getting in and out of vehicles, step by step: reach for the handle, open the
## door, one foot in, sit, second foot in, close the door. Works for drivers and
## passengers in cars, tuk tuks, buses and on motorcycles.

static func spot(v: Vehicle, pas := false) -> Vector3: var e: Array = v.info.pexit if pas and v.info.has("pexit") else v.info.exit; return Vector3(e[0], 0, e[2])
static func seat(v: Vehicle, pas := false) -> Vector3: return v.pseat_pos() if pas and v.info.has("pseat") else v.seat_pos()
static func side(v: Vehicle, pas := false) -> float: return signf(spot(v, pas).x)

## runs f with a value from 0 to 1 for secs seconds
static func over(n: Node, secs: float, f: Callable) -> void:
	var t := 0.0
	while t < secs:
		if not is_instance_valid(n) or not n.is_inside_tree(): return
		f.call(t / secs); await n.get_tree().process_frame
		if not is_instance_valid(n): return
		t += n.get_process_delta_time()
	f.call(1.0)
static func ease_k(k: float, a := 0.0, b := 1.0) -> float: return smoothstep(a, b, k)
static func arc(a: Vector3, b: Vector3, k: float, h: float) -> Vector3: var o := a.lerp(b, k); o.y += sin(k * PI) * h; return o
## where a foot rests in the vehicle, in the space of the body
static func foot_in(v: Vehicle, at: Vector3, s: float, cfg: Dictionary) -> Vector3: var f: Vector3 = cfg.feet; return at + Vector3(-s * f.x, f.y - 0.07, -f.z)

## a path on foot that goes round the vehicle instead of through it
static func path(v: Vehicle, from: Vector3, pas := false) -> Array:
	var a := v.to_local(from); a.y = 0.0; var b := spot(v, pas); var o := []; var hw := float(v.info.size[0]) * 0.5 + 0.45; var hl := float(v.info.size[2]) * 0.5 + 0.5
	if a.x * signf(b.x) < hw - 0.1:   # wrong side or right in front
		var z := hl if absf(a.z - hl) + absf(b.z - hl) < absf(a.z + hl) + absf(b.z + hl) else -hl
		if absf(a.x) < hw + 0.3 and absf(a.z) < hl or a.x * signf(b.x) < 0.0: if absf(a.z) < hl: o.append(Vector3(signf(a.x if absf(a.x) > 0.1 else -b.x) * maxf(absf(a.x), hw), 0, z))
		o.append(Vector3(b.x, 0, z))
	o.append(b); return o.map(func(q): return v.to_global(q))
static func walk(mover: Node3D, p: Person, pts: Array, pace := 1.45) -> void:
	for i in pts.size():
		var guard := 0.0
		while is_instance_valid(mover) and mover.is_inside_tree() and guard < 12.0:
			var dt := mover.get_process_delta_time(); guard += dt; var d: Vector3 = pts[i] - mover.global_position; d.y = 0.0; var l := d.length(); var stop := 0.04 if i == pts.size() - 1 else 0.35
			if l < stop: break
			var v := minf(pace, maxf(0.5, l * 3.0)) if i == pts.size() - 1 else pace; mover.global_position += d / l * minf(l, v * dt); mover.global_position.y = City.height(mover.global_position.x, mover.global_position.z); mover.global_rotation.y = lerp_angle(mover.global_rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 9.0)); p.speed = v; await mover.get_tree().process_frame
	if is_instance_valid(p): p.speed = 0.0

## p must already be a child of v.body when this starts
static func enter(p: Person, v: Vehicle, pas := false) -> void:
	var S := spot(v, pas); var at := seat(v, pas); var sd := side(v, pas); var gy := City.height(v.to_global(S).x, v.to_global(S).z); S.y = gy; var cfg := v.seat_cfg(pas); p.seat_cfg = cfg; p.fit = v.fit_k(); var kind: String = v.info.kind; var car := kind == "car"; var door := v.door_of(pas)
	var inn := "L" if sd > 0.0 else "R"; var out := "R" if sd > 0.0 else "L"; var si := 1.0 if inn == "L" else -1.0; var y0 := p.rotation.y; var face := sd * PI * 0.5; var p0 := p.position
	if car and door:
		var hd := v.handle_of(pas)
		await over(p, 0.42, func(k): p.position = p0.lerp(S, ease_k(k)); p.rotation.y = lerp_angle(y0, face - sd * 0.35, ease_k(k)); p.reach["hand." + out] = [hd, ease_k(k, 0.25, 1.0)])
		if not is_instance_valid(v) or not is_instance_valid(p): return
		Sfx.play_at("door", v.to_global(S), 0.6)
		await over(p, 0.55, func(k): v.open_door(pas, ease_k(k)); p.reach["hand." + out] = [v.handle_now(pas), 1.0 - ease_k(k, 0.8, 1.0)]; p.position = S + Vector3(sd * 0.10 * ease_k(k), 0, 0.10 * ease_k(k)); p.rotation.y = lerp_angle(face - sd * 0.35, sd * 0.55, ease_k(k, 0.35, 1.0)))
	else: await over(p, 0.3, func(k): p.position = p0.lerp(S, ease_k(k)); p.rotation.y = lerp_angle(y0, 0.0 if kind != "tuk" else sd * 0.5, ease_k(k)))
	var a := p.position; var ya := p.rotation.y; var L0 := {}
	for s in ["L", "R"]: L0[s] = a + Vector3((-0.10 if s == "L" else 0.10), 0.0, 0.0)
	var h := 0.22 if car else (0.30 if kind == "tuk" else 0.25); var first := inn; var last := out
	if kind == "bike": first = "R"; last = "L"   # from the left, the right leg swings over
	var F1 := foot_in(v, at, 1.0 if first == "L" else -1.0, cfg); var F2 := foot_in(v, at, 1.0 if last == "L" else -1.0, cfg)
	await over(p, 1.35 if kind != "bus" else 1.7, func(k):
		var m := ease_k(k, 0.18, 0.80); p.position = Vector3(lerpf(a.x, at.x, m), lerpf(a.y, at.y, ease_k(k, 0.25, 0.86)), lerpf(a.z, at.z, ease_k(k, 0.10, 0.75))); p.rotation.y = lerp_angle(ya, 0.0, ease_k(k, 0.05, 0.62)); p.sit = ease_k(k, 0.18, 0.90)
		p.duck = sin(clampf((k - 0.05) / 0.85, 0.0, 1.0) * PI) * (1.0 if car else 0.45 if kind == "tuk" else 0.15)
		if kind == "bike":
			var kk := ease_k(k, 0.08, 0.72); var top := at + Vector3(0.0, 0.24, 0.62); p.reach["foot.R"] = [L0.R.lerp(top, ease_k(kk, 0.0, 0.5)).lerp(F1, ease_k(kk, 0.5, 1.0)), 1.0 - ease_k(k, 0.92, 1.0)]; p.reach["foot.L"] = [Vector3(-0.34, gy, at.z - 0.10).lerp(L0.L, 1.0 - ease_k(k, 0.0, 0.3)), 1.0]; p.duck = 0.5 * sin(kk * PI)
		else:
			p.reach["foot." + first] = [arc(L0[first], F1, ease_k(k, 0.0, 0.42), h), 1.0 - ease_k(k, 0.94, 1.0)]; p.reach["foot." + last] = [arc(L0[last], F2, ease_k(k, 0.55, 0.98), h), 1.0 - ease_k(k, 0.98, 1.0)]
		if car: p.reach["hand." + out] = [Vector3(sd * (float(v.info.size[0]) * 0.5 - 0.10), at.y + 0.42, at.z - 0.25), sin(clampf(k * 1.1, 0.0, 1.0) * PI) * 0.8])
	if not is_instance_valid(v) or not is_instance_valid(p): return
	p.duck = 0.0
	if car and door:
		var pull := func() -> Vector3: return v.handle_now(pas, true)
		await over(p, 0.30, func(k): p.reach["hand." + out] = [pull.call(), ease_k(k)])
		await over(p, 0.34, func(k): v.open_door(pas, 1.0 - ease_k(k)); p.reach["hand." + out] = [pull.call(), 1.0])
		if not is_instance_valid(v) or not is_instance_valid(p): return
		Sfx.play_at("door", v.to_global(S), 0.8); await over(p, 0.25, func(k): p.reach["hand." + out] = [pull.call(), 1.0 - ease_k(k)])
	if not is_instance_valid(v) or not is_instance_valid(p): return
	p.position = at; p.rotation = Vector3.ZERO; p.sit = 1.0
	if kind != "bike": p.reach.clear()
	else: p.reach.erase("foot.R")

static func leave(p: Person, v: Vehicle, pas := false) -> void:
	var S := spot(v, pas); var at := p.position; var sd := side(v, pas); S.y = City.height(v.to_global(S).x, v.to_global(S).z); var gy := S.y; var cfg := v.seat_cfg(pas); var kind: String = v.info.kind; var car := kind == "car"; var door := v.door_of(pas); var inn := "L" if sd > 0.0 else "R"; var out := "R" if sd > 0.0 else "L"
	if car and door:
		await over(p, 0.25, func(k): p.reach["hand." + out] = [v.handle_now(pas, true), ease_k(k)])
		if not is_instance_valid(v) or not is_instance_valid(p): return
		Sfx.play_at("door", v.to_global(S), 0.6); await over(p, 0.42, func(k): v.open_door(pas, ease_k(k)); p.reach["hand." + out] = [v.handle_now(pas, true), 1.0 - ease_k(k, 0.75, 1.0)])
	var E := S + Vector3(sd * 0.08, 0, 0.12); var first := out; var last := inn; if kind == "bike": first = "R"; last = "L"
	var F1 := foot_in(v, at, 1.0 if first == "L" else -1.0, cfg); var F2 := foot_in(v, at, 1.0 if last == "L" else -1.0, cfg); var G1 := E + Vector3(-0.10 if first == "L" else 0.10, 0, -0.05); var G2 := E + Vector3(-0.10 if last == "L" else 0.10, 0, 0.0); var yw := -sd * 0.7 if kind != "bike" else 0.0
	await over(p, 1.2 if kind != "bus" else 1.7, func(k):
		var m := ease_k(k, 0.22, 0.88); p.position = Vector3(lerpf(at.x, E.x, m), lerpf(at.y, E.y, ease_k(k, 0.20, 0.92)), lerpf(at.z, E.z, m)); p.rotation.y = yw * ease_k(k, 0.0, 0.5); p.sit = 1.0 - ease_k(k, 0.20, 0.90); p.duck = sin(clampf((k - 0.05) / 0.85, 0.0, 1.0) * PI) * (0.95 if car else 0.4 if kind == "tuk" else 0.15)
		if kind == "bike": var kk := ease_k(k, 0.10, 0.85); var top := at + Vector3(0.0, 0.24, 0.62); p.reach["foot.R"] = [F1.lerp(top, ease_k(kk, 0.0, 0.5)).lerp(G1, ease_k(kk, 0.5, 1.0)), 1.0 - ease_k(k, 0.94, 1.0)]; p.reach["foot.L"] = [Vector3(-0.34, gy, at.z - 0.10).lerp(G2, ease_k(k, 0.8, 1.0)), 1.0 - ease_k(k, 0.94, 1.0)]
		else: p.reach["foot." + first] = [arc(F1, G1, ease_k(k, 0.0, 0.42), 0.2), 1.0 - ease_k(k, 0.94, 1.0)]; p.reach["foot." + last] = [arc(F2, G2, ease_k(k, 0.50, 0.95), 0.2), 1.0 - ease_k(k, 0.95, 1.0)])
	if not is_instance_valid(v) or not is_instance_valid(p): return
	p.duck = 0.0; p.sit = 0.0; p.reach.erase("foot.L"); p.reach.erase("foot.R")
	if car and door:
		var y1 := p.rotation.y; await over(p, 0.30, func(k): p.rotation.y = lerp_angle(y1, sd * 0.9, ease_k(k)); p.reach["hand." + out] = [v.handle_now(pas), ease_k(k)])
		await over(p, 0.36, func(k): v.open_door(pas, 1.0 - ease_k(k)); p.reach["hand." + out] = [v.handle_now(pas), 1.0])
		if not is_instance_valid(v) or not is_instance_valid(p): return
		Sfx.play_at("door", v.to_global(S), 0.8); await over(p, 0.2, func(k): p.reach["hand." + out] = [v.handle_now(pas), 1.0 - ease_k(k)])
	p.reach.clear()
