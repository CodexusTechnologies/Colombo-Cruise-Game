class_name Ui
## Look and feel: colours, type, animated buttons and panels.

const NAVY := Color("0b0d1c"); const CYAN := Color("35f0d0"); const GOLD := Color("ffc23d"); const INK := Color("fbfaf7"); const DIM := Color("b4b8cc"); const PINK := Color("ff5c8a"); const GREEN := Color("7df0a0"); const RED := Color("ff6b6b"); const CORAL := Color("ff5a36"); const VIOLET := Color("7a5cff")
const F_REG := preload("res://assets/fonts/Outfit-Regular.ttf"); const F_SEMI := preload("res://assets/fonts/Outfit-SemiBold.ttf"); const F_BOLD := preload("res://assets/fonts/Outfit-ExtraBold.ttf"); const F_SI := preload("res://assets/fonts/NotoSansSinhala-Bold.ttf")

static func box(c: Color, r := 16, border := Color.TRANSPARENT, w := 0, pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.border_color = border; s.set_border_width_all(w); s.set_content_margin_all(pad); s.anti_aliasing_size = 1.2; return s
static func glass(r := 18, pad := 18) -> StyleBoxFlat:
	var s := box(Color(0.043, 0.047, 0.095, 0.82), r + 8, Color(1.0, 0.96, 0.90, 0.20), 1, pad); s.corner_radius_top_right = 9; s.corner_radius_bottom_left = 9; s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 18; return s
static func label(t: String, size := 20, c := INK, f: Font = F_SEMI) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); return l
static func para(t: String, size := 18, c := DIM) -> Label: var l := label(t, size, c, F_REG); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
static var _gm: ShaderMaterial
static func panel(pad := 18) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", glass(22, pad))
	if not _gm: _gm = ShaderMaterial.new(); _gm.shader = load("res://shaders/ui_glass.gdshader")
	p.material = _gm; return p
static func pic(n: String, px := 24, c := INK) -> TextureRect:
	var t := TextureRect.new(); t.texture = icon(n); t.custom_minimum_size = Vector2(px, px); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.modulate = c; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return t
## a round tile with an icon on a gradient
static func tile(n: String, px := 52, a := CORAL, b := GOLD, fg := Color.WHITE) -> PanelContainer:
	var p := PanelContainer.new(); var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.colors = PackedColorArray([a, b]); g.gradient = gr; g.fill_to = Vector2(1, 1); g.width = 64; g.height = 64; var s := box(a.lerp(b, 0.35), int(px * 0.34), Color(1, 1, 1, 0.35), 1, int(px * 0.2)); s.corner_radius_top_right = int(px * 0.14); s.corner_radius_bottom_left = int(px * 0.14); p.add_theme_stylebox_override("panel", s); p.custom_minimum_size = Vector2(px, px); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(pic(n, int(px * 0.56), fg)); return p
static var _ic := {}
static func icon(n: String) -> Texture2D:
	if not _ic.has(n): _ic[n] = load("res://assets/ui/icons/%s.svg" % n)
	return _ic[n]
static func v(gap := 10) -> VBoxContainer: var b := VBoxContainer.new(); b.add_theme_constant_override("separation", gap); return b
static func h(gap := 10) -> HBoxContainer: var b := HBoxContainer.new(); b.add_theme_constant_override("separation", gap); return b
static func grow(c: Control, vert := false) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vert: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
static func gap(y: float) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(0, y); return c

