class_name Hud
extends CanvasLayer
## Every screen: title, HUD, menus, shops, lobby, chat and messages.

var main: Node
var root: Control
var hud: Control
var scr: Control
var scr_name := ""
var chat_open := false
var toasts: VBoxContainer
var money_l: Label; var money_v := 0.0; var clock_l: Label; var prompt_p: PanelContainer; var prompt_l: Label; var key_l: Label
var act_p: PanelContainer; var act_t: Label; var act_d: Label; var act_c: Label; var act_b: ProgressBar; var dest_l: Label; var tip_p: PanelContainer; var tip_l: Label
var chat_box: VBoxContainer; var chat_in: LineEdit; var chat_p: Control; var mini: MapView; var fade_r: ColorRect; var area_l: Label; var area_s: Label; var net_l: Label; var photo_c: Control; var titlec: Control; var load_c: Control; var peers: VBoxContainer
var lobby: VBoxContainer
var tips_seen := {}
var buff_l: Label; var lvl_b: Bits; var rank_l: Label; var wea_l: Label; var quick: HBoxContainer; var phone: Phone

func _ready() -> void: pass
func boot() -> void:
	layer = 5; root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	load_c = ColorRect.new(); load_c.color = Ui.NAVY; load_c.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(load_c)
	var pic := TextureRect.new(); pic.texture = load("res://assets/ui/loading.jpg"); pic.set_anchors_preset(Control.PRESET_FULL_RECT); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; load_c.add_child(pic); load_c.set_meta("pic", pic); load_c.add_child(_shade(Color(0.01, 0.02, 0.07, 0.0), Color(0.01, 0.02, 0.07, 0.96), Vector2(0, 0.35), Vector2(0, 1)))
	var v := Ui.v(12); v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); v.offset_left = 84; v.offset_right = -84; v.offset_top = -330; v.offset_bottom = -58; v.alignment = BoxContainer.ALIGNMENT_END; load_c.add_child(v)
	var hh := Ui.h(26); v.add_child(hh); hh.add_child(Reel.title("COLOMBO", 84, Color.WHITE, Color("ffe6cf"))); hh.add_child(Reel.title("CRUISE", 84, Color("ffd35a"), Color("ff4a2e"))); v.add_child(Ui.gap(4))
	load_b = Ui.bar(Ui.CYAN, 6); load_b.add_theme_stylebox_override("fill", _fill()); v.add_child(load_b); var h2 := Ui.h(20); v.add_child(h2); load_l = Ui.label("Waking up Colombo", 20, Ui.INK); Ui.grow(load_l); h2.add_child(load_l); var tp := Ui.label(TIPS[randi() % TIPS.size()], 19, Ui.DIM, Ui.F_REG); h2.add_child(tp); load_c.set_meta("tip", tp)
	Net.status.connect(func(t, s): toast("Local play", t, "info" if s != "online" else "place"); _net_text(); if scr_name == "menu_multi": refresh())
	Net.sessions_changed.connect(func(): if scr_name == "menu_multi": _sessions()); Net.players_changed.connect(func(): _peers(); if scr_name == "menu_multi": refresh()); Net.chat.connect(on_chat)
	Profile.toast.connect(toast); Profile.leveled.connect(level_up); Profile.xp_changed.connect(func(_a, _b): _xp()); Profile.money_changed.connect(func(_a, dl): if money_l and dl != 0: float_money(dl))
	fade_r = ColorRect.new(); fade_r.color = Color(0.01, 0.02, 0.05, 0); fade_r.set_anchors_preset(Control.PRESET_FULL_RECT); fade_r.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(fade_r)
	toasts = Ui.v(10); toasts.set_anchors_preset(Control.PRESET_CENTER_TOP); toasts.position = Vector2(-240, 92); toasts.custom_minimum_size = Vector2(480, 0); toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(toasts)

# ---------- title ----------
const TIPS := ["Flaventia juice makes you walk and run faster for a while", "Golden hour photos of landmarks pay more", "Smooth driving earns bigger passenger tips", "Host a session and friends on the same Wi Fi will see it", "Your boss may call. Press N to answer the phone", "Every home you own adds a bonus to what you earn", "Press C to change the view while driving", "Every business has jobs. Higher ranks pay better"]
var load_b: ProgressBar; var load_l: Label; var film_r: ColorRect; var goal_p := 0.0
func _fill() -> StyleBoxTexture: var t := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color("ff3d5a"), Color("ff7a2e"), Color("ffd35a")]); gr.offsets = PackedFloat32Array([0, 0.6, 1]); t.gradient = gr; var s := StyleBoxTexture.new(); s.texture = t; return s
func _shade(a: Color, b: Color, f: Vector2, t: Vector2) -> TextureRect:
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([a, b]); gt.gradient = gr; gt.fill_from = f; gt.fill_to = t; g.texture = gt; g.set_anchors_preset(Control.PRESET_FULL_RECT); g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.stretch_mode = TextureRect.STRETCH_SCALE; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; return g
## moves the loading bar, then lets two frames through so that it is seen
func step(p: float, t: String) -> void:
	if not is_instance_valid(load_b): return
	load_l.text = t; load_b.value = p; if Config.shot: return
	for i in 2: await get_tree().process_frame
## fades the film behind the start screen between its shots
func film(k: float) -> void: if is_instance_valid(film_r): film_r.color.a = 1.0 - k if not Config.shot else 0.0
func ready_title() -> void:
	var out := load_c; load_c = null; var t := create_tween().set_parallel(); t.tween_property(out, "modulate:a", 0.0, 0.9).set_delay(0.0 if Config.shot else 0.35); var pic: TextureRect = out.get_meta("pic"); pic.pivot_offset = root.size / 2; t.tween_property(pic, "scale", Vector2.ONE * 1.12, 1.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN); t.chain().tween_callback(out.queue_free)
	titlec = Control.new(); titlec.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(titlec); root.move_child(titlec, 0); film_r = ColorRect.new(); film_r.color = Color(0.005, 0.012, 0.035, 0); film_r.set_anchors_preset(Control.PRESET_FULL_RECT); film_r.mouse_filter = Control.MOUSE_FILTER_IGNORE; titlec.add_child(film_r)
	titlec.add_child(_shade(Color(0.008, 0.016, 0.055, 0.88), Color(0.008, 0.016, 0.055, 0.0), Vector2(0, 0), Vector2(0.66, 0))); titlec.add_child(_shade(Color(0.008, 0.016, 0.055, 0.0), Color(0.008, 0.016, 0.055, 0.85), Vector2(0, 0.72), Vector2(0, 1)))
	var v := Ui.v(0); v.set_anchors_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 92; v.offset_right = 760; v.offset_top = 40; v.offset_bottom = -120; v.alignment = BoxContainer.ALIGNMENT_CENTER; titlec.add_child(v)
	v.add_child(Reel.title("COLOMBO", 128, Color.WHITE, Color("ffe6cf"))); var b := Reel.title("CRUISE", 128, Color("ffd35a"), Color("ff4a2e")); b.t = -0.35; v.add_child(b)
	v.add_child(Ui.gap(16)); var tg := Ui.label("Drive, explore and enjoy the ocean city", 23, Color(0.86, 0.92, 1.0), Ui.F_REG); v.add_child(tg); if not Config.shot: tg.visible_ratio = 0.0; create_tween().tween_property(tg, "visible_ratio", 1.0, 1.2).set_delay(0.9)
	v.add_child(Ui.gap(30)); var m := Ui.v(11); v.add_child(m)
	var btn := [["START", func(): begin(), 1, "play"], ["MULTIPLAYER", func(): open("menu_multi"), 0, "users"], ["SETTINGS", func(): open("menu_settings"), 0, "gear"], ["CREDITS", func(): open("menu_credits"), 0, "heart"]]
	if not OS.has_feature("mobile"): btn.append(["QUIT", func(): get_tree().quit(), 0, "power"])
	for q in btn: var bb := Ui.button(q[0], q[1], q[2], 32 if q[2] == 1 else 21, 400 if q[2] == 1 else 320, q[3]); bb.alignment = HORIZONTAL_ALIGNMENT_LEFT; bb.add_theme_font_override("font", Ui.F_BOLD if q[2] == 1 else Ui.F_SEMI); bb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; m.add_child(bb)
	if not Config.shot:   # the buttons slide in one after another
		await get_tree().process_frame; var i := 0
		if not is_instance_valid(m): return
		for c in m.get_children(): c.modulate.a = 0.0; var x: float = c.position.x; c.position.x = x - 90.0; var tw := c.create_tween().set_parallel(); tw.tween_property(c, "position:x", x, 0.65).set_delay(0.7 + i * 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(c, "modulate:a", 1.0, 0.4).set_delay(0.7 + i * 0.09); i += 1
	if m.get_child_count(): m.get_child(0).grab_focus()
	# traveller card and version
	if not Profile.d.first:
		var pc := Ui.panel(14); pc.set_anchors_preset(Control.PRESET_TOP_RIGHT); pc.grow_horizontal = Control.GROW_DIRECTION_BEGIN; pc.offset_left = -44; pc.offset_right = -44; pc.offset_top = 36; titlec.add_child(pc); var ph := Ui.h(16); pc.add_child(ph); var bg := Bits.make("badge", Vector2(74, 74)); bg.text = str(Profile.level()); bg.goal = Profile.level_part(); ph.add_child(bg); var pv := Ui.v(3); pv.alignment = BoxContainer.ALIGNMENT_CENTER; ph.add_child(pv); pv.add_child(Ui.label(Profile.d.name, 24, Ui.INK, Ui.F_BOLD)); pv.add_child(Ui.label(Catalog.title(Profile.level()), 16, Ui.DIM, Ui.F_REG)); ph.add_child(Bits.price(int(Profile.d.money))); ph.get_child(-1).size_flags_vertical = Control.SIZE_SHRINK_CENTER; Ui.pop(pc, 14)
	var f := Ui.label("Version " + String(ProjectSettings.get_setting("application/config/version")), 16, Color(1, 1, 1, 0.66), Ui.F_REG); f.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); f.grow_horizontal = Control.GROW_DIRECTION_BEGIN; f.offset_right = -44; f.offset_bottom = -44; f.grow_vertical = Control.GROW_DIRECTION_BEGIN; titlec.add_child(f)
