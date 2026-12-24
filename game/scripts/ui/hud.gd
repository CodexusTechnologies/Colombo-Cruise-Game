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
var money_l: Label; var money_v := 0.0; var lvl_l: Label; var xp_b: ProgressBar; var clock_l: Label; var prompt_p: PanelContainer; var prompt_l: Label; var key_l: Label
var act_p: PanelContainer; var act_t: Label; var act_d: Label; var act_c: Label; var act_b: ProgressBar; var dest_l: Label; var tip_p: PanelContainer; var tip_l: Label
var chat_box: VBoxContainer; var chat_in: LineEdit; var chat_p: Control; var mini: MapView; var fade_r: ColorRect; var area_l: Label; var area_s: Label; var net_l: Label; var photo_c: Control; var titlec: Control; var load_c: Control; var peers: VBoxContainer
var lobby: VBoxContainer
var tips_seen := {}

func _ready() -> void: pass
func boot() -> void:
	layer = 5; root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	load_c = ColorRect.new(); load_c.color = Ui.NAVY; load_c.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(load_c); var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); load_c.add_child(cc); var v := Ui.v(26); cc.add_child(v)
	var lg := TextureRect.new(); lg.texture = load("res://assets/ui/codexus_logo.png"); lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; lg.custom_minimum_size = Vector2(540, 150); v.add_child(lg); var l := Ui.label("Waking up Colombo", 22, Ui.DIM, Ui.F_REG); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	Net.status.connect(func(t, s): toast("Local play", t, "info" if s != "online" else "place"); _net_text(); if scr_name == "menu_multi": refresh())
	Net.sessions_changed.connect(func(): if scr_name == "menu_multi": _sessions()); Net.players_changed.connect(func(): _peers(); if scr_name == "menu_multi": refresh()); Net.chat.connect(on_chat)
	Profile.toast.connect(toast); Profile.leveled.connect(level_up); Profile.xp_changed.connect(func(_a, _b): _xp()); Profile.money_changed.connect(func(_a, dl): if money_l and dl != 0: float_money(dl))
	fade_r = ColorRect.new(); fade_r.color = Color(0.01, 0.02, 0.05, 0); fade_r.set_anchors_preset(Control.PRESET_FULL_RECT); fade_r.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(fade_r)
	toasts = Ui.v(10); toasts.set_anchors_preset(Control.PRESET_CENTER_TOP); toasts.position = Vector2(-240, 92); toasts.custom_minimum_size = Vector2(480, 0); toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(toasts)

# ---------- title ----------
func ready_title() -> void:
	var t := create_tween(); t.tween_property(load_c, "modulate:a", 0.0, 1.0).set_delay(0.0 if Config.shot else 0.6); t.tween_callback(load_c.queue_free); titlec = Control.new(); titlec.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(titlec); root.move_child(titlec, 0)
	var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([Color(0.02, 0.03, 0.09, 0.92), Color(0.02, 0.03, 0.09, 0.0)]); gt.gradient = gr; gt.fill_to = Vector2(0.62, 0.0); g.texture = gt; g.set_anchors_preset(Control.PRESET_FULL_RECT); g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; g.stretch_mode = TextureRect.STRETCH_SCALE; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; titlec.add_child(g)
	var v := Ui.v(12); v.set_anchors_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 96; v.offset_right = 620; v.offset_top = 60; v.offset_bottom = -50; v.alignment = BoxContainer.ALIGNMENT_CENTER; titlec.add_child(v)
	var si := Ui.label("කොළඹ", 46, Ui.GOLD, Ui.F_SI); v.add_child(si); var a := Ui.label("COLOMBO", 104, Ui.INK, Ui.F_BOLD); a.add_theme_constant_override("line_spacing", 0); v.add_child(a); var b := Ui.label("CRUISE", 104, Ui.CYAN, Ui.F_BOLD); v.add_child(b); v.add_theme_constant_override("separation", -8)
	var m := Ui.v(12); var sp := Ui.gap(26); v.add_child(sp); v.add_child(Ui.label("Drive, explore and enjoy the ocean city", 22, Ui.DIM, Ui.F_REG)); v.add_child(Ui.gap(34)); v.add_child(m)
	var btn := [["Start cruising" if Profile.d.first else "Continue", func(): begin(), 1], ["Play together", func(): open("menu_multi"), 0], ["Settings", func(): open("menu_settings"), 0], ["Credits", func(): open("menu_credits"), 0]]
	if not OS.has_feature("mobile"): btn.append(["Quit", func(): get_tree().quit(), 0])
	for q in btn: var bb := Ui.button(q[0], q[1], q[2], 24, 340); bb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; m.add_child(bb)
	var i := 0
	for c in v.get_children() + m.get_children(): Ui.pop(c, i, Vector2(0, 1)); i += 1
	m.get_child(0).grab_focus()
	var f := Ui.label("Codexus Technologies   Version " + String(ProjectSettings.get_setting("application/config/version")), 16, Color(1, 1, 1, 0.6), Ui.F_REG); f.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); f.grow_horizontal = Control.GROW_DIRECTION_BEGIN; f.offset_right = -36; f.offset_bottom = -26; f.grow_vertical = Control.GROW_DIRECTION_BEGIN; titlec.add_child(f)
