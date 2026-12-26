class_name MiniGame
extends VBoxContainer
## Ten short hands on tasks used by the careers. Each one ends with a score from 0 to 1.
signal finished(score: float)
const NAME := {"wires": ["Wire repair", "Touch a wire, then the socket with the same colour"], "place": ["Media plan", "Touch an advert, then the place where its audience is"], "blend": ["Juice bar", "Fill the jug as the card says, then stop the blender in the bright zone"], "style": ["Personal styling", "Build the outfit from the wish"], "plant": ["Plant care", "Keep all three needles in the green zone until the ring is full"], "sort": ["News desk", "Send each headline to the right page"], "route": ["Robot school", "Write the steps, then press Run"], "repair": ["Repair bench", "Watch the order, then repeat it"], "paint": ["Colour lab", "Mix until both cars look the same"], "network": ["Network desk", "Turn the tiles until every screen is lit"]}
var kind := ""; var level := 1; var done := false; var miss := 0; var t := 0.0; var tick: Callable; var rng := RandomNumberGenerator.new(); var box: VBoxContainer; var foot: Label
static func make(k: String, lv: int) -> MiniGame: var m := MiniGame.new(); m.kind = k; m.level = clampi(lv, 1, 5); return m
func _ready() -> void:
	rng.randomize(); add_theme_constant_override("separation", 16); box = Ui.v(16); Ui.grow(box, true); box.alignment = BoxContainer.ALIGNMENT_CENTER; add_child(box); foot = Ui.label("", 20, Ui.GOLD); foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(foot); call("_" + kind)
func _process(dt: float) -> void: t += dt; if tick.is_valid() and not done: tick.call(dt)
func end(score: float) -> void:
	if done: return
	done = true; var s := clampf(score, 0.15, 1.0); foot.text = "Excellent work" if s > 0.85 else ("Good job" if s > 0.55 else "Done. Practice makes it better"); Sfx.ui("reward" if s > 0.5 else "check"); await get_tree().create_timer(0.9 if not Config.shot else 0.01).timeout; finished.emit(s)
func wrong(m := "Not that one") -> void: miss += 1; foot.text = m; Sfx.ui("fail")
func row(par: Control, g := 14) -> HBoxContainer: var h := Ui.h(g); h.alignment = BoxContainer.ALIGNMENT_CENTER; par.add_child(h); return h

## ---- pairs: wires and media plan ----
func _pairs(L: Array, R: Array, paint: bool) -> void:
	var h := row(box, 150); var a := Ui.v(14); var b := Ui.v(14); h.add_child(a); h.add_child(b); var sel := [-1]; var left := [L.size()]; var order := range(L.size()); order.shuffle(); var lb := []; var links := []; var rb := {}
	var line := Control.new(); line.set_anchors_preset(PRESET_FULL_RECT); line.mouse_filter = MOUSE_FILTER_IGNORE; line.top_level = false; h.add_child(line); line.custom_minimum_size = Vector2.ZERO
	line.draw.connect(func():
		for q in links:
			var p: Vector2 = q[0].get_global_rect().position + Vector2(q[0].size.x, q[0].size.y / 2) - line.global_position; var e: Vector2 = q[1].get_global_rect().position + Vector2(0, q[1].size.y / 2) - line.global_position; var pts := PackedVector2Array()
			for i in 25: var k := i / 24.0; pts.append(Vector2(lerpf(p.x, e.x, k), lerpf(p.y, e.y, smoothstep(0.0, 1.0, k)) + sin(k * PI) * 18.0))
			line.draw_polyline(pts, Color(0, 0, 0, 0.5), 13, true); line.draw_polyline(pts, q[2], 8, true))
	for i in L.size():
		var col: Color = L[i][1]; var x := Ui.button(L[i][0], func(): sel[0] = i; for j in lb.size(): Ui.paint(lb[j], 3 if j == i else 0), 0, 22, 300 if not paint else 190, "bolt" if paint else "ad"); x.add_theme_color_override("icon_normal_color", col); a.add_child(x); lb.append(x)
	for i in order:
		var col2: Color = L[i][1]; var y := Ui.button(R[i], func():
			if sel[0] < 0: foot.text = "Choose from the left side first"; return
			if sel[0] != i: wrong(); return
			links.append([lb[i], rb[i], col2]); line.queue_redraw(); Ui.disable(lb[i], true); Ui.disable(rb[i], true); sel[0] = -1; left[0] -= 1; foot.text = "Connected"; Sfx.ui("check"); if left[0] == 0: end(1.0 - miss * 0.18), 0, 22, 330 if not paint else 190, "network" if paint else "pin"); y.add_theme_color_override("icon_normal_color", col2 if paint else Ui.INK); b.add_child(y); rb[i] = y