func begin() -> void:
	close_all(); if titlec: titlec.visible = true
	if Profile.d.first: open("welcome")
	else: fade(func(): main.start_game())
func enter_game() -> void:
	if titlec: titlec.queue_free(); titlec = null
	if not hud: build_hud()
	hud.visible = true; tip("walk")

func fade(cb: Callable) -> void:
	main.busy = true; var t := create_tween(); t.tween_property(fade_r, "color:a", 1.0, 0.35 if not Config.shot else 0.01); await t.finished; cb.call(); main.busy = false
	if main.city: main.city.focus = main.focus_pos(); main.city.stream()
	var n := 0
	while main.city and not main.city.ready_around() and n < 240: await get_tree().process_frame; n += 1
	t = create_tween(); t.tween_property(fade_r, "color:a", 0.0, 0.6 if not Config.shot else 0.01)

# ---------- HUD ----------
func build_hud() -> void:
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hud); root.move_child(hud, 0)
	var tp := TouchPad.new(); tp.main = main; hud.add_child(tp); lvl_b = Bits.make("badge", Vector2(92, 92)); lvl_b.position = Vector2(24, 20); lvl_b.size = Vector2(92, 92); var mc := Ui.panel(8); mc.position = Vector2(100, 30); hud.add_child(mc); hud.add_child(lvl_b); var mm := MarginContainer.new(); mm.add_theme_constant_override("margin_left", 24); mm.add_theme_constant_override("margin_right", 10); mc.add_child(mm); var v := Ui.v(1); mm.add_child(v); var mh := Ui.h(8); v.add_child(mh); mh.add_child(Bits.make("coin", Vector2(30, 30))); money_l = Ui.label("0", 28, Ui.INK, Ui.F_BOLD); money_l.custom_minimum_size.x = 130; mh.add_child(money_l); rank_l = Ui.label("", 15, Ui.DIM, Ui.F_REG); v.add_child(rank_l); buff_l = Ui.label("", 15, Ui.CYAN); buff_l.position = Vector2(126, 104); hud.add_child(buff_l); money_v = Profile.d.money
	var tr := Ui.panel(10); tr.set_anchors_preset(Control.PRESET_TOP_RIGHT); tr.grow_horizontal = Control.GROW_DIRECTION_BEGIN; tr.offset_right = -26 if not Config.touch() else -120; tr.offset_left = tr.offset_right; tr.offset_top = 22; hud.add_child(tr); var tv := Ui.h(14); tr.add_child(tv); net_l = Ui.label("", 16, Ui.GREEN, Ui.F_REG); tv.add_child(net_l); var sk := Bits.make("sky", Vector2(98, 56)); sk.main = main; tv.add_child(sk); var cv := Ui.v(0); cv.alignment = BoxContainer.ALIGNMENT_CENTER; tv.add_child(cv); clock_l = Ui.label("", 29, Ui.INK, Ui.F_BOLD); clock_l.custom_minimum_size.x = 118; cv.add_child(clock_l); wea_l = Ui.label("", 14, Ui.DIM, Ui.F_REG); cv.add_child(wea_l)
	quick = Ui.h(8); quick.set_anchors_preset(Control.PRESET_TOP_RIGHT); quick.grow_horizontal = Control.GROW_DIRECTION_BEGIN; quick.offset_right = tr.offset_right; quick.offset_left = tr.offset_right; quick.offset_top = 104; hud.add_child(quick)
	for q in [["phone", "N"], ["map", "M"], ["camera", "P"], ["gear", "Esc"]]:
		var qp := Ui.panel(6); var qh := Ui.h(6); qp.add_child(qh); qh.add_child(Ui.pic(q[0], 22, Ui.INK)); if not Config.touch(): qh.add_child(Ui.label(q[1], 14, Ui.GOLD, Ui.F_BOLD))
		quick.add_child(qp)
	if Config.touch(): quick.visible = false
	peers = Ui.v(6); peers.set_anchors_preset(Control.PRESET_TOP_RIGHT); peers.grow_horizontal = Control.GROW_DIRECTION_BEGIN; peers.offset_right = -30; peers.offset_left = -30; peers.offset_top = 156; peers.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(peers)
	var mp := Panel.new(); mp.add_theme_stylebox_override("panel", Ui.box(Ui.NAVY, 124, Color(0.45, 0.85, 1.0, 0.55), 3, 0)); mp.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW; mp.size = Vector2(248, 248); mp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); mp.position = Vector2(28, -276) if not Config.touch() else Vector2(28, 0); mp.offset_left = 28; mp.offset_right = 276; mp.offset_top = -276; mp.offset_bottom = -28; mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Config.touch(): mp.set_anchors_preset(Control.PRESET_TOP_LEFT); mp.offset_left = 28; mp.offset_top = 112; mp.offset_right = 218; mp.offset_bottom = 302
	hud.add_child(mp); mini = MapView.new(); mini.main = main; mini.set_anchors_preset(Control.PRESET_FULL_RECT); mp.add_child(mini); var cr := Bits.make("compass", Vector2.ZERO); cr.main = main; set_meta("ring", cr); cr.set_anchors_preset(mp.anchor_top as int if false else (Control.PRESET_TOP_LEFT if Config.touch() else Control.PRESET_BOTTOM_LEFT)); cr.offset_left = mp.offset_left - 8; cr.offset_right = mp.offset_right + 8; cr.offset_top = mp.offset_top - 8; cr.offset_bottom = mp.offset_bottom + 8; hud.add_child(cr)
	dest_l = Ui.label("", 18, Ui.GOLD); dest_l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); dest_l.offset_left = 292; dest_l.offset_top = -62; hud.add_child(dest_l); dest_l.add_theme_constant_override("outline_size", 8); dest_l.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.7))
	var g := Gauge.new(); g.main = main; g.custom_minimum_size = Vector2(210, 210); g.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); g.offset_left = -240; g.offset_top = -240; g.offset_right = -30; g.offset_bottom = -30; hud.add_child(g)
	if Config.touch(): g.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); g.offset_left = -105; g.offset_right = 105; g.offset_top = -220; g.offset_bottom = -10; g.scale = Vector2(0.8, 0.8)
	prompt_p = Ui.panel(10); prompt_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); prompt_p.grow_horizontal = Control.GROW_DIRECTION_BOTH; prompt_p.offset_top = -150 if not Config.touch() else -290; prompt_p.offset_bottom = prompt_p.offset_top + 56; hud.add_child(prompt_p); var ph := Ui.h(12); prompt_p.add_child(ph); var kp := PanelContainer.new(); kp.add_theme_stylebox_override("panel", Ui.box(Ui.CORAL, 11, Color("ffd9a8"), 1, 7)); key_l = Ui.label("E" if not Config.touch() else "Use", 20, Color.WHITE, Ui.F_BOLD); key_l.custom_minimum_size.x = 24; key_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kp.add_child(key_l); ph.add_child(kp); prompt_l = Ui.label("", 21); ph.add_child(prompt_l); prompt_p.visible = false
	act_p = Ui.panel(16); act_p.set_anchors_preset(Control.PRESET_CENTER_TOP); act_p.grow_horizontal = Control.GROW_DIRECTION_BOTH; act_p.offset_top = 24; hud.add_child(act_p); var av := Ui.v(6); av.custom_minimum_size.x = 430; act_p.add_child(av); var ah := Ui.h(12); av.add_child(ah); act_t = Ui.label("", 22, Ui.INK, Ui.F_BOLD); Ui.grow(act_t); ah.add_child(act_t); act_c = Ui.label("", 26, Ui.GOLD, Ui.F_BOLD); ah.add_child(act_c); act_d = Ui.label("", 18, Ui.DIM, Ui.F_REG); av.add_child(act_d); act_b = Ui.bar(Ui.GOLD, 6); av.add_child(act_b); act_p.visible = false
	area_l = Ui.label("", 62, Ui.INK, Ui.F_BOLD); area_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); area_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; area_l.offset_top = -330; area_l.modulate.a = 0; area_l.add_theme_constant_override("shadow_offset_y", 3); area_l.add_theme_color_override("font_shadow_color", Color(0, 0.03, 0.1, 0.6)); hud.add_child(area_l)
	chat_p = Ui.v(8); chat_p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); chat_p.offset_left = 292; chat_p.offset_right = 760; chat_p.offset_top = -330; chat_p.offset_bottom = -80; chat_p.alignment = BoxContainer.ALIGNMENT_END; chat_p.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(chat_p); chat_box = Ui.v(3); chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE; chat_p.add_child(chat_box); chat_in = Ui.field("Say something kind, then press Enter", "", 160); chat_in.visible = false; chat_p.add_child(chat_in); chat_in.text_submitted.connect(func(t): Net.say(t); chat_in.text = ""; end_chat()); chat_in.gui_input.connect(func(e): if e is InputEventKey and e.pressed and (e.keycode == KEY_ESCAPE or e.physical_keycode == KEY_ESCAPE): chat_in.accept_event(); end_chat())
	tip_p = Ui.panel(14); tip_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); tip_p.grow_horizontal = Control.GROW_DIRECTION_BOTH; tip_p.offset_top = -84; tip_p.offset_bottom = -30; tip_l = Ui.label("", 18, Ui.DIM, Ui.F_REG); tip_p.add_child(tip_l); hud.add_child(tip_p); tip_p.visible = false
	photo_c = Control.new(); photo_c.set_anchors_preset(Control.PRESET_FULL_RECT); photo_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; photo_c.visible = false; root.add_child(photo_c); photo_c.draw.connect(func():
		var s := photo_c.size; var m := Vector2(90, 70); var c := Color(1, 1, 1, 0.85)
		for q in [[m, Vector2(1, 1)], [Vector2(s.x - m.x, m.y), Vector2(-1, 1)], [Vector2(m.x, s.y - m.y), Vector2(1, -1)], [s - m, Vector2(-1, -1)]]: photo_c.draw_line(q[0], q[0] + Vector2(60 * q[1].x, 0), c, 3); photo_c.draw_line(q[0], q[0] + Vector2(0, 60 * q[1].y), c, 3)
		for i in [1, 2]: photo_c.draw_line(Vector2(s.x * i / 3, m.y), Vector2(s.x * i / 3, s.y - m.y), Color(1, 1, 1, 0.16), 1); photo_c.draw_line(Vector2(m.x, s.y * i / 3), Vector2(s.x - m.x, s.y * i / 3), Color(1, 1, 1, 0.16), 1)
		var t := "Frame a landmark. Click to take the photo, scroll to zoom, P to close" if not Config.touch() else "Frame a landmark, then tap Snap"; var w := Ui.F_SEMI.get_string_size(t, 0, -1, 20).x; photo_c.draw_string(Ui.F_SEMI, Vector2(s.x / 2 - w / 2, s.y - 34), t, 0, -1, 20, Color(1, 1, 1, 0.9)))
	_xp(); _net_text(); _peers()