func begin() -> void:
	close_all()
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
	var tp := TouchPad.new(); tp.main = main; hud.add_child(tp); var tl := Ui.panel(14); tl.position = Vector2(26, 24); hud.add_child(tl); var h := Ui.h(16); tl.add_child(h)
	var lv := PanelContainer.new(); lv.add_theme_stylebox_override("panel", Ui.box(Ui.CYAN, 14, Color.TRANSPARENT, 0, 8)); lv.custom_minimum_size = Vector2(56, 56); lvl_l = Ui.label("1", 28, Ui.NAVY, Ui.F_BOLD); lvl_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lv.add_child(lvl_l); h.add_child(lv); var v := Ui.v(4); h.add_child(v); money_l = Ui.label("Rs 0", 28, Ui.INK, Ui.F_BOLD); money_l.custom_minimum_size.x = 190; v.add_child(money_l); xp_b = Ui.bar(Ui.CYAN, 7); v.add_child(xp_b); money_v = Profile.d.money
	var tr := Ui.panel(12); tr.set_anchors_preset(Control.PRESET_TOP_RIGHT); tr.grow_horizontal = Control.GROW_DIRECTION_BEGIN; tr.offset_right = -26 if not Config.touch() else -120; tr.offset_left = tr.offset_right; tr.offset_top = 24; hud.add_child(tr); var tv := Ui.h(18); tr.add_child(tv); net_l = Ui.label("", 18, Ui.GREEN, Ui.F_REG); tv.add_child(net_l); clock_l = Ui.label("", 24, Ui.INK, Ui.F_BOLD); tv.add_child(clock_l)
	peers = Ui.v(6); peers.set_anchors_preset(Control.PRESET_TOP_RIGHT); peers.grow_horizontal = Control.GROW_DIRECTION_BEGIN; peers.offset_right = -30; peers.offset_left = -30; peers.offset_top = 92; peers.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(peers)
	var mp := Panel.new(); mp.add_theme_stylebox_override("panel", Ui.box(Ui.NAVY, 124, Color(0.45, 0.85, 1.0, 0.55), 3, 0)); mp.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW; mp.size = Vector2(248, 248); mp.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); mp.position = Vector2(28, -276) if not Config.touch() else Vector2(28, 0); mp.offset_left = 28; mp.offset_right = 276; mp.offset_top = -276; mp.offset_bottom = -28; mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Config.touch(): mp.set_anchors_preset(Control.PRESET_TOP_LEFT); mp.offset_left = 28; mp.offset_top = 112; mp.offset_right = 218; mp.offset_bottom = 302
	hud.add_child(mp); mini = MapView.new(); mini.main = main; mini.set_anchors_preset(Control.PRESET_FULL_RECT); mp.add_child(mini)
	dest_l = Ui.label("", 18, Ui.GOLD); dest_l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); dest_l.offset_left = 292; dest_l.offset_top = -62; hud.add_child(dest_l); dest_l.add_theme_constant_override("outline_size", 8); dest_l.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.7))
	var g := Gauge.new(); g.main = main; g.custom_minimum_size = Vector2(210, 210); g.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); g.offset_left = -240; g.offset_top = -240; g.offset_right = -30; g.offset_bottom = -30; hud.add_child(g)
	if Config.touch(): g.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); g.offset_left = -105; g.offset_right = 105; g.offset_top = -220; g.offset_bottom = -10; g.scale = Vector2(0.8, 0.8)
	prompt_p = Ui.panel(10); prompt_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); prompt_p.grow_horizontal = Control.GROW_DIRECTION_BOTH; prompt_p.offset_top = -150 if not Config.touch() else -290; prompt_p.offset_bottom = prompt_p.offset_top + 56; hud.add_child(prompt_p); var ph := Ui.h(12); prompt_p.add_child(ph); var kp := PanelContainer.new(); kp.add_theme_stylebox_override("panel", Ui.box(Ui.INK, 9, Color.TRANSPARENT, 0, 6)); key_l = Ui.label("E" if not Config.touch() else "Use", 20, Ui.NAVY, Ui.F_BOLD); key_l.custom_minimum_size.x = 24; key_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kp.add_child(key_l); ph.add_child(kp); prompt_l = Ui.label("", 21); ph.add_child(prompt_l); prompt_p.visible = false
	act_p = Ui.panel(16); act_p.set_anchors_preset(Control.PRESET_CENTER_TOP); act_p.grow_horizontal = Control.GROW_DIRECTION_BOTH; act_p.offset_top = 24; hud.add_child(act_p); var av := Ui.v(6); av.custom_minimum_size.x = 430; act_p.add_child(av); var ah := Ui.h(12); av.add_child(ah); act_t = Ui.label("", 22, Ui.INK, Ui.F_BOLD); Ui.grow(act_t); ah.add_child(act_t); act_c = Ui.label("", 26, Ui.GOLD, Ui.F_BOLD); ah.add_child(act_c); act_d = Ui.label("", 18, Ui.DIM, Ui.F_REG); av.add_child(act_d); act_b = Ui.bar(Ui.GOLD, 6); av.add_child(act_b); act_p.visible = false
	area_l = Ui.label("", 62, Ui.INK, Ui.F_BOLD); area_l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); area_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; area_l.offset_top = -330; area_l.modulate.a = 0; area_l.add_theme_constant_override("shadow_offset_y", 3); area_l.add_theme_color_override("font_shadow_color", Color(0, 0.03, 0.1, 0.6)); hud.add_child(area_l)
	chat_p = Ui.v(8); chat_p.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); chat_p.offset_left = 292; chat_p.offset_right = 760; chat_p.offset_top = -330; chat_p.offset_bottom = -80; chat_p.alignment = BoxContainer.ALIGNMENT_END; chat_p.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(chat_p); chat_box = Ui.v(3); chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE; chat_p.add_child(chat_box); chat_in = Ui.field("Say something kind, then press Enter", "", 160); chat_in.visible = false; chat_p.add_child(chat_in); chat_in.text_submitted.connect(func(t): Net.say(t); chat_in.text = ""; end_chat()); chat_in.gui_input.connect(func(e): if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: end_chat())
	tip_p = Ui.panel(14); tip_p.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); tip_p.grow_horizontal = Control.GROW_DIRECTION_BOTH; tip_p.offset_top = -84; tip_p.offset_bottom = -30; tip_l = Ui.label("", 18, Ui.DIM, Ui.F_REG); tip_p.add_child(tip_l); hud.add_child(tip_p); tip_p.visible = false
	photo_c = Control.new(); photo_c.set_anchors_preset(Control.PRESET_FULL_RECT); photo_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; photo_c.visible = false; root.add_child(photo_c); photo_c.draw.connect(func():
		var s := photo_c.size; var m := Vector2(90, 70); var c := Color(1, 1, 1, 0.85)
		for q in [[m, Vector2(1, 1)], [Vector2(s.x - m.x, m.y), Vector2(-1, 1)], [Vector2(m.x, s.y - m.y), Vector2(1, -1)], [s - m, Vector2(-1, -1)]]: photo_c.draw_line(q[0], q[0] + Vector2(60 * q[1].x, 0), c, 3); photo_c.draw_line(q[0], q[0] + Vector2(0, 60 * q[1].y), c, 3)
		for i in [1, 2]: photo_c.draw_line(Vector2(s.x * i / 3, m.y), Vector2(s.x * i / 3, s.y - m.y), Color(1, 1, 1, 0.16), 1); photo_c.draw_line(Vector2(m.x, s.y * i / 3), Vector2(s.x - m.x, s.y * i / 3), Color(1, 1, 1, 0.16), 1)
		var t := "Frame a landmark. Click to take the photo, scroll to zoom, P to close" if not Config.touch() else "Frame a landmark, then tap Snap"; var w := Ui.F_SEMI.get_string_size(t, 0, -1, 20).x; photo_c.draw_string(Ui.F_SEMI, Vector2(s.x / 2 - w / 2, s.y - 34), t, 0, -1, 20, Color(1, 1, 1, 0.9)))
	_xp(); _net_text(); _peers()