func _wires() -> void:
	var c := [["Red", Color("ff4d4d")], ["Blue", Color("4da3ff")], ["Yellow", Color("ffd43b")], ["Green", Color("51e07a")], ["Violet", Color("b58aff")], ["White", Color("ffffff")]]; c.shuffle(); c = c.slice(0, mini(6, 3 + level)); _pairs(c, c.map(func(q): return q[0] + " socket"), true)
func _place() -> void:
	var A := [["Running shoes and active wear", "Marine Drive joggers", Color("ff5a36")], ["Family electric car", "School gate at noon", Color("35f0d0")], ["Ice cold mango juice", "Galle Face kite flyers", Color("ffc23d")], ["New smart phone", "University bus stop", Color("7a5cff")], ["Garden soil and pots", "Sunday plant market", Color("7df0a0")], ["Weekend newspaper", "Railway station morning", Color("ff5c8a")]]; A.shuffle(); A = A.slice(0, mini(6, 3 + level)); _pairs(A.map(func(q): return [q[0], q[2]]), A.map(func(q): return q[1]), false)

## ---- juice ----
func _blend() -> void:
	var F := [["Mango", 7, Color("ffb02e")], ["Pineapple", 8, Color("ffe14d")], ["Watermelon", 9, Color("ff5c6c")], ["Orange", 10, Color("ff8a1e")], ["Grapes", 11, Color("8a4bd0")], ["Avocado", 12, Color("9ccc4f")]]; F.shuffle(); F = F.slice(0, 3); var want := [rng.randi_range(1, 3), rng.randi_range(1, 2), rng.randi_range(1, 1 + level / 2)]; var have := [0, 0, 0]
	var card := Ui.label("Recipe     " + "     ".join(range(3).map(func(i): return "%s x %d" % [F[i][0], want[i]])), 24, Ui.GOLD, Ui.F_BOLD); card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(card); var h := row(box, 40); var fr := Ui.v(12); h.add_child(fr); var jug := Control.new(); jug.custom_minimum_size = Vector2(230, 300); h.add_child(jug); var spin := [false, 0.0, 0.0]
	jug.draw.connect(func():
		var y := 285.0; for i in 3: var hh: float = have[i] * 34.0; jug.draw_rect(Rect2(30, y - hh, 170, hh), F[i][2] if not spin[0] else F[0][2].lerp(F[1][2], 0.5)); y -= hh
		jug.draw_polyline(PackedVector2Array([Vector2(22, 10), Vector2(30, 288), Vector2(200, 288), Vector2(208, 10)]), Color(1, 1, 1, 0.85), 5, true); jug.draw_arc(Vector2(212, 130), 46, -PI / 2, PI / 2, 24, Color(1, 1, 1, 0.7), 6, true); if spin[0]: for i in 5: jug.draw_arc(Vector2(115, 270 - i * 30), 60 - i * 6, t * 14 + i, t * 14 + i + 2.4, 14, Color(1, 1, 1, 0.5), 3, true))
	var gauge := Control.new(); gauge.custom_minimum_size = Vector2(420, 44); gauge.visible = false; var zone := rng.randf_range(0.45, 0.8); gauge.draw.connect(func(): gauge.draw_rect(Rect2(0, 12, 420, 20), Color(1, 1, 1, 0.14)); gauge.draw_rect(Rect2(420 * (zone - 0.07), 8, 420 * 0.14, 28), Ui.CYAN); gauge.draw_rect(Rect2(420 * float(spin[1]) - 3, 2, 6, 40), Color.WHITE))
	for i in 3: var b := Ui.button("Add " + F[i][0], func(): have[i] += 1; jug.queue_redraw(); Sfx.ui("click"); if have[i] > want[i]: wrong("Too much " + F[i][0].to_lower()); have[i] = want[i], 0, 22, 240, "juice"); b.add_theme_color_override("icon_normal_color", F[i][2]); fr.add_child(b)
	var go := Ui.button("Blend", func(): pass, 1, 26, 260, "play"); go.pressed.connect(func():
		if not spin[0]:
			if have != want: wrong("The jug does not match the card yet"); return
			spin[0] = true; gauge.visible = true; go.text = "Stop"
		else: end(1.0 - maxf(0.0, absf(spin[1] - zone) - 0.05) * 2.2 - miss * 0.12))
	box.add_child(gauge); gauge.size_flags_horizontal = SIZE_SHRINK_CENTER; go.size_flags_horizontal = SIZE_SHRINK_CENTER; box.add_child(go); tick = func(dt): if spin[0]: spin[2] += dt * (0.55 + 0.12 * level); spin[1] = pingpong(spin[2], 1.0); gauge.queue_redraw(); jug.queue_redraw()

