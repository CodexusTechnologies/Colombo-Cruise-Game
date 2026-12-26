class_name Phone
extends Control
## The smart phone in your pocket: calls, messages, jobs, map, camera, gallery, bank,
## online store, music, weather, calculator and settings. Opens with N.
var ui: Hud
var screen: VBoxContainer
var app := "home"
var arg: Variant = null
var back_to := "home"
static var ring := {}          ## the call that is coming in: who, left
static var torch := false
static var station := 0
const W := 396.0
const H := 800.0
const APPS := [["calls", "Phone", "call", "12b886", "35f0a0"], ["texts", "Messages", "chat", "2f7bff", "35d0ff"], ["jobs", "Jobs", "work", "7a5cff", "c08aff"], ["map", "Map", "map", "ff5a36", "ffc23d"], ["camera", "Camera", "camera", "3b4470", "8a94c8"], ["gallery", "Gallery", "gallery", "ff5c8a", "ffb02e"], ["bank", "Bank", "bank", "0a6fd0", "35f0d0"], ["store", "EWOWE", "cart", "16181f", "565b66"], ["music", "Music", "music", "ff3d5a", "ff8a5c"], ["weather", "Weather", "cloud", "3aa8ff", "9fe0ff"], ["calc", "Calculator", "calc", "ff8a1e", "ffd35a"], ["torch", "Torch", "torch", "4a4f66", "ffe9a8"], ["friends", "Friends", "users", "19a88a", "9cf0c8"], ["garage", "My car", "car", "c0264a", "ff7a5c"], ["settings", "Settings", "gear", "4b5268", "9aa3b8"]]
const HELPERS := [["taxi", "tuk", "Takes you anywhere for a fair price"], ["roadside", "car", "Brings your vehicle to you"], ["family", "heart", "Always happy to hear from you"]]
const NAMES := {"taxi": ["Kamal, taxi", "Kamala, taxi"], "roadside": ["CT Motors roadside", "CT Motors roadside"], "family": ["Thaththa", "Amma"]}
static func make(u: Hud) -> Phone:
	var p := Phone.new(); p.ui = u; p.set_anchors_preset(Control.PRESET_FULL_RECT); p.mouse_filter = Control.MOUSE_FILTER_STOP; return p