func _xp() -> void:
	if not lvl_l: return
	var l := Profile.level(); lvl_l.text = str(l); var a := Catalog.xp_for(l); var b := Catalog.xp_for(l + 1); create_tween().tween_property(xp_b, "value", clampf(float(int(Profile.d.xp) - a) / maxf(1.0, b - a), 0.0, 1.0), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func _net_text() -> void: if net_l: net_l.text = "" if not Net.on and Net.state == "offline" else {"online": "Together", "connecting": "Connecting", "reconnecting": "Reconnecting", "offline": ""}[Net.state]; net_l.add_theme_color_override("font_color", Ui.GREEN if Net.state == "online" else Ui.GOLD)
func _peers() -> void:
	if not peers: return
	for c in peers.get_children(): c.queue_free()
	if not Net.on: return
	for id in Net.players: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Ui.box(Color(0.03, 0.06, 0.14, 0.7), 10, Color.TRANSPARENT, 0, 7)); p.set_meta("id", id); var l := Ui.label("%s   Lv %d" % [Net.players[id].name, int(Net.players[id].level)], 16); p.add_child(l); p.size_flags_horizontal = Control.SIZE_SHRINK_END; peers.add_child(p)
func _process(dt: float) -> void:
	if hud and toasts: toasts.modulate.a = 1.0
	if not hud or not main.playing: return
	money_v = lerpf(money_v, float(Profile.d.money), 1.0 - exp(-dt * 7.0)); money_l.text = Catalog.money(int(round(money_v))); clock_l.text = main.sky.clock() + ("  Rain" if main.sky.rain > 0.25 else "")
	var p: Array = main.prompt() if not blocking() and not main.photo else []; prompt_p.visible = not p.is_empty()
	if prompt_p.visible: prompt_l.text = p[1]
	var a: Array = main.acts.text(); act_p.visible = not a.is_empty()
	if act_p.visible: act_t.text = a[0]; act_d.text = a[1] + ("" if Config.touch() else "     X to stop"); act_c.text = a[2]; act_b.value = lerpf(act_b.value, a[3], 0.15)
	toasts.offset_top = 150.0 if act_p.visible else 40.0
	dest_l.text = "" if main.dest == Vector3.INF or chat_open else "%s   %s" % [main.dest_name, ("%.1f km" % (main.dest_left / 1000.0)) if main.dest_left > 950 else ("%d m" % (int(main.dest_left / 10.0) * 10))]
	for c in peers.get_children(): c.modulate = Ui.CYAN if Net.is_talking(int(c.get_meta("id"))) else Color.WHITE
	for c in chat_box.get_children():
		if not chat_open: c.modulate.a = clampf(8.0 - (Time.get_ticks_msec() - int(c.get_meta("t"))) / 1000.0, 0.0, 1.0)
		else: c.modulate.a = 1.0