## ---- styling ----
func _style() -> void:
	var W := [["A calm evening by the sea. Something dark green, light linen below", "v_polo", "v_linen"], ["Game day with friends. The sky blue jersey and light denim", "v_jersey", "v_wash"], ["City night out. All black print tee and lilac trousers", "v_bloom", "v_lilac"], ["Training before work. The active tank and track pants", "v_tank", "v_track"], ["Smart coffee meeting. Pinstripes and tailored trousers", "v_pinstripe", "trousers"], ["Cosy weekend. The pink sweatshirt with blue jeans", "v_blush", "jeans"]]; var w: Array = W[rng.randi() % W.size()]; var lk := Profile.look(); lk.top = "tshirt"; lk.top_c = "f2f2ef"; lk.bot = "shorts"; lk.sex = "female" if rng.randf() < 0.5 else "male"; lk.hairstyle = "long" if lk.sex == "female" else "short"; lk.hat = "none_hat"
	var q := Ui.label("\u201c" + w[0] + "\u201d", 24, Ui.GOLD); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(q); var h := row(box, 26); Ui.grow(h, true); var pv := Preview.new(); pv.custom_minimum_size = Vector2(320, 380); Ui.grow(pv, true); h.add_child(pv); pv.show_person(Profile.resolve(lk)); var v := Ui.v(10); h.add_child(v)
	for sl in [["top", w[1], "Top"], ["bot", w[2], "Below"]]:
		v.add_child(Ui.label(sl[2], 18, Ui.DIM)); var ops: Array = Catalog.CLOTHES.keys().filter(func(k): return Catalog.CLOTHES[k].slot == sl[0] and k != sl[1] and (k.begins_with("v_") or k in ["trousers", "jeans"])); ops.shuffle(); ops = ops.slice(0, 2 + mini(level, 2)); ops.append(sl[1]); ops.shuffle(); var bs := []
		for o in ops: var b := Ui.button(Catalog.CLOTHES[o].name, func(): lk[sl[0]] = o; pv.show_person(Profile.resolve(lk)); for j in bs.size(): Ui.paint(bs[j], 3 if ops[j] == o else 0), 0, 19, 300, "shirt" if sl[0] == "top" else "hanger"); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(b); bs.append(b)
	v.add_child(Ui.gap(6)); v.add_child(Ui.button("Show the client", func(): end(0.2 + 0.4 * float(lk.top == w[1]) + 0.4 * float(lk.bot == w[2])), 1, 23, 300, "check"))