func _ready() -> void:
	gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: ui.close_all())
	var sc := minf(1.0, (get_viewport_rect().size.y - 40.0) / H); var fr := PanelContainer.new(); var s := Ui.box(Color("090a10"), 52, Color("8a90a4"), 3, 12); s.shadow_color = Color(0, 0, 0, 0.6); s.shadow_size = 34; fr.add_theme_stylebox_override("panel", s); fr.custom_minimum_size = Vector2(W, H); fr.size = Vector2(W, H); fr.set_anchors_preset(PRESET_CENTER_RIGHT); fr.offset_left = -W - 60; fr.offset_right = -60; fr.offset_top = -H / 2; fr.offset_bottom = H / 2; fr.pivot_offset = Vector2(W, H / 2); fr.scale = Vector2(sc, sc); add_child(fr)
	var clip := PanelContainer.new(); clip.add_theme_stylebox_override("panel", Ui.box(Color("12142a"), 42, Color.TRANSPARENT, 0, 0)); clip.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW; fr.add_child(clip); var wall := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/wallpaper.gdshader"); wall.material = m; clip.add_child(wall)
	var mg := MarginContainer.new(); for k in ["left", "right"]: mg.add_theme_constant_override("margin_" + k, 18)
	mg.add_theme_constant_override("margin_top", 14); mg.add_theme_constant_override("margin_bottom", 14); clip.add_child(mg); var v := Ui.v(8); mg.add_child(v)
	var st := Ui.h(8); v.add_child(st); var tm := Ui.label("", 17, Ui.INK, Ui.F_BOLD); tm.name = "clock"; Ui.grow(tm); st.add_child(tm); var isl := Panel.new(); isl.add_theme_stylebox_override("panel", Ui.box(Color.BLACK, 12, Color.TRANSPARENT, 0, 0)); isl.custom_minimum_size = Vector2(96, 24); st.add_child(isl); var bh := Ui.h(0); Ui.grow(bh); bh.alignment = BoxContainer.ALIGNMENT_END; st.add_child(bh); var bars := Bits.make("bars", Vector2(64, 18)); bars.goal = 0.82; bh.add_child(bars); clk = tm
	screen = Ui.v(10); Ui.grow(screen, true); v.add_child(screen); var hb := Ui.button("", func(): if app == "home": ui.close_all() else: go("home"), 0, 7, 130); hb.custom_minimum_size = Vector2(130, 16); hb.size_flags_horizontal = SIZE_SHRINK_CENTER; v.add_child(hb)
	if not Config.shot: fr.position.x += 460; fr.create_tween().tween_property(fr, "position:x", fr.position.x - 460, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	go("incoming" if not ring.is_empty() else app, arg)
var clk: Label
func _process(_d: float) -> void:
	if clk and ui.main.sky: clk.text = ui.main.sky.clock()
	if not ring.is_empty() and app != "incoming" and app != "talk": go("incoming")
func go(a: String, x: Variant = null) -> void:
	app = a; arg = x; for c in screen.get_children(): c.queue_free()
	call("_" + a); if not Config.shot: screen.modulate.a = 0.0; screen.create_tween().tween_property(screen, "modulate:a", 1.0, 0.18)
func head(t: String, back := "home") -> void: var h := Ui.h(10); screen.add_child(h); var b := Ui.button("", func(): go(back), 0, 16, 44.0, "arrow"); b.scale.x = 1; b.custom_minimum_size = Vector2(52, 42); h.add_child(b); b.icon = null; b.text = "Back"; h.add_child(Ui.label(t, 26, Ui.INK, Ui.F_BOLD))
func list(gap := 8) -> VBoxContainer: var v := Ui.v(gap); screen.add_child(Ui.scroll(v)); return v
func item(par: Control, ic: String, a: String, b: String, t: String, d: String, cb: Callable, right := "") -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box(Color(0.04, 0.045, 0.10, 0.62), 18, Color(1, 1, 1, 0.12), 1, 9)); p.mouse_filter = MOUSE_FILTER_STOP; p.mouse_default_cursor_shape = CURSOR_POINTING_HAND; par.add_child(p); var h := Ui.h(12); h.mouse_filter = MOUSE_FILTER_IGNORE; p.add_child(h); h.add_child(Ui.tile(ic, 46, Color(a), Color(b))); var v := Ui.v(0); v.mouse_filter = MOUSE_FILTER_IGNORE; v.alignment = BoxContainer.ALIGNMENT_CENTER; Ui.grow(v); h.add_child(v); var l := Ui.label(t, 18, Ui.INK, Ui.F_BOLD); l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(l); if d != "": v.add_child(Ui.para(d, 14))
	if right != "": h.add_child(Ui.label(right, 15, Ui.GOLD))
	p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: Sfx.ui("click"); accept_event(); Ui.lift(p, 0.97); get_tree().create_timer(0.08).timeout.connect(func(): if is_instance_valid(self): cb.call())); p.mouse_entered.connect(func(): p.modulate = Color(1.18, 1.18, 1.18)); p.mouse_exited.connect(func(): p.modulate = Color.WHITE)

func _home() -> void:
	screen.add_child(Ui.gap(18)); var c := Ui.label(ui.main.sky.clock(), 58, Ui.INK, Ui.F_BOLD); c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; screen.add_child(c); var w := Ui.label(ui.main.sky.words(), 17, Color(1, 1, 1, 0.85), Ui.F_REG); w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; screen.add_child(w); screen.add_child(Ui.gap(16))
	var g := GridContainer.new(); g.columns = 4; g.size_flags_horizontal = SIZE_SHRINK_CENTER; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 13); screen.add_child(g)
	for a in APPS:
		var v := Ui.v(4); v.custom_minimum_size.x = 78; v.mouse_filter = MOUSE_FILTER_STOP; v.mouse_default_cursor_shape = CURSOR_POINTING_HAND; var t := Ui.tile(a[2], 62, Color(a[3]), Color(a[4])); v.add_child(t); var l := Ui.label(a[1], 13, Ui.INK); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(l); g.add_child(v); v.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: accept_event(); Sfx.ui("click"); launch(a[0]))
		v.mouse_entered.connect(func(): Ui.lift(t, 1.08); t.pivot_offset = t.size / 2); v.mouse_exited.connect(func(): Ui.lift(t, 1.0))
	Ui.grow(screen, true); var sp := Control.new(); Ui.grow(sp, true); screen.add_child(sp); var tip := Ui.para("Boss on the line? Jobs are in the Jobs app.", 14); tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; screen.add_child(tip)