func area_card(n: String) -> void: if area_l: area_l.text = n; var t := create_tween(); t.tween_property(area_l, "modulate:a", 1.0, 0.7); t.tween_interval(1.8); t.tween_property(area_l, "modulate:a", 0.0, 1.0)
func float_money(d: int) -> void: var l := Ui.label(("+ " if d > 0 else "") + Catalog.money(d), 24, Ui.GREEN if d > 0 else Ui.GOLD, Ui.F_BOLD); l.position = Vector2(120, 98); hud.add_child(l); var t := create_tween().set_parallel(); t.tween_property(l, "position:y", 130.0, 1.6); t.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.9); t.chain().tween_callback(l.queue_free); if d > 0: Sfx.ui("coin")
func toast(t: String, d: String, kind := "info") -> void:
	if not toasts: return
	if toasts.get_child_count() > 3: toasts.get_child(0).free()
	var p := Ui.panel(12); var c: Color = {"money": Ui.GREEN, "star": Ui.GOLD, "place": Ui.CYAN, "info": Ui.DIM}.get(kind, Ui.CYAN); var h := Ui.h(14); p.add_child(h); var b := ColorRect.new(); b.color = c; b.custom_minimum_size = Vector2(5, 40); h.add_child(b); var v := Ui.v(0); Ui.grow(v); h.add_child(v); v.add_child(Ui.label(t, 20, Ui.INK, Ui.F_BOLD)); if d != "": v.add_child(Ui.para(d, 16))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE; toasts.add_child(p); Ui.pop(p); var tw := p.create_tween(); tw.tween_interval(4.2); tw.tween_property(p, "modulate:a", 0.0, 0.5); tw.tween_callback(p.queue_free)
func tip(k: String) -> void:
	if tips_seen.has(k) or not tip_p or Config.touch(): return
	tips_seen[k] = true; tip_l.text = {"walk": "WASD to walk     Shift to run     E to interact     M for the map     Esc for the menu", "drive": "W and S to drive     A and D to steer     Space to drift     L lights     H horn     G passenger rides"}[k]; tip_p.visible = true; tip_p.modulate.a = 0; var t := create_tween(); t.tween_property(tip_p, "modulate:a", 1.0, 0.5); t.tween_interval(9.0); t.tween_property(tip_p, "modulate:a", 0.0, 0.8); t.tween_callback(func(): tip_p.visible = false)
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
	if scr: scr.queue_free(); scr = null
	scr_name = ""; Net.listen(false); _mouse()
	if hud: hud.visible = not main.photo