## ---- plant care ----
func _plant() -> void:
	var v := [0.2, 0.35, 0.25]; var hold := [0.0]; var names := ["Water", "Light", "Soil food"]; var ic := ["rain", "day", "leaf"]; var h := row(box, 40); var pic := Control.new(); pic.custom_minimum_size = Vector2(260, 320); h.add_child(pic); var good := func(i): return v[i] > 0.52 and v[i] < 0.80
	pic.draw.connect(func():
		var ok := 0; for i in 3: ok += int(good.call(i))
		var k: float = 0.55 + 0.45 * hold[0]; pic.draw_colored_polygon(PackedVector2Array([Vector2(70, 240), Vector2(190, 240), Vector2(175, 312), Vector2(85, 312)]), Color("c4623a")); pic.draw_rect(Rect2(62, 228, 136, 18), Color("d97a4e")); pic.draw_line(Vector2(130, 230), Vector2(130 + sin(t) * 5, 230 - 150 * k), Color("4f8a3a"), 7, true)
		for i in 9: var a := -PI / 2 + (i - 4) * 0.36; var o := Vector2(130 + sin(t) * 4 * i / 9.0, 230 - (30 + i * 13.0) * k); var d := Vector2(cos(a) * (1 if i % 2 else -1), -0.4).normalized(); var n := Vector2(-d.y, d.x); var L := 52.0 * k; pic.draw_colored_polygon(PackedVector2Array([o, o + d * L * 0.5 + n * 13 * k, o + d * L, o + d * L * 0.5 - n * 13 * k]), Color("8a7a3a").lerp(Color("5fc34f"), ok / 3.0)))
	var m := Ui.v(18); m.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(m); var gs := []
	for i in 3:
		var r := Ui.h(14); m.add_child(r); var g := Control.new(); g.custom_minimum_size = Vector2(300, 44); r.add_child(g); gs.append(g); g.draw.connect(func(): g.draw_rect(Rect2(0, 14, 300, 16), Color(1, 1, 1, 0.13)); g.draw_rect(Rect2(156, 12, 84, 20), Color("51e07a")); g.draw_rect(Rect2(300 * float(v[i]) - 4, 4, 8, 36), Color.WHITE if good.call(i) else Ui.CORAL)); r.add_child(Ui.button(names[i], func(): v[i] = minf(1.0, v[i] + 0.13); Sfx.ui("click"), 0, 20, 180, ic[i]))
	var rg := Bits.make("ring", Vector2(110, 110)); rg.tone = Ui.CYAN; h.add_child(rg); tick = func(dt):
		var all := true; for i in 3: v[i] = maxf(0.0, v[i] - dt * (0.055 + 0.012 * level + 0.012 * i)); all = all and good.call(i); gs[i].queue_redraw()
		hold[0] = clampf(hold[0] + dt * (0.22 if all else -0.05), 0.0, 1.0); rg.goal = hold[0]; rg.text = "%d" % int(hold[0] * 100); pic.queue_redraw(); if hold[0] >= 1.0: end(1.0 - maxf(0.0, t - 16.0) * 0.02)

## ---- news desk ----
func _sort() -> void:
	var H := [["Rain expected along the coast this evening", 0], ["Harbour bridge gets new lights", 0], ["Bus route 138 adds ten morning trips", 0], ["Island eleven wins by four wickets", 1], ["Young swimmer breaks the national record", 1], ["Marine Drive marathon opens for entries", 1], ["Tea exports climb for the third month", 2], ["CT Motors opens a second paint studio", 2], ["Small shops move to digital payments", 2], ["Drum festival returns to Independence Square", 3], ["New novel tells the story of Beira Lake", 3], ["Museum opens the restored mask gallery", 3]]; H.shuffle(); H = H.slice(0, 5 + level); var i := [0]; var ok := [0]
	var card := Ui.panel(30); card.custom_minimum_size = Vector2(720, 150); card.size_flags_horizontal = SIZE_SHRINK_CENTER; box.add_child(card); var l := Ui.label("", 30, Ui.INK, Ui.F_BOLD); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; card.add_child(l); var show := func(): l.text = H[i[0]][0]; foot.text = "%d of %d" % [i[0] + 1, H.size()]; Ui.pop(card)
	var h := row(box)
	for k in 4: h.add_child(Ui.button(["City", "Sport", "Business", "Culture"][k], func():
		if i[0] >= H.size(): return
		if H[i[0]][1] == k: ok[0] += 1; Sfx.ui("check")
		else: wrong()
		i[0] += 1; if i[0] >= H.size(): end(float(ok[0]) / H.size())
		else: show.call(), 0, 24, 190, ["map", "trophy", "bank", "book"][k]))
	show.call()