func launch(a: String) -> void:
	match a:
		"map": ui.open("map")
		"camera": ui.close_all(); ui.main.do("photo")
		"settings": ui.open("menu_settings")
		"garage": ui.open("menu_garage")
		"friends": ui.open("menu_multi")
		"torch": torch = not torch; ui.main.torch(torch); ui.toast("Torch", "Switched on" if torch else "Switched off", "info")
		_: go(a)

# ---------- calls ----------
func _calls() -> void:
	head("Phone"); var v := list()
	for q in HELPERS: item(v, q[1], "12b886", "35f0a0", nm(q[0]), q[2], func(): dial(q[0]))
	if Net.on: for id in Net.players: if id != Net.my_id(): item(v, "users", "2f7bff", "35d0ff", Net.players[id].name, "Playing with you now", func(): dial("@" + str(id)))
	for b in Careers.ORDER: var c: Dictionary = Careers.B[b]; item(v, c.icon, c.a, c.b, Careers.boss(b), "%s, %s" % [c.name, Careers.title(b)], func(): dial(b))
func dial(who: String) -> void: go("dialing", who)
func face(par: Control, who: String, line: String) -> void:
	var c: Dictionary = Careers.B.get(who, {}); var ic: String = c.get("icon", "users"); for q in HELPERS: if q[0] == who: ic = q[1]
	par.add_child(Ui.gap(20)); par.add_child(Ui.tile(ic, 120, Color(c.get("a", "12b886")), Color(c.get("b", "35f0a0")))); var l := Ui.label(nm(who), 32, Ui.INK, Ui.F_BOLD); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; par.add_child(l); var s := Ui.label(line, 17, Ui.DIM, Ui.F_REG); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; par.add_child(s)
static func nm(who: String) -> String: return Careers.boss(who) if Careers.B.has(who) else NAMES[who][Profile.voice()] if NAMES.has(who) else (Net.players.get(int(who.substr(1)), {}).get("name", "Friend") if who.begins_with("@") else who)
func _dialing() -> void:
	var who: String = arg; face(screen, who, "Calling"); Sfx.ui("dial"); var sp := Control.new(); Ui.grow(sp, true); screen.add_child(sp); screen.add_child(Ui.button("End call", func(): go("calls"), 1, 22, 0.0, "close")); await get_tree().create_timer(1.7 if not Config.shot else 0.01).timeout
	if app == "dialing" and arg == who: go("talk", [who, ""])
func _incoming() -> void:
	var who: String = ring.who; face(screen, who, "%s is calling" % Careers.B[who].name); var sp := Control.new(); Ui.grow(sp, true); screen.add_child(sp); var h := Ui.h(12); screen.add_child(h); var n := Ui.button("Later", func(): miss(); go("home"), 0, 20, 0.0, "close"); Ui.grow(n); h.add_child(n); var y := Ui.button("Answer", func(): ring = {}; go("talk", [who, "offer"]), 2, 20, 0.0, "call"); Ui.grow(y); h.add_child(y)
static func miss() -> void:
	if ring.is_empty(): return
	text_in(ring.who, "I tried to call you. There is a job waiting whenever you like. Open the Jobs app."); ring = {}
