class_name Designer
extends Control
## The design board: choose, buy, place, turn, move and store things, and change
## walls and floors. Works with a mouse, with keys and with touch.
var ui: Hud; var home: HomeIn; var cat := "live"; var side: PanelContainer; var list: VBoxContainer; var bar: HBoxContainer; var stars: Bits; var info: Label; var hint: Label; var drag := false; var spin := false; var fingers := {}; var moved := 0.0
static func make(u: Hud) -> Designer:
	var d := Designer.new(); d.ui = u; d.home = u.main.home; d.set_anchors_preset(PRESET_FULL_RECT); return d
func _ready() -> void:
	home.start_design(); mouse_filter = MOUSE_FILTER_STOP
	side = Ui.panel(16); side.set_anchors_preset(PRESET_LEFT_WIDE); side.offset_left = 24; side.offset_top = 24; side.offset_bottom = -24; side.offset_right = 440; add_child(side); var v := Ui.v(12); side.add_child(v)
	var h := Ui.h(12); v.add_child(h); var lg := TextureRect.new(); lg.texture = load("res://assets/brands/logo_estates.png"); lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; lg.custom_minimum_size = Vector2(56, 62); h.add_child(lg); var tv := Ui.v(0); Ui.grow(tv); h.add_child(tv); tv.add_child(Ui.label(Catalog.PROPERTIES[home.id].name, 22, Ui.INK, Ui.F_BOLD)); info = Ui.label("", 15, Ui.DIM, Ui.F_REG); tv.add_child(info)
	var g := GridContainer.new(); g.columns = 4; g.add_theme_constant_override("h_separation", 6); g.add_theme_constant_override("v_separation", 6); v.add_child(g)
	for c in Homes.CATS: var b := Ui.button("", func(): cat = c[0]; fill(), 0, 14, 88.0); b.text = c[1]; b.set_meta("cat", c[0]); b.add_theme_font_size_override("font_size", 14); Ui.grow(b); g.add_child(b); b.clip_text = false
	set_meta("cats", g); list = Ui.v(8); Ui.grow(list); var sc := Ui.scroll(list); v.add_child(sc)
	var top := Ui.panel(10); top.set_anchors_preset(PRESET_TOP_RIGHT); top.grow_horizontal = GROW_DIRECTION_BEGIN; top.offset_right = -24; top.offset_left = -24; top.offset_top = 24; add_child(top); var th := Ui.h(12); top.add_child(th); stars = Bits.make("stars", Vector2(150, 34)); th.add_child(stars); th.add_child(Bits.make("coin", Vector2(26, 26))); var ml := Ui.label("", 22, Ui.INK, Ui.F_BOLD); th.add_child(ml); set_meta("money", ml); th.add_child(Ui.button("Lights", func(): home.lit = not home.lit, 0, 16, 0.0, "light")); th.add_child(Ui.button("Done", func(): ui.close_all(), 1, 18, 0.0, "check"))
	bar = Ui.h(10); bar.set_anchors_preset(PRESET_CENTER_BOTTOM); bar.grow_horizontal = GROW_DIRECTION_BOTH; bar.offset_top = -86; bar.offset_bottom = -34; bar.offset_left = 220; bar.offset_right = 220; add_child(bar)
	for q in [["Place", func(): do_place(), 2, "check"], ["Turn", func(): home.turn(), 0, "refresh"], ["Store away", func(): home.store_ghost(); fill(), 0, "box"], ["Cancel", func(): home.drop_ghost(); fill(), 0, "close"]]: bar.add_child(Ui.button(q[0], q[1], q[2], 19, 0.0, q[3]))
	hint = Ui.label("", 16, Color(1, 1, 1, 0.85), Ui.F_REG); hint.set_anchors_preset(PRESET_CENTER_BOTTOM); hint.grow_horizontal = GROW_DIRECTION_BOTH; hint.offset_left = 220; hint.offset_right = 220; hint.offset_top = -118; hint.add_theme_constant_override("outline_size", 8); hint.add_theme_color_override("font_outline_color", Color(0, 0.03, 0.1, 0.8)); add_child(hint); fill(); if not Config.touch(): bar.get_child(0).text = "Place   Enter"; bar.get_child(1).text = "Turn   R"; bar.get_child(2).text = "Store away   Del"; bar.get_child(3).text = "Cancel   X"
