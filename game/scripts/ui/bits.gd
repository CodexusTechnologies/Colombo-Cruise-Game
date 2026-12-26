class_name Bits
extends Control
## Living pieces of the interface: level badge, coin, sky dial, compass ring,
## price tags and the ring menu around the map. Everything is drawn, nothing is a picture.
var kind := ""
var main: Node
var val := 0.0
var goal := 0.0
var text := ""
var tone := Color.WHITE
var t := 0.0
static func make(k: String, sz: Vector2) -> Bits: var b := Bits.new(); b.kind = k; b.custom_minimum_size = sz; b.mouse_filter = MOUSE_FILTER_IGNORE; return b
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt; val = lerpf(val, goal, 1.0 - exp(-dt * 5.0)); queue_redraw()
static func petal(c: Vector2, r: float, n := 8, dent := 0.10, rot := 0.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in 72: var a := i * TAU / 72.0; var q := r * (1.0 - dent * (0.5 - 0.5 * cos(a * n))); o.append(c + Vector2(cos(a + rot), sin(a + rot)) * q)
	return o
func mid(s: String, at: Vector2, px: int, c: Color, f: Font = Ui.F_BOLD) -> void: var w := f.get_string_size(s, 0, -1, px).x; draw_string(f, at + Vector2(-w * 0.5, px * 0.35), s, 0, -1, px, c)
func grad_poly(p: PackedVector2Array, a: Color, b: Color) -> void:
	var r := Rect2(p[0], Vector2.ZERO); for q in p: r = r.expand(q)
	var c := PackedColorArray(); for q in p: c.append(a.lerp(b, clampf(((q.x - r.position.x) / r.size.x + (q.y - r.position.y) / r.size.y) * 0.5, 0.0, 1.0)))
	draw_polygon(p, c)
func _draw() -> void:
	var c := size * 0.5
	match kind:
		"badge":   # lotus shaped level badge with the experience ring round it
			var r := minf(size.x, size.y) * 0.5; draw_circle(c, r, Color(0.03, 0.04, 0.09, 0.85)); draw_arc(c, r - 4, 0, TAU, 64, Color(1, 1, 1, 0.13), 5, true); var n := maxi(2, int(60 * val))
			for i in n: var p := float(i) / 60.0; if p < val: draw_arc(c, r - 4, -PI / 2 + p * TAU, -PI / 2 + minf(val, p + 1.3 / 60.0) * TAU, 4, Ui.CORAL.lerp(Ui.GOLD, p), 5, true)
			var e := -PI / 2 + val * TAU; draw_circle(c + Vector2(cos(e), sin(e)) * (r - 4), 4.5, Color.WHITE); grad_poly(petal(c, r - 11, 8, 0.13, sin(t * 0.5) * 0.12), Ui.CORAL, Ui.GOLD); mid(text, c, int(r * (0.72 if text.length() < 2 else 0.60)), Color.WHITE)
		"stars":
			for i in 5:
				var o := Vector2((i + 0.5) * size.x / 5.0, c.y); var r := minf(size.x / 11.0, size.y * 0.46); var p := PackedVector2Array(); for k in 10: var a := -PI / 2 + k * PI / 5.0; p.append(o + Vector2(cos(a), sin(a)) * r * (1.0 if k % 2 == 0 else 0.46))
				draw_colored_polygon(p, Ui.GOLD if val > i + 0.5 else Color(1, 1, 1, 0.16))
		"coin":   # a coin that turns
			var r := minf(size.x, size.y) * 0.46; var k := absf(cos(t * 1.3)) * 0.35 + 0.65; draw_set_transform(c, 0.0, Vector2(k, 1)); draw_circle(Vector2(2, 0), r, Color("b36a00")); draw_circle(Vector2.ZERO, r, Color("ffc23d")); draw_arc(Vector2.ZERO, r * 0.78, 0, TAU, 32, Color("fff0b8"), r * 0.10, true); mid("Rs", Vector2(0, 0), int(r * 0.86), Color("8a4b00")); draw_set_transform(Vector2.ZERO)
		"sky":   # the sun or the moon travels across a small sky
			if not main or not main.sky: return
			var h: float = main.sky.hour; var nt: float = main.sky.night; var rn: float = main.sky.rain; var w := size.x; var by := size.y - 5.0; var r := minf(w * 0.5 - 8, size.y - 14); var o := Vector2(w * 0.5, by); var top := Color("3aa8ff").lerp(Color("141a4d"), nt).lerp(Color("5c6a7a"), rn * 0.7); var low := Color("ffd9a0").lerp(Color("3a2a6b"), nt).lerp(Color("8a96a2"), rn * 0.7); var pts := PackedVector2Array([o + Vector2(-r, 0)]); var cs := PackedColorArray([low])
			for i in 33: var a := PI + i * PI / 32.0; var q := o + Vector2(cos(a), sin(a)) * r; pts.append(q); cs.append(low.lerp(top, (o.y - q.y) / r))
			draw_polygon(pts, cs); draw_arc(o, r, PI, TAU, 48, Color(1, 1, 1, 0.55), 1.6, true); draw_line(o - Vector2(r + 6, 0), o + Vector2(r + 6, 0), Color(1, 1, 1, 0.55), 1.6, true)
			for i in 6: if nt > 0.3: draw_circle(o + Vector2(cos(PI + 0.4 + i * 0.47), sin(PI + 0.4 + i * 0.47)) * r * (0.45 + 0.13 * (i % 3)), 1.2, Color(1, 1, 1, nt * (0.5 + 0.5 * sin(t * 2.0 + i))))
			var dayt := h > 6.0 and h < 18.0; var k := (h - 6.0) / 12.0 if dayt else fposmod(h - 18.0, 24.0) / 12.0; var a2 := PI + clampf(k, 0.02, 0.98) * PI; var s := o + Vector2(cos(a2), sin(a2)) * r * 0.80
			if dayt: draw_circle(s, 11, Color(1, 0.85, 0.4, 0.3)); draw_circle(s, 7, Color("fff1b0"))
			else: draw_circle(s, 7, Color("f2f4ff")); draw_circle(s + Vector2(3, -2), 6, top)
			if rn > 0.15: for i in 7: var x := o.x - r * 0.7 + i * r * 0.23; var y := o.y - 6 - fposmod(t * 40.0 + i * 13.0, r * 0.62); draw_line(Vector2(x, y), Vector2(x - 2, y + 6), Color(0.85, 0.93, 1, 0.8), 1.4, true)
		"compass":   # ring round the little map
			var r := minf(size.x, size.y) * 0.5 - 4; draw_arc(c, r, 0, TAU, 96, Color(0.03, 0.04, 0.09, 0.9), 9, true); draw_arc(c, r + 3.6, 0, TAU, 96, Color(1, 1, 1, 0.35), 1.5, true); var y: float = main.yaw if main else 0.0
			for i in 36: var a := i * TAU / 36.0 - PI / 2 + y; var d := Vector2(cos(a), sin(a)); if i % 9: draw_line(c + d * (r - 2.5), c + d * (r + 2.5), Color(1, 1, 1, 0.35), 1.3, true)
			for i in 4: var a := i * PI / 2 - PI / 2 + y; var p := c + Vector2(cos(a), sin(a)) * r; draw_circle(p, 12, Ui.CORAL if i == 0 else Color(0.10, 0.12, 0.22)); mid(["N", "E", "S", "W"][i], p, 14, Color.WHITE)
		"bars":   # phone signal and battery
			for i in 4: draw_rect(Rect2(i * 6, size.y - 4 - i * 3, 4, 4 + i * 3), tone)
			draw_rect(Rect2(34, 4, 24, 11), tone, false, 1.5); draw_rect(Rect2(36, 6, 20 * val, 7), tone); draw_rect(Rect2(59, 7, 2, 5), tone)
		"ring":   # progress circle with a word in the middle
			var r := minf(size.x, size.y) * 0.5 - 5; draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, 0.12), 8, true); if val > 0.005: draw_arc(c, r, -PI / 2, -PI / 2 + TAU * val, 64, tone, 8, true)
			mid(text, c, int(r * 0.62), Ui.INK)

## a price tag shaped like a ticket. Shows the price, the level it opens at or that you own it
static func price(v: int, own := false, need := 0) -> PanelContainer:
	var lock := need > Profile.level() and not own; var p := PanelContainer.new(); var col := Color(1, 1, 1, 0.10) if lock else (Color("123d38") if own else Color("ffc23d")); var s := Ui.box(col, 14, Color(1, 1, 1, 0.25) if lock else (Ui.CYAN if own else Color("fff0b8")), 1, 6); s.corner_radius_top_right = 5; s.corner_radius_bottom_left = 5; s.content_margin_left = 10; s.content_margin_right = 14; p.add_theme_stylebox_override("panel", s); p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := Ui.h(7); p.add_child(h); if lock or own: h.add_child(Ui.pic("lock" if lock else "check", 19, Ui.DIM if lock else Ui.CYAN)) 
	else: h.add_child(make("coin", Vector2(24, 24)))
	h.add_child(Ui.label("Level %d" % need if lock else ("Yours" if own else ("Free" if v == 0 else Catalog.money(v).substr(3))), 19, Ui.DIM if lock else (Ui.CYAN if own else Color("3a2200")), Ui.F_BOLD)); return p