func _xp() -> void:
	if not lvl_b: return
	var l := Profile.level(); lvl_b.text = str(l); lvl_b.goal = Profile.level_part(); rank_l.text = Catalog.title(l)
func _net_text() -> void: if net_l: net_l.text = "" if not Net.on and Net.state == "offline" else {"online": "Together", "connecting": "Connecting", "reconnecting": "Reconnecting", "offline": ""}[Net.state]; net_l.add_theme_color_override("font_color", Ui.GREEN if Net.state == "online" else Ui.GOLD)
func _peers() -> void:
	if not peers: return
	for c in peers.get_children(): c.queue_free()
	if not Net.on: return
	for id in Net.players: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box(Color(0.03, 0.06, 0.14, 0.7), 10, Color.TRANSPARENT, 0, 7)); p.set_meta("id", id); var l := Ui.label("%s   Lv %d" % [Net.players[id].name, int(Net.players[id].level)], 16); p.add_child(l); p.size_flags_horizontal = Control.SIZE_SHRINK_END; peers.add_child(p)
func _process(dt: float) -> void:
	if hud and toasts: toasts.modulate.a = 1.0
	if not hud or not main.playing: return
	money_v = lerpf(money_v, float(Profile.d.money), 1.0 - exp(-dt * 7.0)); money_l.text = Catalog.money(int(round(money_v))).substr(3); buff_l.text = ("Juice %d s   " % int(main.boost_t) if main.boost_t > 0.0 else "") + ("Earning +%d%%  %d s" % [int(Profile.buff_pct), int(Profile.buff_t)] if Profile.buff_t > 0.0 else ""); buff_l.visible = buff_l.text != ""; clock_l.text = main.sky.clock(); wea_l.text = main.sky.words()
	var p: Array = main.prompt() if not blocking() and not main.photo else []; prompt_p.visible = not p.is_empty()
	if prompt_p.visible: prompt_l.text = p[1]
	var a: Array = main.acts.text(); act_p.visible = not a.is_empty()
	if act_p.visible: act_t.text = a[0]; act_d.text = a[1] + ("" if Config.touch() else "     X to stop"); act_c.text = a[2]; act_b.value = lerpf(act_b.value, a[3], 0.15)
	mini.get_parent().visible = main.home == null; if has_meta("ring"): get_meta("ring").visible = main.home == null
	toasts.offset_top = 150.0 if act_p.visible else 40.0
	dest_l.text = "" if main.dest == Vector3.INF or chat_open else "%s   %s" % [main.dest_name, ("%.1f km" % (main.dest_left / 1000.0)) if main.dest_left > 950 else ("%d m" % (int(main.dest_left / 10.0) * 10))]
	for c in peers.get_children(): c.modulate = Ui.CYAN if Net.is_talking(int(c.get_meta("id"))) else Color.WHITE
	for c in chat_box.get_children():
		if not chat_open: c.modulate.a = clampf(8.0 - (Time.get_ticks_msec() - int(c.get_meta("t"))) / 1000.0, 0.0, 1.0)
		else: c.modulate.a = 1.0
func area_card(n: String) -> void: if area_l: area_l.text = n; var t := create_tween(); t.tween_property(area_l, "modulate:a", 1.0, 0.7); t.tween_interval(1.8); t.tween_property(area_l, "modulate:a", 0.0, 1.0)
func float_money(d: int) -> void: var l := Ui.label(("+ " if d > 0 else "") + Catalog.money(d), 24, Ui.GREEN if d > 0 else Ui.GOLD, Ui.F_BOLD); l.position = Vector2(126, 100); hud.add_child(l); var t := create_tween().set_parallel(); t.tween_property(l, "position:y", 130.0, 1.6); t.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.9); t.chain().tween_callback(l.queue_free); if d > 0: Sfx.ui("coin")
func toast(t: String, d: String, kind := "info") -> void:
	if not toasts: return
	if toasts.get_child_count() > 3: toasts.get_child(0).free()
	var p := Ui.panel(10); var c: Array = {"money": ["coin", Color("12b886"), Ui.GREEN], "star": ["trophy", Ui.CORAL, Ui.GOLD], "place": ["pin", Ui.VIOLET, Ui.CYAN], "call": ["call", Color("12b886"), Ui.CYAN], "work": ["work", Ui.VIOLET, Ui.PINK], "info": ["chat", Color("3b4470"), Color("6b78a8")]}.get(kind, ["star", Ui.CORAL, Ui.GOLD]); var h := Ui.h(14); p.add_child(h); h.add_child(Ui.tile(c[0], 48, c[1], c[2])); var v := Ui.v(0); v.alignment = BoxContainer.ALIGNMENT_CENTER; Ui.grow(v); h.add_child(v); v.add_child(Ui.label(t, 20, Ui.INK, Ui.F_BOLD)); if d != "": v.add_child(Ui.para(d, 16))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE; toasts.add_child(p); Ui.pop(p); var tw := p.create_tween(); tw.tween_interval(4.2); tw.tween_property(p, "modulate:a", 0.0, 0.5); tw.tween_callback(p.queue_free)
func tip(k: String) -> void:
	if tips_seen.has(k) or not tip_p or Config.touch(): return
	tips_seen[k] = true; tip_l.text = {"walk": "WASD to walk     Shift to run     Space to jump     E to interact     N for your phone     M for the map     Esc for the menu", "drive": "W and S to drive     A and D to steer     Space to drift     L lights     H horn     G passenger rides"}[k]; tip_p.visible = true; tip_p.modulate.a = 0; var t := create_tween(); t.tween_property(tip_p, "modulate:a", 1.0, 0.5); t.tween_interval(9.0); t.tween_property(tip_p, "modulate:a", 0.0, 0.8); t.tween_callback(func(): tip_p.visible = false)
func photo_mode(on: bool) -> void: photo_c.visible = on; hud.visible = not on or Config.touch()
func flash() -> void: fade_r.color = Color(1, 1, 1, 0.85); var t := create_tween(); t.tween_property(fade_r, "color", Color(0.01, 0.02, 0.05, 0), 0.35)
func result(t: String, pay: int, xp: int, stars: int) -> void:
	var p := Ui.panel(26); p.set_anchors_preset(Control.PRESET_CENTER); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH; var v := Ui.v(8); p.add_child(v); var s := Control.new(); s.custom_minimum_size = Vector2(300, 70); v.add_child(s); s.set_meta("k", 0.0)
	s.draw.connect(func(): for i in 3: MapView.icon(s, "star", Vector2(s.size.x / 2 + (i - 1) * 78, 38), 30.0 * clampf(float(s.get_meta("k")) * 3.0 - i, 0.0, 1.0) if i < stars else 24.0, Ui.GOLD if i < stars else Color(1, 1, 1, 0.13)))
	for q in [[t, 30, Ui.INK], ["Earned " + Catalog.money(pay), 26, Ui.GREEN], ["%d experience" % xp, 18, Ui.DIM]]: var l := Ui.label(q[0], q[1], q[2], Ui.F_BOLD); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	root.add_child(p); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; Ui.pop(p); var tw := create_tween(); tw.tween_method(func(k): s.set_meta("k", k); s.queue_redraw(), 0.0, 1.0, 0.9); tw.tween_interval(2.4); tw.tween_property(p, "modulate:a", 0.0, 0.5); tw.tween_callback(p.queue_free)
func level_up(l: int) -> void: toast("Level %d" % l, "%s. Bonus %s" % [Catalog.title(l), Catalog.money(l * 250)], "star"); Sfx.ui("level"); _xp()

# ---------- chat ----------
func focus_chat() -> void: chat_open = true; chat_in.visible = true; chat_in.grab_focus(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func end_chat() -> void: chat_open = false; chat_in.visible = false; chat_in.release_focus(); _mouse()
func on_chat(from: String, t: String, sys: bool) -> void:
	if not chat_box: return
	var l := Ui.label(t if sys else from + ":  " + t, 18, Ui.GOLD if sys else Ui.INK, Ui.F_REG); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 460; l.add_theme_constant_override("outline_size", 7); l.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.75)); l.set_meta("t", Time.get_ticks_msec()); chat_box.add_child(l); if chat_box.get_child_count() > 8: chat_box.get_child(0).free()

# ---------- screens ----------
func blocking() -> bool: return scr != null or chat_open
func _mouse() -> void: if main.playing and not Config.touch() and not Config.shot: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if blocking() else Input.MOUSE_MODE_CAPTURED
func close_all() -> void:
	if scr and not Config.shot and scr.get_child_count() > 1:   # screens ease away
		var o := scr; o.mouse_filter = Control.MOUSE_FILTER_IGNORE; for b in o.find_children("*", "Control", true, false): b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		o.pivot_offset = o.size / 2; var t := o.create_tween().set_parallel(); t.tween_property(o, "modulate:a", 0.0, 0.16); t.tween_property(o, "scale", Vector2.ONE * 1.03, 0.16); t.chain().tween_callback(o.queue_free); scr = null
	if scr: scr.queue_free(); scr = null
	scr_name = ""; Net.listen(false); _mouse()
	if hud: hud.visible = not main.photo
	if titlec: titlec.visible = true
func toggle_menu() -> void:
	if chat_open: end_chat()
	elif scr: Sfx.ui("back"); close_all()
	elif main.photo: main.do("photo")
	else: open("menu_journal")