## ---- robot school ----
func _route() -> void:
	var W := 7; var Hh := 5; var wall := {}; var st := Vector2i(0, rng.randi() % Hh); var goal := Vector2i(W - 1, rng.randi() % Hh); var D := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for _i in 200:   # random walls that always leave a way
		wall = {}; for n in 6 + level * 2: var c := Vector2i(rng.randi() % W, rng.randi() % Hh); if c != st and c != goal: wall[c] = true
		var seen := {st: true}; var q := [st]; while q.size(): var c: Vector2i = q.pop_front(); for d in D: var e: Vector2i = c + d; if e.x >= 0 and e.y >= 0 and e.x < W and e.y < Hh and not wall.has(e) and not seen.has(e): seen[e] = true; q.append(e)
		if seen.has(goal): break
	var pos := [Vector2(st), Vector2(st)]; var prog := []; var run := [-1, 0.0]; var S := 62.0; var g := Control.new(); g.custom_minimum_size = Vector2(W * S, Hh * S); g.size_flags_horizontal = SIZE_SHRINK_CENTER; box.add_child(g)
	g.draw.connect(func():
		for x in W: for y in Hh: var c := Vector2i(x, y); var r := Rect2(x * S + 2, y * S + 2, S - 4, S - 4); g.draw_style_box(Ui.box(Color("6b4bd0") if wall.has(c) else Color(1, 1, 1, 0.09), 10, Color.TRANSPARENT, 0, 0), r)
		var gc := (Vector2(goal) + Vector2(0.5, 0.5)) * S; g.draw_circle(gc, 22 + 2 * sin(t * 5), Color(Ui.CYAN, 0.35)); g.draw_texture_rect(Ui.icon("bolt"), Rect2(gc - Vector2(17, 17), Vector2(34, 34)), false, Ui.GOLD); var pc: Vector2 = (pos[0] + Vector2(0.5, 0.5)) * S; g.draw_circle(pc, 25, Ui.CORAL); g.draw_texture_rect(Ui.icon("robot"), Rect2(pc - Vector2(18, 18), Vector2(36, 36)), false, Color.WHITE))
	var pl := Ui.h(5); pl.custom_minimum_size.y = 40; pl.alignment = BoxContainer.ALIGNMENT_CENTER; box.add_child(pl); var redo := func():
		for c in pl.get_children(): c.queue_free()
		for k in prog.size(): var p := Ui.pic("arrow", 28, Ui.GOLD if k == run[0] else Ui.INK); p.pivot_offset = Vector2(14, 14); p.rotation = [-PI / 2, 0.0, PI / 2, PI][prog[k]]; var hold := Control.new(); hold.custom_minimum_size = Vector2(30, 30); hold.add_child(p); pl.add_child(hold)
	var h := row(box, 10); for k in 4: h.add_child(Ui.button(["Up", "Right", "Down", "Left"][k], func(): if run[0] < 0 and prog.size() < 22: prog.append(k); redo.call(), 0, 20, 110))
	h.add_child(Ui.button("Undo", func(): if run[0] < 0 and prog.size(): prog.pop_back(); redo.call(), 0, 20, 110, "refresh")); h.add_child(Ui.button("Run", func(): if run[0] < 0 and prog.size(): run[0] = 0; run[1] = 0.0; pos[0] = Vector2(st); pos[1] = Vector2(st), 1, 22, 130, "play"))
	tick = func(dt):
		g.queue_redraw(); if run[0] < 0: return
		run[1] += dt * 4.0; var d: Vector2 = Vector2(D[prog[run[0]]]); pos[0] = pos[1] + d * minf(run[1], 1.0)
		if run[1] >= 1.0:
			pos[1] += d; run[1] = 0.0; run[0] += 1; Sfx.ui("hover"); var c := Vector2i(pos[1]); var out: bool = c.x < 0 or c.y < 0 or c.x >= W or c.y >= Hh or wall.has(c)
			if c == goal: run[0] = -1; end(1.0 - miss * 0.2)
			elif out or run[0] >= prog.size(): run[0] = -1; pos = [Vector2(st), Vector2(st)]; wrong("The robot is back at the start. Check your steps")
			redo.call()