static func text_in(who: String, t: String) -> void: Profile.d.texts.push_front([who, t]); if Profile.d.texts.size() > 24: Profile.d.texts.pop_back()
func _talk() -> void:
	var who: String = arg[0]; var mode: String = arg[1]; face(screen, who, "Connected"); var say := Ui.panel(16); screen.add_child(say); var l := Ui.para("", 18, Ui.INK); say.add_child(l); var sp := Control.new(); Ui.grow(sp, true); screen.add_child(sp); var ops := Ui.v(8); screen.add_child(ops); var opt := func(t: String, cb: Callable, st := 0, ic := ""): var b := Ui.button(t, cb, st, 18, 0.0, ic); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; ops.add_child(b)
	if Careers.B.has(who):
		var c: Dictionary = Careers.B[who]; var j: Dictionary = best_job(who)
		match mode:
			"offer": l.text = "Hello %s, %s here from %s. I need someone I can trust for \u201c%s\u201d. I will add 25 percent if you start now." % [Profile.d.name, Careers.boss(who), c.name, j.name]; opt.call("I am on my way", func(): start(who, j.id, 1.25), 1, "check")
			"how": var k := Careers.rank(who); l.text = "You are our %s. %s" % [Careers.title(who), "You have reached the top. We are proud of you." if k >= 5 else "%d more reputation and you become %s." % [Careers.STEP[k] - Careers.rep(who), c.ranks[k]]]
			_: l.text = ["Good to hear your voice, %s. What can I do for you?", "Hello %s. We are busy today, so your timing is perfect.", "%s, my favourite helper. Tell me."][randi() % 3] % Profile.d.name
		if mode != "offer": opt.call("Any work for me?", func(): go("talk", [who, "offer2"]), 1, "work"); opt.call("How am I doing?", func(): go("talk", [who, "how"]), 0, "trophy")
		if mode == "offer2": l.text = "Yes. \u201c%s\u201d. %s It pays %s." % [j.name, j.about, Catalog.money(Careers.wage(who, j))]; for q in ops.get_children(): q.queue_free()
		if mode == "offer2": opt.call("I will do it", func(): start(who, j.id, 1.0), 1, "check")
		opt.call("Show me the way to the store", func(): ui._goto(who), 0, "pin")
	elif who == HELPERS[0][0]:
		l.text = "%s here. Where to, my friend? I am around the corner." % nm(who).get_slice(",", 0); var p: Vector3 = ui.main.player_pos()
		for q in [["Galle Face Green", City.ll(6.9256, 79.8455)], ["Lotus Tower", spot("lotus_tower")], ["Independence Hall", spot("independence_hall")], ["Fort", City.ll(6.9350, 79.8440)], ["Pettah market", City.ll(6.9372, 79.8500)]]: var f := 80 + int(p.distance_to(q[1]) * 0.09); opt.call("%s   %s" % [q[0], Catalog.money(f)], func(): taxi(q[1], f), 0, "tuk")
	elif who == HELPERS[1][0]: l.text = "Roadside help. Shall we bring your %s to you?" % Catalog.VEHICLES[Profile.d.current].name; opt.call("Yes please", func(): ui.close_all(); ui.main.do("call"), 1, "car")
	elif who.begins_with("@"): l.text = "Your microphone is open. Speak normally." if Net.open_mic else "Ready to talk."; Net.open_mic = true; Config.put("mic", true); Net.mic(true); opt.call("Meet me here", func(): Net.say("Meet me in " + City.area_name(ui.main.player_pos())); ui.toast("Message sent", nm(who), "call"), 0, "pin")
	else: l.text = ["Did you eat? Do not drive too fast. And call home more often.", "I saw the sunset from the balcony and thought of you. Come home for tea soon.", "Take an umbrella, the clouds over the sea look heavy.", "I told all the neighbours about your new job. We are so proud."][randi() % 4]; if Profile.d.daily.get("amma", false) == false: Profile.d.daily["amma"] = true; Profile.add_xp(40); ui.toast(nm("family") + " is happy", "40 experience", "star")
	var bye := func():
		if who.begins_with("@"): Net.open_mic = false
		go("calls")
	opt.call("End call", bye, 0, "close")
static func spot(id: String) -> Vector3: var l := Activities.landmark(id); return Vector3(l.x, 0, l.z)
func taxi(p: Vector3, f: int) -> void:
	if int(Profile.d.money) < f: ui.toast("Not this time", "You need %s for the fare" % Catalog.money(f), "info"); return
	if not ui.main.acts.cur.is_empty(): ui.toast("Not yet", "Finish your current activity first", "info"); return
	Profile._spend(f, "Taxi"); ui.close_all(); ui.main.travel(p)
static func best_job(b: String) -> Dictionary: var o := Careers.open_jobs(b); return o[randi() % o.size()] if o.size() < 3 else o[o.size() - 1 - randi() % 2]
func start(b: String, j: String, k: float) -> void: ui.close_all(); ui.start_job(b, j, k)