## style: 0 quiet, 1 primary, 2 gold, 3 selected. ic is the name of an icon
static func button(t: String, cb: Callable, style := 0, size := 20, min_w := 0.0, ic := "") -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(min_w, size * 2.45); b.add_theme_font_override("font", F_SEMI); b.add_theme_font_size_override("font_size", size); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if ic != "": b.icon = icon(ic); b.add_theme_constant_override("icon_max_width", int(size * 1.25)); b.add_theme_constant_override("h_separation", int(size * 0.6))
	var fx := ColorRect.new(); fx.name = "fx"; fx.show_behind_parent = true; fx.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/ui_button.gdshader"); fx.material = m; b.add_child(fx, false, Node.INTERNAL_MODE_FRONT); fx.set_anchors_preset(Control.PRESET_FULL_RECT); fx.offset_left = -14; fx.offset_top = -14; fx.offset_right = 14; fx.offset_bottom = 14
	b.set_meta("fx", m); b.draw.connect(func(): m.set_shader_parameter("off", 1.0 if b.disabled else 0.0)); b.resized.connect(func(): m.set_shader_parameter("size", b.size)); paint(b, style)
	b.mouse_entered.connect(func(): glowing(b, 1.0); if not b.disabled: lift(b, 1.025); Sfx.ui("hover")); b.mouse_exited.connect(func(): glowing(b, 0.7 if b.has_focus() else 0.0); lift(b, 1.0)); b.focus_entered.connect(func(): glowing(b, 0.7)); b.focus_exited.connect(func(): glowing(b, 0.0)); b.button_down.connect(func(): ripple(b); lift(b, 0.955)); b.button_up.connect(func(): lift(b, 1.0))
	b.pressed.connect(func(): Sfx.ui("click"); spark(b, style); cb.call()); return b
static func paint(b: Button, style: int) -> void:
	var A: Color = [Color(0.13, 0.14, 0.24, 0.78), Color("ff5230"), Color("2ff0c8"), Color("fffdf8")][style]; var B: Color = [Color(0.08, 0.085, 0.16, 0.78), Color("ffb02e"), Color("19b8ff"), Color("ffe3c2")][style]; var fg: Color = [INK, Color("ffffff"), Color("03231f"), Color("1a1320")][style]; var R: Color = [Color(1.0, 0.94, 0.86, 0.34), Color(1.0, 0.90, 0.70, 0.9), Color(0.85, 1.0, 0.97, 0.9), Color(1.0, 1.0, 1.0, 1.0)][style]
	if b.has_meta("fx"): var m: ShaderMaterial = b.get_meta("fx"); m.set_shader_parameter("a", A); m.set_shader_parameter("b", B); m.set_shader_parameter("rim", R); m.set_shader_parameter("strong", 1.0 if style in [1, 2] else (0.5 if style == 3 else 0.0)); m.set_shader_parameter("off", 1.0 if b.disabled else 0.0)
	var n := box(Color.TRANSPARENT, 14, Color.TRANSPARENT, 0, 12); n.content_margin_left = 20; n.content_margin_right = 20; n.content_margin_top = 6; n.content_margin_bottom = 6
	for q in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: b.add_theme_stylebox_override(q, n)
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]: b.add_theme_color_override(q, fg)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.68, 0.8, 0.7)); b.add_theme_color_override("icon_disabled_color", Color(0.6, 0.68, 0.8, 0.6))
	if style == 1: b.add_theme_color_override("font_shadow_color", Color(0, 0.1, 0.3, 0.45)); b.add_theme_constant_override("shadow_offset_y", 1)
static func disable(b: Button, on: bool) -> void: b.disabled = on; if b.has_meta("fx"): b.get_meta("fx").set_shader_parameter("off", 1.0 if on else 0.0)
static func glowing(b: Button, v: float) -> void:
	if not b.is_inside_tree() or not b.has_meta("fx") or b.disabled and v > 0.0: return
	var m: ShaderMaterial = b.get_meta("fx"); var o = m.get_shader_parameter("hover"); b.create_tween().tween_method(func(x): m.set_shader_parameter("hover", x), float(o) if o != null else 0.0, v, 0.18)