func toggle_menu() -> void:
	if chat_open: end_chat()
	elif scr: Sfx.ui("back"); close_all()
	elif main.photo: main.do("photo")
	else: open("menu_journal")
func refresh() -> void: var n := scr_name; if n != "": open(n, true)
func open(n: String, again := false) -> void:
	if scr: scr.queue_free(); scr = null
	scr_name = n; scr = Control.new(); scr.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(scr); root.move_child(toasts, -1); root.move_child(fade_r, -1); var bg := ColorRect.new(); bg.color = Color(0.012, 0.025, 0.07, 0.72); bg.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(bg); if not again: bg.color.a = 0.0; create_tween().tween_property(bg, "color:a", 0.72, 0.25)
	Net.listen(n == "menu_multi"); _mouse()
	if hud: hud.visible = false
	if n == "map": n = "menu_map"; scr_name = n
	if n.begins_with("menu_"): _menu(n.substr(5), again)
	elif n.begins_with("shop_"): _shop(n.substr(5), again)
	elif n.begins_with("home_"): _home(n.substr(5))
	elif n == "welcome": _welcome()
func _frame(title: String, sub: String) -> VBoxContainer:
	var m := MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT); for k in ["left", "right"]: m.add_theme_constant_override("margin_" + k, 64)
	for k in ["top", "bottom"]: m.add_theme_constant_override("margin_" + k, 36)
	scr.add_child(m); var v := Ui.v(18); m.add_child(v); var h := Ui.h(18); v.add_child(h); var tv := Ui.v(0); Ui.grow(tv); h.add_child(tv); tv.add_child(Ui.label(title, 40, Ui.INK, Ui.F_BOLD)); tv.add_child(Ui.label(sub, 18, Ui.DIM, Ui.F_REG))
	if main.playing: var c := Ui.panel(12); c.add_child(Ui.label(Catalog.money(Profile.d.money), 24, Ui.GOLD, Ui.F_BOLD)); c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(c)
	var x := Ui.button("Close", func(): close_all(), 0); x.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(x); return v

const TABS := [["map", "Map"], ["journal", "Journal"], ["garage", "Garage"], ["look", "Wardrobe"], ["homes", "Homes"], ["multi", "Play together"], ["settings", "Settings"], ["help", "Help"]]
func _menu(tab: String, again: bool) -> void:
	var names := {"map": ["City map", "Click anywhere to set a route"], "journal": ["Journal", "%s, level %d" % [Catalog.title(Profile.level()), Profile.level()]], "garage": ["Garage", "Choose what to drive today"], "look": ["Wardrobe", "Mix your clothes and colours"], "homes": ["Homes", "Your places around the city"], "multi": ["Play together", "Same Wi Fi or cable network. No internet needed"], "settings": ["Settings", "Make it feel right"], "help": ["Help", "Everything you can press"], "credits": ["Credits", "Made with love for Colombo"]}
	var v := _frame(names[tab][0], names[tab][1])
	if main.playing:
		var tb := Ui.h(8); v.add_child(tb)
		for t in TABS: var b := Ui.button(t[1], func(): open("menu_" + t[0], true), 3 if t[0] == tab else 0, 18); Ui.grow(b); tb.add_child(b)
	var body := Ui.panel(22); Ui.grow(body, true); v.add_child(body); call("_tab_" + tab, body); if not again: Ui.pop(body, 1)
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
	var v := Ui.v(10); b.add_child(Ui.scroll(v)); if Profile.d.homes.is_empty(): v.add_child(Ui.para("You do not own a home yet. Visit the Property Center in Fort to see what is available. Every home gives a fast travel point, a place to rest and a bonus on everything you earn.", 20)); v.add_child(Ui.button("Show me the way", func(): _goto("property_center"), 1))
	for id in Profile.d.homes: var p: Dictionary = Catalog.PROPERTIES[id]; var h := Ui.h(8); v.add_child(h); _card(h, p.name, p.about, -1, Ui.GOLD, "Earnings bonus %d percent" % p.bonus); h.add_child(Ui.button("Travel here", func(): Profile.d.home = id; close_all(); main.travel(City.ll(p.lat, p.lon)), 1))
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
func _tab_help(b: PanelContainer) -> void:
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 30); g.add_theme_constant_override("v_separation", 12); b.add_child(Ui.scroll(g))
	for q in [["Move or drive", "W A S D"], ["Run", "Shift"], ["Interact, get in or out", "E"], ["Drift and hand brake", "Space"], ["Look around", "Mouse"], ["Change view", "C"], ["Lights", "L"], ["Horn", "H"], ["Map", "M"], ["Menu", "Esc"], ["Photo mode", "P"], ["Passenger ride", "G"], ["Bring my vehicle", "B"], ["Back to the road", "R"], ["Stop an activity", "X"], ["Text chat", "T"], ["Talk", "Hold V"], ["Wave", "1"], ["Ayubowan greeting", "2"], ["Dance", "3"]]: g.add_child(Ui.label(q[1], 20, Ui.CYAN, Ui.F_BOLD)); var l := Ui.label(q[0], 20, Ui.INK, Ui.F_REG); Ui.grow(l); g.add_child(l)