func _exit_tree() -> void: if is_instance_valid(home): home.end_design()
func fill() -> void:
	for b in get_meta("cats").get_children():
		Ui.paint(b, 3 if b.get_meta("cat") == cat else 0); for q in ["normal", "hover", "pressed", "focus", "disabled"]: var sb: StyleBox = b.get_theme_stylebox(q).duplicate(); sb.content_margin_left = 4; sb.content_margin_right = 4; b.add_theme_stylebox_override(q, sb)
	for c in list.get_children(): c.queue_free()
	var i := 0
	if cat == "finish": _finish()
	else:
		for id in Homes.F:
			if Homes.F[id][4] != cat: continue
			var st := Homes.stock(id); var lock := Profile.level() < Homes.level_of(id) and st == 0; var c := Ui.panel(8); list.add_child(c); var h := Ui.h(10); c.add_child(h); var im := TextureRect.new(); im.texture = load("res://assets/brands/home_%s.png" % id); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.custom_minimum_size = Vector2(92, 78); h.add_child(im)
			var v := Ui.v(3); Ui.grow(v); h.add_child(v); v.add_child(Ui.label(Homes.name_of(id), 17, Ui.INK, Ui.F_BOLD)); v.add_child(Ui.label("%s   comfort %d" % [shop_name(Homes.F[id][0]), int(Homes.F[id][6])], 13, Ui.DIM, Ui.F_REG)); var r := Ui.h(6); v.add_child(r)
			if st > 0: var b := Ui.button("Place  %d" % st, func(): home.hold_item(id); fill(), 1, 14, 0.0, "hand"); Ui.grow(b); r.add_child(b)
			var bb := Ui.button("Level %d" % Homes.level_of(id) if lock else Catalog.money(Homes.price_of(id)), func(): buy(id), 2 if st == 0 else 0, 14, 0.0, "lock" if lock else "cart"); Ui.disable(bb, lock); Ui.grow(bb); r.add_child(bb); Ui.pop(c, mini(i, 7)); i += 1
	tell(); _no_focus()
## keys belong to the thing in hand, so no button may keep them
func _no_focus() -> void:
	for b in find_children("*", "Button", true, false): b.focus_mode = FOCUS_NONE
	if is_inside_tree() and get_viewport().gui_get_focus_owner(): get_viewport().gui_release_focus()
static func shop_name(s: String) -> String: return Careers.B[s].name if Careers.B.has(s) else s
func buy(id: String) -> void:
	var e := Homes.buy(id); if e != "": Sfx.ui("fail"); ui.toast("Not this time", e, "info"); return
	Sfx.ui("coin"); home.hold_item(id); fill()
func do_place() -> void:
	var before := Homes.stars(home.id); var k := home.ghost_id
	if home.place():
		Sfx.ui("check"); var now := Homes.stars(home.id); if now > before: Sfx.ui("level"); ui.toast("Your home has %d star%s" % [now, "" if now == 1 else "s"], "Everything you earn grows by %.1f percent" % Homes.bonus(), "star")
		if Homes.stock(k) > 0: home.hold_item(k)
	else: Sfx.ui("fail")
	fill()
func _finish() -> void:
	list.add_child(Ui.label("Wall colour", 18, Ui.GOLD)); ui._sw(list, Homes.WALLS.map(func(c): return Color(c)), func(i): home.data.wall = Homes.WALLS[i]; home.finish(); Profile.save(), Homes.WALLS.find(String(home.data.wall))); list.add_child(Ui.label("Floor", 18, Ui.GOLD))
	for k in Homes.FLOORS:
		var f: Array = Homes.FLOORS[k]; var own: bool = home.data.floors.has(k); var b := Ui.button("%s   %s" % [f[0], "In use" if home.data.floor == k else ("Yours" if own else Catalog.money(f[1]))], func():
			if not home.data.floors.has(k): var e := Profile._spend(int(f[1]), f[0]); if e != "": Sfx.ui("fail"); ui.toast("Not this time", e, "info"); return
			if not home.data.floors.has(k): home.data.floors.append(k)
			home.data.floor = k; home.finish(); Profile.save(); fill(), 3 if home.data.floor == k else 0, 17); list.add_child(b)
	list.add_child(Ui.para("Paint and floors from CT Estates. Colours change at once.", 15))