func refresh() -> void: var n := scr_name; if n != "": open(n, true)
func open(n: String, again := false) -> void:
	if scr: scr.queue_free(); scr = null
	if n.begins_with("menu_") and n != "menu_careers": biz = ""
	scr_name = n; scr = Control.new(); scr.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(scr); root.move_child(toasts, -1); root.move_child(fade_r, -1); var bg := ColorRect.new(); var bm := ShaderMaterial.new(); bm.shader = load("res://shaders/ui_back.gdshader"); bm.set_shader_parameter("accent", Color(Stores.brand(n.substr(5))[0]) if n.begins_with("shop_") else Ui.CORAL); bg.material = bm; bg.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(bg); if not again and not Config.shot: bm.set_shader_parameter("k", 0.0); create_tween().tween_method(func(x): bm.set_shader_parameter("k", x), 0.0, 1.0, 0.3)
	if n == "phone": bg.visible = false
	if titlec: titlec.visible = false
	Net.listen(n == "menu_multi"); _mouse()
	if hud: hud.visible = false
	if n == "map": n = "menu_map"; scr_name = n
	if n.begins_with("menu_"): _menu(n.substr(5), again)
	elif n.begins_with("shop_"): _shop(n.substr(5), again)
	elif n.begins_with("home_"): _home(n.substr(5))
	elif n.begins_with("work_"): _work(n.substr(5))
	elif n == "design": bg.visible = false; scr.add_child(Designer.make(self))
	elif n == "phone": phone = Phone.make(self); scr.add_child(phone)
	elif n == "welcome": _welcome()
func _frame(title: String, sub: String, logo := "") -> VBoxContainer:
	var m := MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT); for k in ["left", "right"]: m.add_theme_constant_override("margin_" + k, 64)
	for k in ["top", "bottom"]: m.add_theme_constant_override("margin_" + k, 36)
	scr.add_child(m); var v := Ui.v(18); m.add_child(v); var h := Ui.h(18); v.add_child(h)
	if logo != "": var lp := PanelContainer.new(); lp.add_theme_stylebox_override("panel", Ui.box(Color("3f5fa8") if logo == "codexus" else Color(0.02, 0.025, 0.05, 0.92), 16, Color(1, 1, 1, 0.18), 1, 12)); var lg := TextureRect.new(); lg.texture = load("res://assets/brands/logo_%s.png" % logo); lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; var rt := lg.texture.get_size(); lg.custom_minimum_size = Vector2(46.0 * minf(5.0, rt.x / rt.y), 46); lp.add_child(lg); h.add_child(lp); lp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tv := Ui.v(0); Ui.grow(tv); h.add_child(tv); tv.add_child(Ui.label(title, 40, Ui.INK, Ui.F_BOLD)); tv.add_child(Ui.label(sub, 18, Ui.DIM, Ui.F_REG))
	if main.playing: var c := Ui.panel(12); var ch := Ui.h(8); c.add_child(ch); ch.add_child(Bits.make("coin", Vector2(28, 28))); ch.add_child(Ui.label(Catalog.money(Profile.d.money).substr(3), 24, Ui.INK, Ui.F_BOLD)); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(c)
	var x := Ui.button("Close", func(): close_all(), 0, 20, 0.0, "close"); x.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(x); return v

const TABS := [["map", "Map", "map"], ["careers", "Careers", "work"], ["journal", "Journal", "book"], ["garage", "Garage", "car"], ["look", "Wardrobe", "shirt"], ["homes", "Homes", "home"], ["multi", "Multiplayer", "users"], ["settings", "Settings", "gear"], ["help", "Help", "help"]]
func _menu(tab: String, again: bool) -> void:
	var names := {"map": ["City map", "Click anywhere to set a route"], "careers": ["Careers", "Work with every Codexus family business and rise through the ranks"], "journal": ["Journal", "%s, level %d" % [Catalog.title(Profile.level()), Profile.level()]], "garage": ["Garage", "Choose what to drive today"], "look": ["Wardrobe", "Mix your clothes and colours"], "homes": ["Homes", "Your places around the city"], "multi": ["Multiplayer", "Same Wi Fi or cable network. No internet needed"], "settings": ["Settings", "Make it feel right"], "help": ["Help", "Everything you can press"], "credits": ["Credits", "Made with love for Colombo"]}
	var v := _frame(names[tab][0], names[tab][1])
	var row := Ui.h(18); Ui.grow(row, true); v.add_child(row)
	if main.playing:
		var rl := Ui.panel(10); row.add_child(rl); var tb := Ui.v(6); rl.add_child(tb)
		for t in TABS: var b := Ui.button(t[1], func(): open("menu_" + t[0], true), 3 if t[0] == tab else 0, 18, 206.0, t[2]); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.size_flags_vertical = Control.SIZE_EXPAND_FILL; tb.add_child(b)
	var body := Ui.panel(22); Ui.grow(body, true); row.add_child(body); call("_tab_" + tab, body); if not again: Ui.pop(body, 1)
const JOB_ICON := {"deliver": "box", "visit": "wrench", "photo": "camera", "collect": "leaf", "drive": "wheel", "desk": "work"}
const JOB_WORD := {"deliver": "Delivery", "visit": "Customer visit", "photo": "Photo job", "collect": "On foot", "drive": "Drive", "desk": "At the store"}
var biz := ""
func start_job(b: String, j: String, k := 1.0) -> void:
	var r: String = main.acts.work(b, j, k); close_all()
	if r != "": toast("Not yet", r, "info"); Sfx.ui("back")
	else: toast(Careers.job(b, j).name, "Working for " + Careers.B[b].name, "work"); if main.acts.job_prompt() != "": main.acts.play_step()
func _tab_careers(b: PanelContainer) -> void:
	if biz != "": b.add_child(_jobs_page(biz)); return
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12); b.add_child(Ui.scroll(g)); var i := 0
	for id in Careers.ORDER:
		var c: Dictionary = Careers.B[id]; var p := Ui.panel(14); Ui.grow(p); g.add_child(p); var h := Ui.h(16); p.add_child(h); var r := Bits.make("ring", Vector2(86, 86)); r.goal = Careers.part(id); r.tone = Color(c.b); r.text = str(Careers.rank(id)); h.add_child(r); var v := Ui.v(2); v.alignment = BoxContainer.ALIGNMENT_CENTER; Ui.grow(v); h.add_child(v); v.add_child(Ui.label(c.name, 24, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.label(Careers.title(id), 17, Color(c.b), Ui.F_SEMI)); v.add_child(Ui.label("%d reputation, %d of 5 jobs open" % [Careers.rep(id), Careers.open_jobs(id).size()], 15, Ui.DIM, Ui.F_REG)); var x := Ui.button("Jobs", func(): biz = id; refresh(), 0, 19, 0.0, c.icon); x.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(x); Ui.pop(p, i); i += 1
## rank, perks and the five jobs of one business
func _jobs_page(id: String) -> Control:
	var c: Dictionary = Careers.B[id]; var v := Ui.v(12); var h := Ui.h(18); v.add_child(h); h.add_child(Ui.tile(c.icon, 78, Color(c.a), Color(c.b))); var t := Ui.v(4); t.alignment = BoxContainer.ALIGNMENT_CENTER; Ui.grow(t); h.add_child(t); var k := Careers.rank(id); t.add_child(Ui.label("%s, %s" % [c.name, Careers.title(id)], 28, Ui.INK, Ui.F_BOLD)); var br := Ui.bar(Color(c.b), 9); br.value = Careers.part(id); t.add_child(br); t.add_child(Ui.label(("%d more reputation to become %s" % [Careers.STEP[k] - Careers.rep(id), c.ranks[k]]) if k < 5 else "The highest rank. Everyone here knows your name", 16, Ui.DIM, Ui.F_REG)); var pk := Ui.v(2); h.add_child(pk); pk.add_child(Ui.label("Wage + %d percent" % (8 * (k - 1)), 16, Ui.GREEN)); if id not in ["clothing_center", "vehicle_center", "property_center"]: pk.add_child(Ui.label("Store prices %d percent lower" % (4 * (k - 1)), 16, Ui.GREEN))
	var l := Ui.v(9); v.add_child(Ui.scroll(l))
	for j in c.jobs:
		var ok: bool = k >= int(j.rank); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.06 if ok else 0.025), 18, Color(1, 1, 1, 0.10), 1, 11)); l.add_child(p); var r := Ui.h(16); p.add_child(r); r.add_child(Ui.tile(JOB_ICON[j.kind] if ok else "lock", 56, Color(c.a) if ok else Color("30344c"), Color(c.b) if ok else Color("4a5070"))); var m := Ui.v(1); Ui.grow(m); r.add_child(m); m.add_child(Ui.label(j.name, 21, Ui.INK if ok else Ui.DIM, Ui.F_BOLD)); m.add_child(Ui.para(j.about, 16)); m.add_child(Ui.label("%s   + %d reputation   + %d experience" % [JOB_WORD[j.kind], Careers.gain(j), 70 + 45 * int(j.rank)], 14, Ui.CYAN if ok else Ui.DIM)); var pr := Bits.price(Careers.wage(id, j)); pr.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(pr); var b := Ui.button("Start" if ok else "Rank %d" % j.rank, func(): start_job(id, j.id), 1, 19, 130.0, "play" if ok else "lock"); Ui.disable(b, not ok or not main.playing); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; r.add_child(b)
	if scr_name == "menu_careers": v.add_child(Ui.button("All businesses", func(): biz = ""; refresh(), 0, 17, 0.0, "work"))
	return v
func _work(id: String) -> void: var v := _frame("Work with " + Careers.B[id].name, "Earn money, experience and reputation", Stores.brand(id)[1]); var p := Ui.panel(22); Ui.grow(p, true); v.add_child(p); p.add_child(_jobs_page(id)); v.add_child(Ui.button("Back to the store", func(): open("shop_" + id), 0, 18, 0.0, "bag"))
## opens one of the hands on tasks
func play(kind: String, level: int, id: String, cb: Callable) -> void:
	open("task"); var c: Dictionary = Careers.B[id]; var n: Array = MiniGame.NAME[kind]; var v := _frame(n[0], n[1], Stores.brand(id)[1]); var p := Ui.panel(26); Ui.grow(p, true); v.add_child(p); var g := MiniGame.make(kind, level); p.add_child(g); g.finished.connect(cb); Ui.pop(p)