func _texts() -> void:
	head("Messages"); var v := list(); if Profile.d.texts.is_empty(): v.add_child(Ui.para("No messages yet. Your bosses write here when they need you.", 17))
	for q in Profile.d.texts: var c: Dictionary = Careers.B.get(q[0], {"icon": "heart", "a": "ff5c8a", "b": "ffb02e"}); item(v, c.icon, c.a, c.b, nm(q[0]) if Careers.B.has(q[0]) else nm("family"), q[1], func(): dial(q[0]) if Careers.B.has(q[0]) else go("calls"))
func _jobs() -> void:
	head("Jobs"); var v := list()
	if arg == null:
		for b in Careers.ORDER: var c: Dictionary = Careers.B[b]; item(v, c.icon, c.a, c.b, c.name, "%s, %d jobs open" % [Careers.title(b), Careers.open_jobs(b).size()], func(): go("jobs", b), "Rank %d" % Careers.rank(b))
		return
	for j in Careers.B[arg].jobs: var ok: bool = Careers.rank(arg) >= int(j.rank); var c: Dictionary = Careers.B[arg]; item(v, ui.JOB_ICON[j.kind] if ok else "lock", c.a if ok else "3a3f55", c.b if ok else "5a6078", j.name, j.about, func(): if ok: start(arg, j.id, 1.0) else: ui.toast("Not yet", "Opens at rank %d" % j.rank, "info"), Catalog.money(Careers.wage(arg, j)) if ok else "Rank %d" % j.rank)
	v.add_child(Ui.button("All businesses", func(): go("jobs"), 0, 17, 0.0, "work"))
func _gallery() -> void:
	head("Gallery"); var v := list(); var fs := Array(DirAccess.get_files_at("user://photos")) if DirAccess.dir_exists_absolute("user://photos") else []; fs.sort(); fs.reverse()
	if arg != null: var im := Image.load_from_file(arg); var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(im); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(0, 230); v.add_child(t); v.add_child(Ui.button("All photos", func(): go("gallery"), 0, 18, 0.0, "gallery")); return
	if fs.is_empty(): v.add_child(Ui.para("No photos yet. Open the camera and frame a landmark.", 17)); return
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for f in fs.slice(0, 12):
		var im := Image.load_from_file("user://photos/" + f)
		if im == null: continue
		im.resize(320, int(320.0 * im.get_height() / im.get_width())); var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(im); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = Vector2(166, 112); g.add_child(t); t.mouse_filter = MOUSE_FILTER_STOP; t.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: accept_event(); go("gallery", "user://photos/" + f))
func _bank() -> void:
	head("Bank"); var p := Ui.panel(18); screen.add_child(p); var v := Ui.v(4); p.add_child(v); v.add_child(Ui.label("Balance", 16, Ui.DIM)); v.add_child(Ui.label(Catalog.money(Profile.d.money), 36, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.label("Earnings bonus %.1f percent" % (Profile.keep_bonus() + (Profile.buff_pct if Profile.buff_t > 0 else 0.0)), 15, Ui.CYAN)); var l := list(6)
	if Profile.d.log.is_empty(): l.add_child(Ui.para("Your payments and purchases appear here.", 16))
	for q in Profile.d.log: item(l, "arrow" if int(q[1]) >= 0 else "cart", "12b886" if int(q[1]) >= 0 else "4b5268", "35f0a0" if int(q[1]) >= 0 else "9aa3b8", q[0], "", func(): pass, ("+ " if int(q[1]) >= 0 else "") + Catalog.money(int(q[1])))
func _store() -> void:
	head("EWOWE online"); var v := list()
	for id in Catalog.GOODS:
		var it: Dictionary = Catalog.GOODS[id]; if it.shop != "ewowe" or it.pic[0] != "item": continue
		var own: bool = Profile.d.goods.has(id); var h := Ui.h(10); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box(Color(0.04, 0.045, 0.10, 0.62), 18, Color(1, 1, 1, 0.12), 1, 9)); v.add_child(p); p.add_child(h); var im := TextureRect.new(); im.texture = load("res://assets/brands/item_%s.png" % it.pic[1]); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.custom_minimum_size = Vector2(76, 76); h.add_child(im); var iv := Ui.v(4); Ui.grow(iv); h.add_child(iv); var nl := Ui.label(it.name.trim_prefix("EWOWE "), 17, Ui.INK, Ui.F_BOLD); nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; iv.add_child(nl); var r := Ui.h(6); iv.add_child(r); r.add_child(Bits.price(Profile.price(id), own, int(it.level))); if not own and Profile.level() >= int(it.level): r.add_child(Ui.button("Buy", func(): var e := Profile.buy_good(id); ui.toast("It is yours" if e == "" else "Not this time", it.name if e == "" else e, "star" if e == "" else "info"); Sfx.ui("reward" if e == "" else "fail"); go("store"), 2, 16))