func tell() -> void:
	var c := Homes.comfort(home.id); var s := Homes.stars(home.id); stars.goal = s; info.text = "Comfort %d%s" % [c, "" if s >= 5 else "   next star at %d" % Homes.STARS[s]]; get_meta("money").text = Catalog.money(Profile.d.money).substr(3)
func _process(_d: float) -> void:
	bar.visible = home.ghost != null; bar.get_child(2).visible = true
	hint.text = ("Move with the mouse or the arrow keys, then click or press Enter to place it" if home.ghost_ok else "This spot is taken or does not fit" if Homes.F[home.ghost_id][5] != "top" else "This needs a table, desk or counter below it") if home.ghost else ("Choose something from the board, or click a thing in the room to move it. W A S D moves the view, right drag turns it" if not Config.touch() else "Choose something, or tap a thing in the room to move it")
	if not home.ghost and not Config.touch():
		var v := Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		home.pan += Vector3(v.x, 0, v.y).rotated(Vector3.UP, home.orb.x) * _d * 5.0; home.pan.x = clampf(home.pan.x, -home.W * 0.5, home.W * 0.5); home.pan.z = clampf(home.pan.z, -home.D * 0.5, home.D * 0.5)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch: if e.pressed: fingers[e.index] = e.position; moved = 0.0
	else: fingers.erase(e.index)
	elif e is InputEventScreenDrag:
		if fingers.size() >= 2:
			var o: Vector2; for k in fingers: if k != e.index: o = fingers[k]
			var a: float = fingers[e.index].distance_to(o); fingers[e.index] = e.position; home.orb.z = clampf(home.orb.z * a / maxf(20.0, e.position.distance_to(o)), 4.0, 34.0); home.orb.x -= e.relative.x * 0.003
		accept_event()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: home.orb.z = maxf(4.0, home.orb.z * 0.92)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: home.orb.z = minf(34.0, home.orb.z * 1.08)
		elif e.button_index == MOUSE_BUTTON_RIGHT: spin = e.pressed; if e.pressed: moved = 0.0
		elif moved < 6.0 and home.ghost: home.drop_ghost(); fill()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: drag = true; moved = 0.0
			else:
				drag = false; if moved > 8.0: return
				if home.ghost: home.move_ghost(e.position); if not Config.touch(): do_place()
				else: var i := home.pick(e.position); if i >= 0: Sfx.ui("click"); home.hold_item(home.data.items[i][0], i); home.move_ghost(e.position); fill()
		accept_event()
	elif e is InputEventMouseMotion:
		moved += e.relative.length()
		if spin or drag and not home.ghost: home.orb.x -= e.relative.x * 0.006; home.orb.y = clampf(home.orb.y - e.relative.y * 0.005, -1.5, -0.30)
		elif home.ghost and (not Config.touch() or drag): home.move_ghost(e.position)
func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or not is_visible_in_tree(): return
	var k: int = e.physical_keycode if e.physical_keycode else e.keycode; var hit := true
	match k:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: if home.ghost and not e.echo: do_place()
		KEY_LEFT, KEY_A: home.nudge(Vector2(-1, 0))
		KEY_RIGHT, KEY_D: home.nudge(Vector2(1, 0))
		KEY_UP, KEY_W: home.nudge(Vector2(0, -1))
		KEY_DOWN, KEY_S: home.nudge(Vector2(0, 1))
		KEY_R: if not e.echo: home.turn()
		KEY_DELETE, KEY_BACKSPACE: if home.ghost: home.store_ghost(); fill()
		KEY_X: if home.ghost: home.drop_ghost(); fill()
		KEY_ESCAPE:
			if home.ghost: home.drop_ghost(); fill()
			else: hit = false
		KEY_TAB: pass
		_: hit = false
	if hit: get_viewport().set_input_as_handled()
