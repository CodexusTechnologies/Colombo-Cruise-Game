class_name Ui
## Look and feel: colours, type, animated buttons and panels.

const NAVY := Color("070d22"); const CYAN := Color("22e0ff"); const GOLD := Color("ffc53d"); const INK := Color("f3f7ff"); const DIM := Color("9fb2d4"); const PINK := Color("ff5fa8"); const GREEN := Color("6fe08b"); const RED := Color("ff6b6b")
const F_REG := preload("res://assets/fonts/Outfit-Regular.ttf"); const F_SEMI := preload("res://assets/fonts/Outfit-SemiBold.ttf"); const F_BOLD := preload("res://assets/fonts/Outfit-ExtraBold.ttf"); const F_SI := preload("res://assets/fonts/NotoSansSinhala-Bold.ttf")

static func box(c: Color, r := 16, border := Color.TRANSPARENT, w := 0, pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.border_color = border; s.set_border_width_all(w); s.set_content_margin_all(pad); s.anti_aliasing_size = 1.2; return s
static func glass(r := 18, pad := 18) -> StyleBoxFlat:
	var s := box(Color(0.026, 0.05, 0.125, 0.86), r, Color(0.35, 0.75, 1.0, 0.20), 1, pad); s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 18; return s
static func label(t: String, size := 20, c := INK, f: Font = F_SEMI) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", c); return l
static func para(t: String, size := 18, c := DIM) -> Label: var l := label(t, size, c, F_REG); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
static func panel(pad := 18) -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", glass(20, pad)); return p
static func v(gap := 10) -> VBoxContainer: var b := VBoxContainer.new(); b.add_theme_constant_override("separation", gap); return b
static func h(gap := 10) -> HBoxContainer: var b := HBoxContainer.new(); b.add_theme_constant_override("separation", gap); return b
static func grow(c: Control, vert := false) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if vert: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
static func gap(y: float) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(0, y); return c

## style: 0 quiet, 1 primary, 2 gold, 3 selected
static func button(t: String, cb: Callable, style := 0, size := 20, min_w := 0.0) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_ALL; b.custom_minimum_size = Vector2(min_w, size * 2.35); b.add_theme_font_override("font", F_SEMI); b.add_theme_font_size_override("font_size", size); paint(b, style)
	b.mouse_entered.connect(func(): lift(b, 1.035); Sfx.ui("hover")); b.mouse_exited.connect(func(): lift(b, 1.0)); b.focus_entered.connect(func(): lift(b, 1.035)); b.focus_exited.connect(func(): lift(b, 1.0)); b.button_down.connect(func(): lift(b, 0.96)); b.button_up.connect(func(): lift(b, 1.0))
	b.pressed.connect(func(): Sfx.ui("click"); cb.call()); return b
static func paint(b: Button, style: int) -> void:
	var bg: Color = [Color(0.10, 0.17, 0.33, 0.85), CYAN, GOLD, Color(0.06, 0.42, 0.62, 0.95)][style]; var fg: Color = [INK, Color("04122b"), Color("2a1700"), INK][style]
	var n := box(bg, 13, Color(0.5, 0.85, 1.0, 0.22 if style == 0 else 0.6), 1, 12); n.content_margin_left = 20; n.content_margin_right = 20; n.content_margin_top = 6; n.content_margin_bottom = 6
	if style in [1, 2]: n.shadow_color = Color(bg.r, bg.g, bg.b, 0.35); n.shadow_size = 12
	var ho := n.duplicate(); ho.bg_color = bg.lightened(0.14); ho.border_color = Color(0.7, 0.95, 1.0, 0.8); var di := n.duplicate(); di.bg_color = Color(0.1, 0.13, 0.2, 0.6); di.shadow_size = 0
	for q in [["normal", n], ["hover", ho], ["pressed", ho], ["disabled", di], ["focus", box(Color.TRANSPARENT, 13, Color(1, 1, 1, 0.7), 2, 0)]]: b.add_theme_stylebox_override(q[0], q[1])
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(q, fg)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.68, 0.8, 0.7))
static func lift(b: Control, s: float) -> void: if b.is_inside_tree(): b.pivot_offset = b.size / 2; b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE * s, 0.18)
static func pop(c: Control, i := 0, from := Vector2(0, 26)) -> void:   ## staggered entrance
	c.modulate.a = 0.0; var t := c.create_tween().set_parallel(); t.tween_property(c, "modulate:a", 1.0, 0.32).set_delay(i * 0.045); if from == Vector2.ZERO: return
	c.pivot_offset = c.size / 2; c.scale = Vector2(0.94, 0.94); t.tween_property(c, "scale", Vector2.ONE, 0.42).set_delay(i * 0.045).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
static func field(ph: String, t := "", n := 24) -> LineEdit:
	var e := LineEdit.new(); e.placeholder_text = ph; e.text = t; e.max_length = n; e.custom_minimum_size.y = 46; e.add_theme_font_override("font", F_REG); e.add_theme_font_size_override("font_size", 20); e.add_theme_stylebox_override("normal", box(Color(0.04, 0.08, 0.18, 0.9), 12, Color(0.4, 0.75, 1, 0.3), 1, 12)); e.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), 12, CYAN, 2, 12)); return e
static func bar(c: Color, hgt := 8.0) -> ProgressBar:
	var p := ProgressBar.new(); p.show_percentage = false; p.max_value = 1.0; p.step = 0.001; p.custom_minimum_size = Vector2(60, hgt); p.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.12), int(hgt / 2), Color.TRANSPARENT, 0, 0)); p.add_theme_stylebox_override("fill", box(c, int(hgt / 2), Color.TRANSPARENT, 0, 0)); return p
static func slider(val: float, lo: float, hi: float, st: float, cb: Callable) -> HSlider:
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = st; s.value = val; s.custom_minimum_size = Vector2(260, 34); s.add_theme_stylebox_override("slider", box(Color(1, 1, 1, 0.14), 4, Color.TRANSPARENT, 0, 4)); s.add_theme_stylebox_override("grabber_area", box(CYAN, 4, Color.TRANSPARENT, 0, 4)); s.add_theme_stylebox_override("grabber_area_highlight", box(CYAN, 4, Color.TRANSPARENT, 0, 4)); s.value_changed.connect(cb); return s
static func scroll(c: Control) -> ScrollContainer: var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; grow(s, true); grow(c); s.add_child(c); return s