## ---- repair bench ----
func _repair() -> void:
	var parts := [["Screen", "phone"], ["Battery", "bolt"], ["Camera", "camera"], ["Chip", "chip"], ["Speaker", "music"], ["Case", "box"]]; var n := 2 + level; var seq := range(n).map(func(_i): return rng.randi() % 6); var st := [0, 0.6, true]; var g := GridContainer.new(); g.columns = 3; g.size_flags_horizontal = SIZE_SHRINK_CENTER; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 16); box.add_child(g); var bs := []; foot.text = "Watch"
	for k in 6: var b := Ui.button(parts[k][0], func():
			if st[2]: return
			if seq[st[0]] != k: wrong("Look again"); st[0] = 0; st[1] = 0.9; st[2] = true; return
			st[0] += 1; Sfx.ui("check"); if st[0] >= n: end(1.0 - miss * 0.2), 0, 25, 230, parts[k][1]); b.custom_minimum_size.y = 120; g.add_child(b); bs.append(b)
	tick = func(dt):
		if not st[2]: return
		st[1] -= dt; if st[1] > 0.0: return
		for b in bs: Ui.paint(b, 0)
		if st[0] >= n: st[0] = 0; st[2] = false; foot.text = "Your turn. %d parts" % n; return
		var k: int = seq[st[0]]; Ui.paint(bs[k], 1); Sfx.ui("hover"); st[0] += 1; st[1] = 0.72; get_tree().create_timer(0.45).timeout.connect(func(): if is_instance_valid(bs[k]) and st[2]: Ui.paint(bs[k], 0))

## ---- colour lab ----
func _paint() -> void:
	var goal := Color(rng.randf_range(0.15, 0.95), rng.randf_range(0.1, 0.9), rng.randf_range(0.1, 0.95)); var c := [0.5, 0.5, 0.5]; var h := row(box, 40); var sh := func(par: Control, nm: String, f: Callable): var v := Ui.v(8); par.add_child(v); var l := Ui.label(nm, 20, Ui.DIM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); var p := Control.new(); p.custom_minimum_size = Vector2(300, 150); v.add_child(p); p.draw.connect(func(): _car(p, f.call())); return p
	sh.call(h, "The wish", func(): return goal); var mine: Control = sh.call(h, "Your mix", func(): return Color(c[0], c[1], c[2]))
	for i in 3: var r := row(box, 16); var l := Ui.label(["Red", "Green", "Blue"][i], 21, [Color("ff6b6b"), Color("51e07a"), Color("5aa9ff")][i], Ui.F_BOLD); l.custom_minimum_size.x = 90; r.add_child(l); var s := Ui.slider(0.5, 0.0, 1.0, 0.01, func(x): c[i] = x; mine.queue_redraw()); s.custom_minimum_size.x = 480; r.add_child(s)
	var b := Ui.button("Spray it", func(): end(1.12 - (absf(c[0] - goal.r) + absf(c[1] - goal.g) + absf(c[2] - goal.b)) * (1.0 + 0.12 * level)), 1, 24, 260, "brush"); b.size_flags_horizontal = SIZE_SHRINK_CENTER; box.add_child(b)