func _tab_credits(b: PanelContainer) -> void:
	var v := Ui.v(12); b.add_child(Ui.scroll(v)); v.add_child(Ui.label("Codexus Technologies", 34, Ui.CYAN, Ui.F_BOLD)); for t in ["Colombo Cruise is created and published by Codexus Technologies.", "The city follows the real coordinates of roads, water, parks and landmarks in Colombo. Smaller lanes and ordinary buildings are imagined.", "Built with Godot Engine, MIT licence, copyright Juan Linietsky, Ariel Manzur and contributors.", "The human base shape and rig come from MakeHuman, released as CC0.", "Fonts are Outfit and Noto Sans Sinhala, SIL Open Font License.", "All vehicles, brands and shops in the game are fictional. Colombo Cruise is not connected to the owners of the real landmarks it celebrates."]: v.add_child(Ui.para(t, 20))

# ---------- shops ----------
func _shop(kind: String, again: bool) -> void:
	match kind:
		"vehicle_center": _vshop()
		"property_center": _pshop()
		"clothing_center": var v := _frame("Clothing Center", "Fresh looks for the ocean breeze"); var b := Ui.panel(20); Ui.grow(b, true); v.add_child(b); _wardrobe(b, true)
		"customization_center": _cshop()
	if not again: Ui.pop(scr.get_child(1))