func _tab_map(b: PanelContainer) -> void:
	var m := MapView.new(); m.full = true; m.main = main; Ui.grow(m, true); b.add_child(m); var p: Vector3 = main.player_pos(); m.center = Vector2(p.x, p.z); m.zoom = 0.42; m.picked.connect(func(q, n): main.set_dest(q, n); toast("Route set", n, "place"); Sfx.ui("check"))
	var lg := Ui.panel(12); lg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; lg.size_flags_vertical = Control.SIZE_SHRINK_END; b.add_child(lg); var lv := Ui.h(16); lg.add_child(lv)
	for q in [["Landmark", Ui.GOLD], ["Time challenge", Color("00d5ff")], ["Parking", Color("ffc53d")], ["Tour", Color("7ee081")], ["Shop", Color("ff7ac6")], ["Home", Color("b48cff")]]: var r := ColorRect.new(); r.color = q[1]; r.custom_minimum_size = Vector2(14, 14); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; lv.add_child(r); lv.add_child(Ui.label(q[0], 16, Ui.INK, Ui.F_REG))
func _card(par: Control, t: String, d: String, pr: float, c := Ui.CYAN, right := "") -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.05), 12, Color.TRANSPARENT, 0, 12)); Ui.grow(p); par.add_child(p); var v := Ui.v(5); p.add_child(v); var h := Ui.h(8); v.add_child(h); var l := Ui.label(t, 19); Ui.grow(l); h.add_child(l); if right != "": h.add_child(Ui.label(right, 17, c)); 
	v.add_child(Ui.para(d, 16)); if pr >= 0.0: var b := Ui.bar(c, 6); b.value = clampf(pr, 0, 1); v.add_child(b)
func _tab_journal(b: PanelContainer) -> void:
	var h := Ui.h(26); b.add_child(h); var L := Ui.v(10); h.add_child(Ui.scroll(L)); L.add_child(Ui.label("Today", 24, Ui.GOLD, Ui.F_BOLD))
	for k in Profile.d.daily.goals: var g: Array = Profile.DAILY[k]; var dn: bool = Profile.d.daily.claimed.has(k); _card(L, g[0], "Reward " + Catalog.money(g[2]), 1.0 if dn else float(Profile.d.daily.prog.get(k, 0.0)) / g[1], Ui.GREEN if dn else Ui.GOLD, "Done" if dn else "")
	L.add_child(Ui.label("Ways to earn", 24, Ui.GOLD, Ui.F_BOLD)); var rb := Ui.button("Find a passenger", func(): close_all(); main.do("ride"), 1); L.add_child(rb)
	for m in main.acts.marks:
		if m.kind in ["trial", "park", "tour"]:
			var ok: bool = Profile.level() >= m.level; var best = Profile.d.best.get(m.id); var bt := "Unlocks at level %d" % m.level if not ok else ("" if best == null else ("Best " + Activities.clock(float(best)) if m.kind == "trial" else "Complete")); var hh := Ui.h(8); L.add_child(hh); _card(hh, m.name, {"trial": "Time challenge", "park": "Parking challenge", "tour": "Sightseeing tour"}[m.kind], -1, Ui.CYAN if ok else Ui.DIM, bt); var gb := Ui.button("Go", func(): main.set_dest(m.pos, m.name); close_all()); gb.disabled = not ok; hh.add_child(gb)
	var R := Ui.v(10); h.add_child(Ui.scroll(R)); R.add_child(Ui.label("Achievements   %d of %d" % [Profile.d.done.size(), Profile.ACHIEVE.size()], 24, Ui.GOLD, Ui.F_BOLD))
	for k in Profile.ACHIEVE: var a: Array = Profile.ACHIEVE[k]; var dn2: bool = Profile.d.done.has(k); _card(R, a[0], a[1], 1.0 if dn2 else Profile.stat(a[2]) / a[3], Ui.GREEN if dn2 else Ui.CYAN, "Done" if dn2 else Catalog.money(a[4]))
	R.add_child(Ui.label("Landmarks   %d of %d" % [Profile.d.found.size(), City.meta.landmarks.size()], 24, Ui.GOLD, Ui.F_BOLD))
	for l in City.meta.landmarks: var f: bool = Profile.d.found.has(l.id); _card(R, l.name if f else "Not discovered yet", City.area_name(Vector3(l.x, 0, l.z)), -1, Ui.GOLD, "Found" if f else "")
func _tab_garage(b: PanelContainer) -> void:
	var h := Ui.h(24); b.add_child(h); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); h.add_child(Ui.scroll(g)); var pv := Preview.new(); Ui.grow(pv, true); h.add_child(pv); pv.show_vehicle(Profile.d.current, Profile.d.vehicles[Profile.d.current])
	for id in Profile.d.vehicles: var c: Dictionary = Catalog.VEHICLES[id]; var bt := Ui.button("%s\n%s" % [c.name, c.type], func(): main.use_vehicle(id); refresh(), 3 if id == Profile.d.current else 0, 19); bt.custom_minimum_size.y = 78; Ui.grow(bt); g.add_child(bt); bt.mouse_entered.connect(func(): pv.show_vehicle(id, Profile.d.vehicles[id]))
func _tab_look(b: PanelContainer) -> void: _wardrobe(b, false)
func _tab_homes(b: PanelContainer) -> void:
	var v := Ui.v(10); b.add_child(Ui.scroll(v)); if Profile.d.homes.is_empty(): v.add_child(Ui.para("You do not own a home yet. Visit CT Estates in Fort to see what is available. Every home gives a fast travel point, a place to rest, rooms to design and a bonus on everything you earn.", 20)); v.add_child(Ui.button("Show me the way", func(): _goto("property_center"), 1))
	for id in Profile.d.homes: var p: Dictionary = Catalog.PROPERTIES[id]; var h := Ui.h(8); v.add_child(h); _card(h, p.name, p.about, -1, Ui.GOLD, "Earnings bonus %d percent" % p.bonus); var st := Bits.make("stars", Vector2(130, 30)); st.goal = Homes.stars(id); st.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(st); h.add_child(Ui.button("Go inside", func(): main.enter_home(id), 2, 20, 0.0, "home")); h.add_child(Ui.button("Travel here", func(): Profile.d.home = id; close_all(); main.travel(City.ll(p.lat, p.lon)), 1))
func _goto(id: String) -> void:
	for m in main.acts.marks:
		if m.id == id: main.set_dest(m.pos, m.name); close_all(); return
func _tab_multi(b: PanelContainer) -> void:
	var h := Ui.h(30); b.add_child(h); var L := Ui.v(12); Ui.grow(L); h.add_child(L); L.add_child(Ui.label("Your name", 18, Ui.DIM)); var nm := Ui.field("Your name", Profile.d.name, 18); L.add_child(nm); nm.text_changed.connect(func(t): Profile.d.name = Net.clean(t, 18) if t.strip_edges() != "" else "Traveller"; Profile.save())
	if Net.on:
		L.add_child(Ui.label(Net.session if Net.session != "" else "Connecting", 28, Ui.CYAN, Ui.F_BOLD))
		if Net.hosting: L.add_child(Ui.para("Friends on the same network will see your session automatically. They can also type this address:")); for ip in Net.local_ips(): L.add_child(Ui.label(ip, 26, Ui.GOLD, Ui.F_BOLD))
		else: L.add_child(Ui.para("Connected to " + Net.address))
		if not main.playing and Net.state == "online": L.add_child(Ui.button("Enter the city", func(): begin(), 1, 24))
		if main.playing and Net.hosting:
			L.add_child(Ui.label("Start a group cruise", 20, Ui.DIM)); for t in Activities.TRIALS.slice(0, 5): L.add_child(Ui.button(t[1], func(): Net.start_event({"kind": "race", "id": t[0]})))
		L.add_child(Ui.button("Leave session", func(): Net.leave()))
	else:
		L.add_child(Ui.label("Host a session", 24, Ui.GOLD, Ui.F_BOLD)); var tt := Ui.field("Session title", "", 24); L.add_child(tt); L.add_child(Ui.button("Host now", func(): Net.host(tt.text), 1, 22)); L.add_child(Ui.gap(8)); L.add_child(Ui.label("Join by address", 24, Ui.GOLD, Ui.F_BOLD)); var ad := Ui.field("For example 192.168.1.20", "", 40); L.add_child(ad); ad.text_submitted.connect(func(t): Net.join(t)); L.add_child(Ui.button("Join", func(): Net.join(ad.text)))
	var R := Ui.v(12); Ui.grow(R); h.add_child(R)
	if Net.on:
		R.add_child(Ui.label("Players   %d of %d" % [Net.players.size(), Net.MAX], 24, Ui.GOLD, Ui.F_BOLD)); for id in Net.players: var p: Dictionary = Net.players[id]; _card(R, p.name + ("  (host)" if id == 1 else ""), "Level %d, driving %s" % [int(p.level), Catalog.VEHICLES[p.veh].name], -1, Ui.GREEN, "You" if id == Net.my_id() else "")
		if Net.pings.has(1): R.add_child(Ui.label("Delay to host %d ms" % int(Net.pings[1]), 17, Ui.DIM))
	else: R.add_child(Ui.label("Sessions near you", 24, Ui.GOLD, Ui.F_BOLD)); lobby = Ui.v(10); R.add_child(lobby); _sessions()
	R.add_child(Ui.label("Voice chat", 24, Ui.GOLD, Ui.F_BOLD)); R.add_child(_toggle("Microphone", Config.data.mic, func(on): Config.put("mic", on); Net.mic(on))); R.add_child(_toggle("Open microphone, no key needed", Net.open_mic, func(on): Net.open_mic = on)); R.add_child(Ui.para("Hold V to talk. On a phone hold the Talk button. Press T to type a message."))
func _sessions() -> void:
	if not is_instance_valid(lobby): return
	for c in lobby.get_children(): c.queue_free()
	if Net.sessions.is_empty(): lobby.add_child(Ui.para("Searching your network. Ask a friend to host, or host one yourself."))
	for k in Net.sessions: var s: Dictionary = Net.sessions[k]; var h := Ui.h(8); lobby.add_child(h); _card(h, s.n, "Hosted by " + s.h, -1, Ui.GREEN, "%d of %d" % [s.p, s.m]); var b := Ui.button("Join" if s.ok else "Other version", func(): Net.join(k), 1); b.disabled = not s.ok or s.p >= s.m; h.add_child(b)
func _toggle(t: String, on: bool, cb: Callable) -> Control:
	var h := Ui.h(14); var l := Ui.label(t, 19, Ui.INK, Ui.F_REG); Ui.grow(l); h.add_child(l); var st := [on]; var b := Ui.button("On" if on else "Off", func(): pass, 3 if on else 0, 18, 90); b.pressed.connect(func(): st[0] = not st[0]; b.text = "On" if st[0] else "Off"; Ui.paint(b, 3 if st[0] else 0); cb.call(st[0])); h.add_child(b); return h