const STATIONS := [["Colombo Cruise FM", "music", "The song of the city"], ["Ocean radio", "sea", "Waves from Galle Face"], ["Garden mornings", "birds", "Birds of the park"], ["Night talk", "night", "Crickets after dark"]]
func _music() -> void:
	head("Music"); screen.add_child(Ui.gap(10)); var bt := Bits.make("badge", Vector2(170, 170)); bt.size_flags_horizontal = SIZE_SHRINK_CENTER; bt.text = "FM"; bt.goal = 1.0; screen.add_child(bt); var n := Ui.label(STATIONS[station][0], 24, Ui.INK, Ui.F_BOLD); n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; screen.add_child(n); var pb := Ui.button("Pause" if Sfx.music.playing and not Sfx.music.stream_paused else "Play", func(): Sfx.music.stream_paused = not Sfx.music.stream_paused; go("music"), 1, 20, 160, "play"); pb.size_flags_horizontal = SIZE_SHRINK_CENTER; screen.add_child(pb); screen.add_child(Ui.slider(float(Config.data.music), 0.0, 1.0, 0.05, func(x): Config.put("music", x))); var v := list()
	for i in STATIONS.size(): item(v, "music", "ff3d5a" if i == station else "4b5268", "ff8a5c" if i == station else "9aa3b8", STATIONS[i][0], STATIONS[i][2], func(): station = i; Sfx.music.stream = Sfx.get_s(STATIONS[i][1]); Sfx.music.play(); go("music"))
func _weather() -> void:
	head("Weather"); var s: DaySky = ui.main.sky; var k := Bits.make("sky", Vector2(330, 180)); k.main = ui.main; screen.add_child(k); var l := Ui.label(s.words(), 26, Ui.INK, Ui.F_BOLD); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; screen.add_child(l); var v := list(6); var rows := [["Next hours", "Showers building over the sea" if s.rain_goal > 0.3 else ("More clouds later" if s.cover_goal > 0.55 else "Mostly bright"), "cloud"], ["Sunrise", "6:00 AM", "day"], ["Sunset", "6:00 PM. Best seen from Galle Face Green", "day"], ["Wind", "%d km per hour from the south west" % int(9 + s.rain * 26), "leaf"], ["Road", "Wet. Brake earlier and turn gently" if s.rain > 0.2 else "Dry with good grip", "wheel"]]
	for q in rows: item(v, q[2], "3aa8ff", "9fe0ff", q[0], q[1], func(): pass)
var calc := ""
func _calc() -> void:
	head("Calculator"); var d := Ui.label(calc if calc != "" else "0", 44, Ui.INK, Ui.F_BOLD); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; d.clip_text = true; screen.add_child(d); var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); screen.add_child(g)
	for c in ["C", "(", ")", "/", "7", "8", "9", "x", "4", "5", "6", "\u2212", "1", "2", "3", "+", "0", ".", "Del", "="]: var b := Ui.button(c, func():
			if c == "C": calc = ""
			elif c == "Del": calc = calc.left(calc.length() - 1)
			elif c == "=":
				var e := Expression.new(); var ex := calc.replace("x", "*").replace("\u2212", "-")
				if ex != "" and e.parse(RegEx.create_from_string("(?<![\\d.])(\\d+)(?![\\d.])").sub(ex, "$1.0", true)) == OK: var r = e.execute([], null, false); calc = String.num(float(r), 4).trim_suffix(".0") if not e.has_execute_failed() and (r is float or r is int) and is_finite(float(r)) else ""
			elif calc.length() < 18: calc += c
			d.text = calc if calc != "" else "0", 1 if c == "=" else 0, 24, 78); b.custom_minimum_size.y = 64; g.add_child(b)