func _confirm(t: String, d: String, cb: Callable) -> void:
	var o := ColorRect.new(); o.color = Color(0, 0.01, 0.04, 0.6); o.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(o); var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); o.add_child(c); var p := Ui.panel(28); c.add_child(p); var v := Ui.v(14); v.custom_minimum_size.x = 420; p.add_child(v); v.add_child(Ui.label(t, 28, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.para(d, 20)); var h := Ui.h(12); v.add_child(h); var y := Ui.button("Yes, buy it", func(): o.queue_free(); cb.call(), 2, 22); Ui.grow(y); h.add_child(y); var n := Ui.button("Not now", func(): o.queue_free(), 0, 22); Ui.grow(n); h.add_child(n); y.grab_focus(); Ui.pop(p)
func _buy(kind: String, id: String, name: String, price: int) -> void:
	_confirm(name, "Price %s. You will have %s left." % [Catalog.money(price), Catalog.money(maxi(0, int(Profile.d.money) - price))], func():
		var r := Profile.buy(kind, id)
		if r == "": Sfx.ui("reward"); toast("It is yours", name, "star"); if kind == "vehicle": main.use_vehicle(id)
		if r != "": Sfx.ui("fail"); toast("Not this time", r, "info")
		refresh())
var sel_v := ""
func _vshop() -> void:
	var v := _frame("Vehicle Center", "Sixteen original designs, from tuk tuks to supercars"); var h := Ui.h(22); Ui.grow(h, true); v.add_child(h); var g := Ui.v(8); var sc := Ui.scroll(g); sc.size_flags_stretch_ratio = 0.62; h.add_child(sc); var p := Ui.panel(20); Ui.grow(p, true); h.add_child(p); var pvv := Ui.v(8); p.add_child(pvv); var pv := Preview.new(); Ui.grow(pv, true); pvv.add_child(pv); var info := Ui.v(8); pvv.add_child(info)
	var show := func(id: String):
		sel_v = id; var c: Dictionary = Catalog.VEHICLES[id]; pv.show_vehicle(id, Profile.d.vehicles.get(id, {"paint": ["c8102e", "9aa3ab", "00b8d4", "f4f4f0"][hash(id) % 4]}))
		for q in info.get_children(): q.queue_free()
		var hh := Ui.h(12); info.add_child(hh); var t := Ui.label(c.name, 34, Ui.INK, Ui.F_BOLD); Ui.grow(t); hh.add_child(t); hh.add_child(Ui.label(c.type, 20, Ui.CYAN)); info.add_child(Ui.para(c.about, 19)); var st := Ui.h(18); info.add_child(st)
		for q in [["Top speed", c.top / 310.0], ["Pickup", c.acc / 12.5], ["Grip", (c.grip - 0.7) / 0.65]]: var sv := Ui.v(4); Ui.grow(sv); st.add_child(sv); sv.add_child(Ui.label(q[0], 16, Ui.DIM, Ui.F_REG)); var b := Ui.bar(Ui.CYAN, 9); sv.add_child(b); b.create_tween().tween_property(b, "value", q[1], 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var own: bool = Profile.owns("vehicle", id); var lock: bool = Profile.level() < c.level; var bb := Ui.button("Drive this one" if own else ("Unlocks at level %d" % c.level if lock else "Buy for " + Catalog.money(c.price)), func(): _v_act(id), 1 if own else 2, 24); bb.disabled = lock and not own; info.add_child(bb)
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
func _pshop() -> void:
	var v := _frame("Property Center", "Homes across the city. Each one adds a bonus to everything you earn"); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 16); v.add_child(Ui.scroll(g)); var i := 0
	for id in Catalog.PROPERTIES:
		var p: Dictionary = Catalog.PROPERTIES[id]; var c := Ui.panel(18); Ui.grow(c); g.add_child(c); var h := Ui.h(16); c.add_child(h); var art := HomeArt.new(); art.seed_v = hash(id); art.tier = i; art.custom_minimum_size = Vector2(190, 150); h.add_child(art); var iv := Ui.v(6); Ui.grow(iv); h.add_child(iv); iv.add_child(Ui.label(p.name, 23, Ui.INK, Ui.F_BOLD)); iv.add_child(Ui.para(p.about, 17)); iv.add_child(Ui.label("Bonus %d percent" % p.bonus, 17, Ui.GREEN)); var own: bool = Profile.owns("home", id); var lock: bool = Profile.level() < p.level; var b := Ui.button("Owned" if own else ("Level %d" % p.level if lock else Catalog.money(p.price)), func(): _buy("home", id, p.name, p.price), 3 if own else 2, 19); b.disabled = own or lock; iv.add_child(b); Ui.pop(c, i); i += 1
var slot := "top"
func _wardrobe(b: PanelContainer, shop: bool) -> void:
	var h := Ui.h(24); b.add_child(h); var pv := Preview.new(); Ui.grow(pv, true); pv.size_flags_stretch_ratio = 0.75; h.add_child(pv); var lk := Profile.look(); pv.show_person(Profile.resolve(lk)); var R := Ui.v(12); h.add_child(Ui.scroll(R))
	var put := func(k: String, x): lk[k] = x; Profile.d.look = lk.duplicate(); pv.show_person(Profile.resolve(lk)); Profile.save(); if main.playing: Profile.inventory_changed.emit()
	if not shop:
		_pick_row(R, "Body", ["Man", "Woman"], 0 if lk.sex == "male" else 1, func(i): put.call("sex", ["male", "female"][i]); put.call("hairstyle", ["short", "long"][i]))
		_pick_row(R, "Hair", ["Short", "Long"], 0 if lk.hairstyle == "short" else 1, func(i): put.call("hairstyle", ["short", "long"][i]))
		R.add_child(Ui.label("Skin", 18, Ui.DIM)); _sw(R, Person.SKINS.map(func(c): return Color(c.r * 0.86, c.g * 0.84, c.b * 0.83)), func(i): put.call("skin", i), int(lk.skin)); R.add_child(Ui.label("Hair colour", 18, Ui.DIM)); _sw(R, Person.HAIRS.map(func(c): return c.lightened(0.06)), func(i): put.call("hair", i), int(lk.hair))
	var tb := Ui.h(6); R.add_child(tb); for q in [["top", "Tops"], ["bot", "Bottoms"], ["shoe", "Shoes"], ["hat", "Hats"], ["glass", "Glasses"], ["bag", "Bags"]]: var x := Ui.button(q[1], func(): slot = q[0]; refresh(), 3 if slot == q[0] else 0, 17); Ui.grow(x); tb.add_child(x)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); R.add_child(g)
	for id in Catalog.CLOTHES:
		var c: Dictionary = Catalog.CLOTHES[id]; if c.slot != slot: continue
		var own: bool = Profile.owns("cloth", id); if not own and not shop: continue
		var lock: bool = Profile.level() < c.level and not own; var bt := Ui.button(c.name + "\n" + ("Wearing" if lk[slot] == id else ("Owned" if own else ("Level %d" % c.level if lock else Catalog.money(c.price)))), func(): _c_act(id, put), 3 if lk[slot] == id else 0, 18); bt.custom_minimum_size.y = 70; bt.disabled = lock; Ui.grow(bt); g.add_child(bt)
		if not own: bt.mouse_entered.connect(func(): var t := lk.duplicate(); t[slot] = id; pv.show_person(Profile.resolve(t))); bt.mouse_exited.connect(func(): pv.show_person(Profile.resolve(lk)))
	if slot != "glass": R.add_child(Ui.label("Colour", 18, Ui.DIM)); _sw(R, Catalog.SWATCH.map(func(c): return Color(c)), func(i): put.call(slot + "_c", Catalog.SWATCH[i]), Catalog.SWATCH.find(String(lk.get(slot + "_c", ""))))
	if not shop: R.add_child(Ui.gap(4)); R.add_child(Ui.button("Find the Clothing Center", func(): _goto("clothing_center")))