func _pick_row(par: Control, t: String, opts: Array, cur: int, cb: Callable) -> void:
	var h := Ui.h(8); par.add_child(h); var l := Ui.label(t, 19, Ui.INK, Ui.F_REG); Ui.grow(l); h.add_child(l); for i in opts.size(): h.add_child(Ui.button(opts[i], func(): cb.call(i); refresh(), 3 if i == cur else 0, 17))
func _tab_settings(b: PanelContainer) -> void:
	var h := Ui.h(40); b.add_child(h); var L := Ui.v(12); h.add_child(Ui.scroll(L)); var R := Ui.v(12); h.add_child(Ui.scroll(R)); var d: Dictionary = Config.data; L.add_child(Ui.label("Picture", 24, Ui.GOLD, Ui.F_BOLD)); _pick_row(L, "Quality", ["Smooth", "Balanced", "High", "Ultra"], int(d.quality), func(i): Config.put("quality", i))
	if not Config.is_mobile: L.add_child(_toggle("Full screen", d.fullscreen, func(on): Config.put("fullscreen", on)))
	_pick_row(L, "Speed units", ["Kilometres", "Miles"], int(d.units), func(i): Config.put("units", i)); _pick_row(L, "City traffic", ["Calm", "Normal", "Busy"], [0.5, 1.0, 1.5].find(float(d.traffic)), func(i): Config.put("traffic", [0.5, 1.0, 1.5][i])); _pick_row(L, "Length of a day", ["12 min", "24 min", "48 min"], [12.0, 24.0, 48.0].find(float(d.clock)), func(i): Config.put("clock", [12.0, 24.0, 48.0][i]))
	_pick_row(L, "Touch controls", ["Automatic", "Off", "On"], int(d.touch) + 1, func(i): Config.put("touch", i - 1)); L.add_child(_toggle("Invert camera", d.invert, func(on): Config.put("invert", on))); R.add_child(Ui.label("Sound", 24, Ui.GOLD, Ui.F_BOLD))
	for q in [["Master", "master"], ["Music", "music"], ["City and vehicles", "sfx"], ["Voice chat", "voice"], ["Camera speed", "sens"]]: var r := Ui.h(12); R.add_child(r); var l := Ui.label(q[0], 19, Ui.INK, Ui.F_REG); Ui.grow(l); r.add_child(l); r.add_child(Ui.slider(float(d[q[1]]), 0.0 if q[1] != "sens" else 0.2, 1.0 if q[1] != "sens" else 2.5, 0.05, func(x): Config.put(q[1], x)))
	R.add_child(Ui.gap(20)); if main.playing: R.add_child(Ui.button("Save and quit to desktop" if not Config.is_mobile else "Save", func(): Profile.save(); if not Config.is_mobile: get_tree().quit()))
## every line names what really happens, the key and the controller button. tests press each key
const HELP := [
	["On foot", [["Walk", "W A S D or arrow keys", "Left stick"], ["Run", "Hold Shift", "Press left stick"], ["Jump", "Space", "A"], ["Get in, enter, talk, use", "E or Enter", "Y"], ["Bring my vehicle here", "B", "Right"], ["Wave", "1", ""], ["Ayubowan greeting", "2", ""], ["Dance", "3", ""]]],
	["Driving", [["Drive and brake", "W and S, or up and down", "Right and left trigger"], ["Steer", "A and D, or left and right", "Left stick"], ["Drift and hand brake", "Space", "A"], ["Get out after stopping", "E or Enter", "Y"], ["Lights", "L", "Up"], ["Horn", "Hold H", "Left shoulder"], ["Passenger ride", "G", "Left"], ["Back to the road when slow", "R", "X"]]],
	["View and photos", [["Look around", "Mouse", "Right stick"], ["Zoom", "Mouse wheel", ""], ["Change view", "C", "Press right stick"], ["Photo mode on and off", "P", "Down"], ["Take the photo", "Click or E", "Y"]]],
	["Phone, map and menu", [["Phone", "N", "Right shoulder"], ["Map, outside your home", "M", "Back"], ["Menu, close a screen", "Esc or Tab", "Start"], ["Stop an activity", "X", "B"], ["Set a route", "Click on the map", ""]]],
	["Design your home", [["Open the design board", "E inside your home", "Y"], ["Move the thing in hand", "Mouse or arrow keys", ""], ["Place it", "Click or Enter", ""], ["Turn it", "R", ""], ["Store it away", "Delete", ""], ["Cancel", "X or Esc", ""], ["Pick up a placed thing", "Click it", ""], ["Move the view", "W A S D", ""], ["Turn and zoom the view", "Right drag, mouse wheel", ""]]],
	["Friends on your network", [["Text chat", "T, then Enter to send", ""], ["Talk", "Hold V", ""]]]]
const HELP_TOUCH := [["Walk or steer", "Stick on the left"], ["Look around", "Drag on the empty screen"], ["Run and Jump", "Buttons on the right"], ["Go, Brake, Drift, Horn, Light", "Buttons while driving"], ["Get in, enter, talk, use", "Use"], ["Bring my vehicle here", "Car"], ["Change view", "View"], ["Photo", "Photo, then Snap"], ["Phone and Menu", "Buttons at the edge"], ["Place a thing at home", "Drag it, then press Place"], ["Turn the view at home", "Two fingers"]]
func _tab_help(b: PanelContainer) -> void:
	var out := Ui.h(26); Ui.grow(out); b.add_child(Ui.scroll(out)); var cols := [Ui.v(16), Ui.v(16)]; for c in cols: Ui.grow(c); out.add_child(c)
	if Config.touch():
		for i in HELP_TOUCH.size(): _help_row(cols[i % 2], HELP_TOUCH[i][0], HELP_TOUCH[i][1], "")
		return
	for i in HELP.size():
		var c: VBoxContainer = cols[[0, 1, 0, 1, 0, 1][i]]; var p := Ui.panel(16); c.add_child(p); var v := Ui.v(7); p.add_child(v); v.add_child(Ui.label(HELP[i][0], 22, Ui.GOLD, Ui.F_BOLD))
		for q in HELP[i][1]: _help_row(v, q[0], q[1], q[2])
func _help_row(v: Container, what: String, key: String, pad: String) -> void:
	var h := Ui.h(12); v.add_child(h); var l := Ui.label(what, 18, Ui.INK, Ui.F_REG); Ui.grow(l); h.add_child(l); h.add_child(Ui.label(key, 18, Ui.CYAN, Ui.F_BOLD))
	if pad != "": h.add_child(Ui.label("Pad: " + pad, 14, Ui.DIM, Ui.F_REG))
func _tab_credits(b: PanelContainer) -> void:
	var v := Ui.v(12); b.add_child(Ui.scroll(v)); v.add_child(Ui.label("Codexus Technologies", 34, Ui.CYAN, Ui.F_BOLD)); for t in ["Colombo Cruise is created and published by Codexus Technologies.", "The city follows the real coordinates of roads, water, parks and landmarks in Colombo. Smaller lanes and ordinary buildings are imagined.", "Built with Godot Engine, MIT licence, copyright Juan Linietsky, Ariel Manzur and contributors.", "Walking and running use motion from the CMU Graphics Lab Motion Capture Database, mocap.cs.cmu.edu, created with funding from NSF EIA 0196217.", "AdLab, Codexus Technologies, CT Agro, CT Electronics, CT Estates, CT Motors, CT Publications, EWOWE, Flaventia, Savion, VAGRONA and XIVIX appear with their own logos and artwork, supplied by Codexus Technologies.", "The human base shape and rig come from MakeHuman, released as CC0.", "Fonts are Outfit and Noto Sans Sinhala, SIL Open Font License.", "The vehicles are original designs made for this game. Colombo Cruise is not connected to the owners of the real landmarks it celebrates."]: v.add_child(Ui.para(t, 20))

# ---------- shops ----------
func _shop(kind: String, again: bool) -> void:
	match kind:
		"vehicle_center": _vshop()
		"property_center": _pshop()
		"clothing_center": var v := _frame("The collection", "Designed for the ocean city. You see the pieces made for your body", "vagrona"); var b := Ui.panel(20); Ui.grow(b, true); v.add_child(b); _wardrobe(b, true)
		"customization_center": _cshop()
		_: _bshop(kind)
	if Careers.B.has(kind):   # every store has work for you
		var hd: HBoxContainer = scr.get_child(1).get_child(0).get_child(0); var wb := Ui.button("Work here", func(): open("work_" + kind), 1, 20, 0.0, "work"); wb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; hd.add_child(wb); hd.move_child(wb, hd.get_child_count() - 3)
	if not again: Ui.pop(scr.get_child(1))