func _car(p: Control, c: Color) -> void:
	var b := PackedVector2Array(); for q in [[8, 100], [14, 72], [70, 62], [110, 28], [190, 26], [236, 60], [286, 70], [292, 104], [280, 112], [18, 112]]: b.append(Vector2(q[0], q[1]))
	p.draw_colored_polygon(b, c); p.draw_polyline(PackedVector2Array([Vector2(16, 78), Vector2(284, 78)]), c.lightened(0.35), 3, true); p.draw_colored_polygon(PackedVector2Array([Vector2(84, 62), Vector2(116, 35), Vector2(150, 34), Vector2(150, 62)]), Color(0.08, 0.1, 0.16)); p.draw_colored_polygon(PackedVector2Array([Vector2(158, 62), Vector2(158, 34), Vector2(186, 34), Vector2(222, 62)]), Color(0.08, 0.1, 0.16))
	for x in [70, 230]: p.draw_circle(Vector2(x, 112), 26, Color(0.05, 0.05, 0.07)); p.draw_circle(Vector2(x, 112), 15, Color(0.75, 0.77, 0.8))

## ---- network ----
func _network() -> void:
	var N := 4 + int(level > 2); var S := 330.0 / N; var con := {}; var D := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]; for x in N: for y in N: con[Vector2i(x, y)] = 0
	var src := Vector2i(N / 2, N / 2); var tree := [src]   # a random tree that reaches every tile
	while tree.size() < N * N:
		var c: Vector2i = tree[rng.randi() % tree.size()]; var k := rng.randi() % 4; var e: Vector2i = c + D[k]
		if con.has(e) and not tree.has(e): con[c] |= 1 << k; con[e] |= 1 << ((k + 2) % 4); tree.append(e)
	var rot := func(m: int) -> int: return ((m << 1) | (m >> 3)) & 15
	var need := [0]; for c in con: for _i in rng.randi() % 4: con[c] = rot.call(con[c])
	var lit := func() -> Dictionary:
		var s := {src: true}; var q := [src]
		while q.size():
			var c: Vector2i = q.pop_front()
			for k in 4: var e: Vector2i = c + D[k]; if con[c] & (1 << k) and con.has(e) and con[e] & (1 << ((k + 2) % 4)) and not s.has(e): s[e] = true; q.append(e)
		return s
	var g := Control.new(); g.custom_minimum_size = Vector2(330, 330); g.size_flags_horizontal = SIZE_SHRINK_CENTER; g.mouse_filter = MOUSE_FILTER_STOP; box.add_child(g)
	g.draw.connect(func():
		var L: Dictionary = lit.call(); foot.text = "%d of %d online" % [L.size(), N * N]
		for c in con:
			var o := Vector2(c) * S; var m := o + Vector2(S, S) * 0.5; var on: bool = L.has(c); g.draw_style_box(Ui.box(Color(0.16, 0.42, 0.42, 0.6) if on else Color(1, 1, 1, 0.07), 10, Color(1, 1, 1, 0.12), 1, 0), Rect2(o + Vector2(2, 2), Vector2(S - 4, S - 4))); var col := Ui.CYAN if on else Color(0.55, 0.58, 0.7); var ends := 0
			for k in 4: if con[c] & (1 << k): ends += 1; g.draw_line(m, m + Vector2(D[k]) * S * 0.5, col, 9, true)
			g.draw_circle(m, 7, col); if ends == 1 or c == src: g.draw_circle(m, S * 0.25, Ui.CORAL if c == src else (Ui.GOLD if on else Color(0.35, 0.38, 0.5))); g.draw_texture_rect(Ui.icon("network" if c == src else "phone"), Rect2(m - Vector2(S, S) * 0.16, Vector2(S, S) * 0.32), false, Color.WHITE))
	g.gui_input.connect(func(e):
		if done or not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
		var c := Vector2i((e.position / S).floor()); if not con.has(c): return
		con[c] = rot.call(con[c]); need[0] += 1; Sfx.ui("click"); g.queue_redraw(); if lit.call().size() == N * N: end(1.0 - maxf(0.0, need[0] - N * N * 2.2) * 0.02))