func _sw(par: Control, cols: Array, cb: Callable, cur: int) -> void:
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 8); par.add_child(f); var all := []
	for i in cols.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(44, 44); var mk := func(on): for s in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(s, Ui.box(cols[i], 22, Color.WHITE if on else Color(1, 1, 1, 0.2), 3 if on else 1, 0))
		mk.call(i == cur); all.append(mk); b.pressed.connect(func(): all.map(func(m): m.call(m == mk)); Sfx.ui("click"); cb.call(i)); f.add_child(b)
func _cshop() -> void:
	var id: String = Profile.d.current; var sp: Dictionary = Profile.d.vehicles[id].duplicate(); var v := _frame("Customization Center", "Paint and wheels for your " + Catalog.VEHICLES[id].name); var h := Ui.h(24); Ui.grow(h, true); v.add_child(h); var p := Ui.panel(12); Ui.grow(p, true); h.add_child(p); var pv := Preview.new(); p.add_child(pv); pv.show_vehicle(id, sp); var rp := Ui.panel(20); Ui.grow(rp, true); rp.size_flags_stretch_ratio = 0.7; h.add_child(rp); var R := Ui.v(12); rp.add_child(Ui.scroll(R)); var pay: Array = [null]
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
	if Profile.owns("home", id): Profile.d.home = id; for q in [["Rest until sunrise", 6.0], ["Rest until noon", 12.0], ["Rest until sunset", 17.4], ["Rest until night", 20.0]]: v.add_child(Ui.button(q[0], func(): close_all(); main.rest(q[1]), 0, 21))
	else: v.add_child(Ui.para("Available at the Property Center for %s from level %d." % [Catalog.money(p.price), p.level], 20)); v.add_child(Ui.button("Show me the way", func(): _goto("property_center"), 1))
	v.add_child(Ui.button("Close", func(): close_all())); Ui.pop(b)
func _welcome() -> void:
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(c); var b := Ui.panel(30); c.add_child(b); var h := Ui.h(30); b.add_child(h); var pv := Preview.new(); pv.custom_minimum_size = Vector2(380, 560); h.add_child(pv); var v := Ui.v(14); v.custom_minimum_size.x = 520; h.add_child(v); var lk := Profile.look(); pv.show_person(Profile.resolve(lk)); v.add_child(Ui.label("ආයුබෝවන්", 40, Ui.GOLD, Ui.F_SI)); v.add_child(Ui.label("Welcome to Colombo", 34, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.para("You have a small car, a little money and a whole city by the sea. Who will you be?", 20)); var nm := Ui.field("Your name", "", 18); v.add_child(nm)
	var put := func(k, x): lk[k] = x; Profile.d.look = lk.duplicate(); pv.show_person(Profile.resolve(lk))
	var r := Ui.h(10); v.add_child(r); for q in [["Man", "male", "short"], ["Woman", "female", "long"]]: var x := Ui.button(q[0], func(): put.call("sex", q[1]); put.call("hairstyle", q[2]), 0, 20); Ui.grow(x); r.add_child(x)
	v.add_child(Ui.label("Skin", 18, Ui.DIM)); _sw(v, Person.SKINS.map(func(q): return Color(q.r * 0.86, q.g * 0.84, q.b * 0.83)), func(i): put.call("skin", i), int(lk.skin)); v.add_child(Ui.label("Shirt colour", 18, Ui.DIM)); _sw(v, Catalog.SWATCH.map(func(q): return Color(q)), func(i): put.call("top_c", Catalog.SWATCH[i]), 0); v.add_child(Ui.button("Begin my journey", func(): Profile.d.name = Net.clean(nm.text, 18) if nm.text.strip_edges() != "" else "Traveller"; Profile.d.first = false; Profile.save(); Net.refresh_me(); close_all(); fade(func(): main.start_game()), 1, 24)); Ui.pop(b)