## one page for every other family store: a big moving advert, then what you can buy
func _bshop(kind: String) -> void:
	var sd: Array = Stores.brand(kind); var nm := kind; for s in City.meta.shops: if s.id == kind: nm = s.name
	var v := _frame(nm, Catalog.STORES.get(kind, ""), sd[1]); var h := Ui.h(22); Ui.grow(h, true); v.add_child(h)
	var L := Ui.panel(14); Ui.grow(L, true); L.size_flags_stretch_ratio = 0.95; h.add_child(L); var lv := Ui.v(14); L.add_child(lv); for k in 2: var ar := AspectRatioContainer.new(); ar.ratio = 2.0; Ui.grow(ar, true); lv.add_child(ar); var ad := Reel.ad(sd[2]); ad.t = k * 4.5 + k * 2.2; ar.add_child(ad)
	var bt := Ui.h(12); lv.add_child(bt); if main.boost_t > 0.0: bt.add_child(Ui.label("Juice boost %d s" % int(main.boost_t), 18, Ui.GREEN))
	if Profile.buff_t > 0.0: bt.add_child(Ui.label("Earning %d percent more for %d s" % [int(Profile.buff_pct), int(Profile.buff_t)], 18, Ui.GOLD))
	lv.add_child(Ui.para("Things you keep add %.1f percent to everything you earn so far." % Profile.keep_bonus(), 18))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12); h.add_child(Ui.scroll(g)); var i := 0
	for id in Catalog.GOODS:
		var it: Dictionary = Catalog.GOODS[id]; if it.shop != kind: continue
		var c := Ui.panel(14); Ui.grow(c); g.add_child(c); var cv := Ui.v(8); c.add_child(cv); var own: bool = it.use == "keep" and Profile.d.goods.has(id); var lock: bool = Profile.level() < int(it.level)
		if it.pic[0] in ["product", "item"]: var im := TextureRect.new(); im.texture = load("res://assets/brands/%s_%s.png" % [it.pic[0], str(it.pic[1])]); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.custom_minimum_size.y = 150; cv.add_child(im); c.mouse_entered.connect(func(): im.pivot_offset = im.size / 2; im.create_tween().tween_property(im, "scale", Vector2.ONE * 1.08, 0.2).set_trans(Tween.TRANS_BACK)); c.mouse_exited.connect(func(): im.create_tween().tween_property(im, "scale", Vector2.ONE, 0.2))
		else: var im2 := Reel.ad([it.pic[1], 1]); im2.custom_minimum_size.y = 150; cv.add_child(im2)
		cv.add_child(Ui.label(it.name, 21, Ui.INK, Ui.F_BOLD)); var ab := Ui.para(it.about, 16); ab.size_flags_vertical = Control.SIZE_EXPAND_FILL; cv.add_child(ab)
		var pr := Ui.h(10); cv.add_child(pr); pr.add_child(Bits.price(Profile.price(id), own, int(it.level))); var b := Ui.button("Owned" if own else ("Locked" if lock else "Buy"), func(): _take(id), 2, 18, 0.0, "check" if own else ("lock" if lock else "cart")); Ui.grow(b); Ui.disable(b, own or lock); pr.add_child(b); Ui.pop(c, i); i += 1
	_furniture(g, kind)
func _take(id: String) -> void:
	var it: Dictionary = Catalog.GOODS[id]; var go := func():
		var r := Profile.buy_good(id)
		if r == "" and it.use == "juice": main.boost_t = maxf(main.boost_t, float(it.t))
		if r == "": Sfx.ui("reward"); toast("Enjoy" if it.use != "keep" else "It is yours", it.name, "star")
		else: Sfx.ui("fail"); toast("Not this time", r, "info")
		refresh()
	if int(it.price) < 700: go.call()
	else: _confirm(it.name, "Price %s. You will have %s left." % [Catalog.money(Profile.price(id)), Catalog.money(maxi(0, int(Profile.d.money) - Profile.price(id)))], go)
func _confirm(t: String, d: String, cb: Callable) -> void:
	var o := ColorRect.new(); o.color = Color(0, 0.01, 0.04, 0.6); o.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(o); var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); o.add_child(c); var p := Ui.panel(28); c.add_child(p); var v := Ui.v(14); v.custom_minimum_size.x = 420; p.add_child(v); v.add_child(Ui.label(t, 28, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.para(d, 20)); var h := Ui.h(12); v.add_child(h); var y := Ui.button("Yes, buy it", func(): o.queue_free(); cb.call(), 2, 22, 0.0, "bag"); Ui.grow(y); h.add_child(y); var n := Ui.button("Not now", func(): o.queue_free(), 0, 22); Ui.grow(n); h.add_child(n); y.grab_focus(); Ui.pop(p)
func _buy(kind: String, id: String, name: String, price: int) -> void:
	_confirm(name, "Price %s. You will have %s left." % [Catalog.money(price), Catalog.money(maxi(0, int(Profile.d.money) - price))], func():
		var r := Profile.buy(kind, id)
		if r == "": Sfx.ui("reward"); toast("It is yours", name, "star"); if kind == "vehicle": main.use_vehicle(id)
		if r != "": Sfx.ui("fail"); toast("Not this time", r, "info")
		refresh())
var sel_v := ""
func _vshop() -> void:
	var v := _frame("CT Motors", "The complete Savion range, from three wheelers to sports cars", "savion"); var h := Ui.h(22); Ui.grow(h, true); v.add_child(h); var g := Ui.v(8); var sc := Ui.scroll(g); sc.size_flags_stretch_ratio = 0.62; h.add_child(sc); var p := Ui.panel(20); Ui.grow(p, true); h.add_child(p); var pvv := Ui.v(8); p.add_child(pvv); var pv := Preview.new(); Ui.grow(pv, true); pvv.add_child(pv); var info := Ui.v(8); pvv.add_child(info)
	var show := func(id: String):
		sel_v = id; var c: Dictionary = Catalog.VEHICLES[id]; pv.show_vehicle(id, Profile.d.vehicles.get(id, {"paint": ["c8102e", "9aa3ab", "00b8d4", "f4f4f0"][hash(id) % 4]}))
		for q in info.get_children(): q.queue_free()
		var hh := Ui.h(12); info.add_child(hh); var t := Ui.label(c.name, 34, Ui.INK, Ui.F_BOLD); Ui.grow(t); hh.add_child(t); hh.add_child(Ui.label(c.type, 20, Ui.CYAN)); hh.add_child(Bits.price(int(c.price), Profile.owns("vehicle", id), int(c.level))); info.add_child(Ui.para(c.about, 19)); var st := Ui.h(18); info.add_child(st)
		for q in [["Top speed", c.top / 310.0], ["Pickup", c.acc / 12.5], ["Grip", (c.grip - 0.7) / 0.65]]: var sv := Ui.v(4); Ui.grow(sv); st.add_child(sv); sv.add_child(Ui.label(q[0], 16, Ui.DIM, Ui.F_REG)); var b := Ui.bar(Ui.CYAN, 9); sv.add_child(b); b.create_tween().tween_property(b, "value", q[1], 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var own: bool = Profile.owns("vehicle", id); var lock: bool = Profile.level() < c.level; var bb := Ui.button("Drive this one" if own else ("Unlocks at level %d" % c.level if lock else "Buy for " + Catalog.money(c.price)), func(): _v_act(id), 1 if own else 2, 24, 0.0, "wheel" if own else ("lock" if lock else "cart")); Ui.disable(bb, lock and not own); info.add_child(bb)
	for id in Catalog.VEHICLES: var c: Dictionary = Catalog.VEHICLES[id]; var own: bool = Profile.owns("vehicle", id); var b := Ui.button("%s\n%s   %s" % [c.name, c.type, "Owned" if own else ("Level %d" % c.level if Profile.level() < c.level else Catalog.money(c.price))], func(): show.call(id), 3 if own else 0, 18); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 68; g.add_child(b)
	show.call(sel_v if sel_v != "" else "kaputa")
func _v_act(id: String) -> void:
	if Profile.owns("vehicle", id): main.use_vehicle(id); close_all(); return
	var c: Dictionary = Catalog.VEHICLES[id]; _buy("vehicle", id, c.name, c.price)
func _c_act(id: String, put: Callable) -> void:
	if Profile.owns("cloth", id): put.call(slot, id); refresh(); return
	var c: Dictionary = Catalog.CLOTHES[id]; _buy("cloth", id, c.name, c.price)
func _mark(bs: Array, k: int) -> void:
	for j in bs.size(): Ui.paint(bs[j], 3 if j == k else 0)
var est_tab := "homes"
func _pshop() -> void:
	var v := _frame("CT Estates", "Homes across the city, and everything to furnish them", "estates"); var tb := Ui.h(8); v.add_child(tb)
	for q in [["homes", "Homes", "home"], ["interior", "Interiors", "brush"]]: tb.add_child(Ui.button(q[1], func(): est_tab = q[0]; refresh(), 3 if est_tab == q[0] else 0, 19, 190.0, q[2]))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 16); v.add_child(Ui.scroll(g)); var i := 0
	if est_tab == "interior": g.columns = 4; _furniture(g, "property_center"); return
	for id in Catalog.PROPERTIES:
		var p: Dictionary = Catalog.PROPERTIES[id]; var c := Ui.panel(18); Ui.grow(c); g.add_child(c); var h := Ui.h(16); c.add_child(h); var art := TextureRect.new(); art.texture = load("res://assets/brands/estate_%s.jpg" % id); art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; art.clip_contents = true; art.custom_minimum_size = Vector2(230, 160); h.add_child(art); var iv := Ui.v(6); Ui.grow(iv); h.add_child(iv); iv.add_child(Ui.label(p.name, 23, Ui.INK, Ui.F_BOLD)); iv.add_child(Ui.para(p.about, 17)); var sh: Array = Homes.SHELL[id]; iv.add_child(Ui.label("%d square metres   bonus %d percent" % [int(sh[0] * sh[1]), p.bonus], 17, Ui.GREEN)); var own: bool = Profile.owns("home", id); var lock: bool = Profile.level() < p.level; var hr := Ui.h(10); iv.add_child(hr); hr.add_child(Bits.price(int(p.price), own, int(p.level))); var b := Ui.button("Go inside" if own else ("Locked" if lock else "Buy"), func(): main.enter_home(id) if own else _buy("home", id, p.name, p.price), 1 if own else 2, 18, 0.0, "home" if own else ("lock" if lock else "cart")); Ui.grow(b); Ui.disable(b, lock and not own); hr.add_child(b); Ui.pop(c, i); i += 1
## things for the home that a store sells
func _furniture(g: GridContainer, kind: String) -> int:
	var i := 0
	for id in Homes.F:
		if Homes.F[id][0] != kind or int(Homes.F[id][2]) == 0: continue
		var c := Ui.panel(12); Ui.grow(c); g.add_child(c); var cv := Ui.v(6); c.add_child(cv); var im := TextureRect.new(); im.texture = load("res://assets/brands/home_%s.png" % id); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.custom_minimum_size.y = 130; cv.add_child(im); cv.add_child(Ui.label(Homes.name_of(id), 19, Ui.INK, Ui.F_BOLD)); cv.add_child(Ui.label("For your home   comfort %d" % int(Homes.F[id][6]), 15, Ui.DIM, Ui.F_REG)); var lock := Profile.level() < Homes.level_of(id); var n := Homes.stock(id); cv.add_child(Bits.price(Homes.price_of(id), false, Homes.level_of(id)))
		var b := Ui.button("Locked" if lock else "Buy" + ("   %d in store" % n if n else ""), func(): var e := Homes.buy(id); Sfx.ui("reward" if e == "" else "fail"); toast("Delivered to your home" if e == "" else "Not this time", Homes.name_of(id) if e == "" else e, "home"); refresh(), 2, 16, 0.0, "lock" if lock else "cart"); Ui.disable(b, lock); cv.add_child(b); Ui.pop(c, mini(i, 8)); i += 1
	return i
var slot := "top"
func refit(lk: Dictionary, put: Callable) -> void:   ## swaps pieces that are not made for this body
	for q in ["top", "bot"]: if not Catalog.fits(String(lk[q]), lk.sex): put.call(q, {"top": "tshirt", "bot": "jeans"}[q])
func _wardrobe(b: PanelContainer, shop: bool) -> void:
	var h := Ui.h(24); b.add_child(h); var pv := Preview.new(); Ui.grow(pv, true); pv.size_flags_stretch_ratio = 0.75; h.add_child(pv); var lk := Profile.look(); pv.show_person(Profile.resolve(lk)); var R := Ui.v(12); h.add_child(Ui.scroll(R))
	var put := func(k: String, x): lk[k] = x; Profile.d.look = lk.duplicate(); pv.show_person(Profile.resolve(lk)); Profile.save(); if main.playing: Profile.inventory_changed.emit()
	if not shop:
		_pick_row(R, "Body", ["Man", "Woman"], 0 if lk.sex == "male" else 1, func(i): put.call("sex", ["male", "female"][i]); put.call("hairstyle", ["short", "long"][i]); refit(lk, put); refresh())
		_pick_row(R, "Hair", ["Short", "Long"], 0 if lk.hairstyle == "short" else 1, func(i): put.call("hairstyle", ["short", "long"][i]))
		R.add_child(Ui.label("Skin", 18, Ui.DIM)); _sw(R, Person.SKINS.map(func(c): return Color(c.r * 0.86, c.g * 0.84, c.b * 0.83)), func(i): put.call("skin", i), int(lk.skin)); R.add_child(Ui.label("Hair colour", 18, Ui.DIM)); _sw(R, Person.HAIRS.map(func(c): return c.lightened(0.06)), func(i): put.call("hair", i), int(lk.hair))
	var tb := Ui.h(6); R.add_child(tb); for q in [["top", "Tops"], ["bot", "Bottoms"], ["shoe", "Shoes"], ["hat", "Hats"], ["glass", "Glasses"], ["bag", "Bags"]]: var x := Ui.button(q[1], func(): slot = q[0]; refresh(), 3 if slot == q[0] else 0, 17); Ui.grow(x); tb.add_child(x)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); R.add_child(g)
	for id in Catalog.CLOTHES:
		var c: Dictionary = Catalog.CLOTHES[id]; if c.slot != slot or not Catalog.fits(id, lk.sex): continue
		var own: bool = Profile.owns("cloth", id); if not own and not shop: continue
		var lock: bool = Profile.level() < c.level and not own; var bt := Ui.button(c.name + "\n" + ("Wearing" if lk[slot] == id else ("Owned" if own else ("Level %d" % c.level if lock else Catalog.money(c.price)))), func(): _c_act(id, put), 3 if lk[slot] == id else 0, 18); bt.text += "   " + {"": "Unisex", "m": "Men", "w": "Women"}[c.get("fit", "")]; bt.custom_minimum_size.y = 74; bt.disabled = lock; Ui.grow(bt); g.add_child(bt)
		if not own: bt.mouse_entered.connect(func(): var t := lk.duplicate(); t[slot] = id; pv.show_person(Profile.resolve(t))); bt.mouse_exited.connect(func(): pv.show_person(Profile.resolve(lk)))
	if Catalog.CLOTHES.get(lk[slot], {}).has("c"): R.add_child(Ui.para("This piece keeps the colours of its design."))
	elif slot != "glass": R.add_child(Ui.label("Colour", 18, Ui.DIM)); _sw(R, Catalog.SWATCH.map(func(c): return Color(c)), func(i): put.call(slot + "_c", Catalog.SWATCH[i]), Catalog.SWATCH.find(String(lk.get(slot + "_c", ""))))
	if not shop: R.add_child(Ui.gap(4)); R.add_child(Ui.button("Find the VAGRONA store", func(): _goto("clothing_center")))