static func ripple(b: Button) -> void:
	if not b.has_meta("fx") or not b.is_inside_tree(): return
	var m: ShaderMaterial = b.get_meta("fx"); var p := b.get_local_mouse_position() - b.size / 2; if absf(p.x) > b.size.x / 2 or absf(p.y) > b.size.y / 2: p = Vector2.ZERO
	b.create_tween().tween_method(func(x): m.set_shader_parameter("rip", Vector3(p.x, p.y, x)), 0.0, 1.05, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
## a small burst of light that survives when the button's screen closes
static func spark(b: Button, style: int) -> void:
	if not b.is_inside_tree(): return
	var l := b.get_canvas_layer_node(); if not l: return
	var c: Color = [CYAN, Color.WHITE, GOLD, CORAL][style]; var at := b.get_global_mouse_position(); if not b.get_global_rect().grow(6).has_point(at): at = b.get_global_rect().get_center()
	var s := Control.new(); s.mouse_filter = Control.MOUSE_FILTER_IGNORE; s.position = at; s.z_index = 90; s.set_meta("k", 0.0); l.add_child(s); s.draw.connect(func():
		var k: float = s.get_meta("k"); var e := 1.0 - pow(1.0 - k, 3.0); s.draw_arc(Vector2.ZERO, 8.0 + 34.0 * e, 0, TAU, 40, Color(c, (1.0 - k) * 0.7), 2.5 * (1.0 - k) + 0.5, true)
		for i in 9: var a := i * TAU / 9 + 0.4; var d := Vector2(cos(a), sin(a)); s.draw_line(d * (14.0 + 34.0 * e), d * (20.0 + 42.0 * e), Color(c, 1.0 - k), 2.4 * (1.0 - k) + 0.3, true))
	var t := s.create_tween(); t.tween_method(func(k): s.set_meta("k", k); s.queue_redraw(), 0.0, 1.0, 0.45); t.tween_callback(s.queue_free)
static func lift(b: Control, s: float) -> void: if b.is_inside_tree(): b.pivot_offset = b.size / 2; b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE * s, 0.18)
static func pop(c: Control, i := 0, from := Vector2(0, 26)) -> void:   ## staggered entrance
	if Config.shot: return
	c.modulate.a = 0.0; var t := c.create_tween().set_parallel(); t.tween_property(c, "modulate:a", 1.0, 0.32).set_delay(i * 0.045); if from == Vector2.ZERO: return
	c.pivot_offset = c.size / 2; c.scale = Vector2(0.94, 0.94); t.tween_property(c, "scale", Vector2.ONE, 0.42).set_delay(i * 0.045).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
static func field(ph: String, t := "", n := 24) -> LineEdit:
	var e := LineEdit.new(); e.placeholder_text = ph; e.text = t; e.max_length = n; e.custom_minimum_size.y = 46; e.add_theme_font_override("font", F_REG); e.add_theme_font_size_override("font_size", 20); e.add_theme_stylebox_override("normal", box(Color(0.07, 0.075, 0.14, 0.92), 12, Color(1, 0.95, 0.88, 0.28), 1, 12)); e.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 12, CYAN, 2, 12)); return e
static func bar(c: Color, hgt := 8.0) -> ProgressBar:
	var p := ProgressBar.new(); p.show_percentage = false; p.max_value = 1.0; p.step = 0.001; p.custom_minimum_size = Vector2(60, hgt); p.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.12), int(hgt / 2), Color.TRANSPARENT, 0, 0)); p.add_theme_stylebox_override("fill", box(c, int(hgt / 2), Color.TRANSPARENT, 0, 0)); return p
static func slider(val: float, lo: float, hi: float, st: float, cb: Callable) -> HSlider:
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = st; s.value = val; s.custom_minimum_size = Vector2(260, 34); s.add_theme_stylebox_override("slider", box(Color(1, 1, 1, 0.14), 4, Color.TRANSPARENT, 0, 4)); s.add_theme_stylebox_override("grabber_area", box(CORAL, 4, Color.TRANSPARENT, 0, 4)); s.add_theme_stylebox_override("grabber_area_highlight", box(GOLD, 4, Color.TRANSPARENT, 0, 4)); s.value_changed.connect(cb); return s
static func scroll(c: Control) -> ScrollContainer: var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; grow(s, true); grow(c); s.add_child(c); return s