func _sw(par: Control, cols: Array, cb: Callable, cur: int) -> void:
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 8); par.add_child(f); var all := []
	for i in cols.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(44, 44); var mk := func(on): for s in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(s, Ui.box(cols[i], 22, Color.WHITE if on else Color(1, 1, 1, 0.2), 3 if on else 1, 0))
		mk.call(i == cur); all.append(mk); b.pressed.connect(func(): all.map(func(m): m.call(m == mk)); Sfx.ui("click"); cb.call(i)); f.add_child(b)
func _cshop() -> void:
	var id: String = Profile.d.current; var sp: Dictionary = Profile.d.vehicles[id].duplicate(); var v := _frame("CT Motors Studio", "Paint and wheels for your " + Catalog.VEHICLES[id].name, "motors"); var h := Ui.h(24); Ui.grow(h, true); v.add_child(h); var p := Ui.panel(12); Ui.grow(p, true); h.add_child(p); var pv := Preview.new(); p.add_child(pv); pv.show_vehicle(id, sp); var rp := Ui.panel(20); Ui.grow(rp, true); rp.size_flags_stretch_ratio = 0.7; h.add_child(rp); var R := Ui.v(12); rp.add_child(Ui.scroll(R)); var pay: Array = [null]
	var up := func(): pv.item.spec = sp.duplicate(); pv.item.restyle(); var c := Profile.style_price(id, sp); pay[0].text = "Choose something new" if c == 0 else "Apply for " + Catalog.money(c); pay[0].disabled = c == 0
	var pk := Catalog.PAINTS.keys(); var name_l := Ui.label("Paint   " + Catalog.PAINTS[sp.paint], 20, Ui.GOLD); R.add_child(name_l); _sw(R, pk.map(func(c): return Color(c)), func(i): sp.paint = pk[i]; name_l.text = "Paint   " + Catalog.PAINTS[pk[i]]; up.call(), pk.find(sp.paint))
	R.add_child(Ui.label("Finish", 20, Ui.GOLD)); var fr := GridContainer.new(); fr.columns = 2; R.add_child(fr); var fb := []
	for k in Catalog.FINISH: var b := Ui.button("%s  %s" % [Catalog.FINISH[k][0], "" if Catalog.FINISH[k][1] == 0 else Catalog.money(Catalog.FINISH[k][1])], func(): sp.finish = int(k); up.call(); _mark(fb, int(k)), 3 if int(k) == int(sp.finish) else 0, 17); Ui.grow(b); fb.append(b); fr.add_child(b)
	var rk := Catalog.RIMS.keys(); var rl := Ui.label("Wheels   " + Catalog.RIMS[sp.rim][0], 20, Ui.GOLD); R.add_child(rl); _sw(R, rk.map(func(c): return Color(c)), func(i): sp.rim = rk[i]; rl.text = "Wheels   %s  %s" % [Catalog.RIMS[rk[i]][0], "" if Catalog.RIMS[rk[i]][1] == 0 else Catalog.money(Catalog.RIMS[rk[i]][1])]; up.call(), rk.find(sp.rim))
	pay[0] = Ui.button("", func():
		var r := Profile.restyle(id, sp)
		if r == "": Sfx.ui("reward"); toast("Looking great", Catalog.VEHICLES[id].name + " has a new style", "star"); refresh()
		else: Sfx.ui("fail"); toast("Not this time", r, "info"), 2, 22); R.add_child(pay[0]); R.add_child(Ui.button("Change my own style", func(): open("menu_look"))); up.call()
func _home(id: String) -> void:
	var p: Dictionary = Catalog.PROPERTIES[id]; var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(c); var b := Ui.panel(28); c.add_child(b); var v := Ui.v(12); v.custom_minimum_size.x = 480; b.add_child(v); v.add_child(Ui.label(p.name, 32, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.para(p.about, 20))
	if Profile.owns("home", id):
		Profile.d.home = id; if not main.home: v.add_child(Ui.button("Go inside", func(): main.enter_home(id), 1, 23, 0.0, "home"))
		for q in [["Rest until sunrise", 6.0], ["Rest until noon", 12.0], ["Rest until sunset", 17.4], ["Rest until night", 20.0]]: v.add_child(Ui.button(q[0], func(): close_all(); main.rest(q[1]), 0, 21))
	else: v.add_child(Ui.para("Available at CT Estates for %s from level %d." % [Catalog.money(p.price), p.level], 20)); v.add_child(Ui.button("Show me the way", func(): _goto("property_center"), 1))
	v.add_child(Ui.button("Close", func(): close_all())); Ui.pop(b)
func _welcome() -> void:
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(c); var b := Ui.panel(30); c.add_child(b); var h := Ui.h(30); b.add_child(h); var pv := Preview.new(); pv.custom_minimum_size = Vector2(380, 560); h.add_child(pv); var v := Ui.v(14); v.custom_minimum_size.x = 520; h.add_child(v); var lk := Profile.look(); pv.show_person(Profile.resolve(lk)); v.add_child(Ui.label("Welcome to Colombo", 34, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.para("You have a small car, a little money and a whole city by the sea. Who will you be?", 20)); var nm := Ui.field("Your name", "", 18); v.add_child(nm)
	var put := func(k, x): lk[k] = x; Profile.d.look = lk.duplicate(); pv.show_person(Profile.resolve(lk))
	var r := Ui.h(10); v.add_child(r); for q in [["Man", "male", "short"], ["Woman", "female", "long"]]: var x := Ui.button(q[0], func(): put.call("sex", q[1]); put.call("hairstyle", q[2]), 0, 20); Ui.grow(x); r.add_child(x)
	v.add_child(Ui.label("Skin", 18, Ui.DIM)); _sw(v, Person.SKINS.map(func(q): return Color(q.r * 0.86, q.g * 0.84, q.b * 0.83)), func(i): put.call("skin", i), int(lk.skin)); v.add_child(Ui.label("Shirt colour", 18, Ui.DIM)); _sw(v, Catalog.SWATCH.map(func(q): return Color(q)), func(i): put.call("top_c", Catalog.SWATCH[i]), 0); v.add_child(Ui.button("Begin my journey", func(): Profile.d.name = Net.clean(nm.text, 18) if nm.text.strip_edges() != "" else "Traveller"; Profile.d.first = false; Profile.save(); Net.refresh_me(); close_all(); fade(func(): main.start_game()), 1, 24)); Ui.pop(b)
