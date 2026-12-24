class_name MapView
extends Control
## The city map. Used as a rotating minimap and as the full screen map.

var main: Node
var full := false
var zoom := 0.55
var center := Vector2.ZERO
var tex: Texture2D
var drag := false
var moved := 0.0
var filt := ""
signal picked(p: Vector3, name: String)

func _ready() -> void: tex = load("res://assets/world/map.png"); clip_contents = true; mouse_filter = MOUSE_FILTER_STOP if full else MOUSE_FILTER_IGNORE
func w2s(p: Vector2) -> Vector2: return size / 2 + ((p - center) * zoom).rotated(_rot())
func s2w(p: Vector2) -> Vector2: return center + (p - size / 2).rotated(-_rot()) / zoom
func _rot() -> float: return 0.0 if full else main.yaw
func _process(_dt: float) -> void:
	if not is_visible_in_tree() or not main or not main.playing: return
	if not full: var p: Vector3 = main.player_pos(); center = Vector2(p.x, p.z); zoom = lerpf(zoom, 0.62 - clampf(absf(main.car.speed) * 0.008, 0.0, 0.28) if main.in_car else 0.95, 0.03)
	queue_redraw()
func _draw() -> void:
	if not main or not main.playing: return
	var m: Array = City.meta.map; draw_rect(Rect2(Vector2.ZERO, size), Color("0b2f4a")); draw_set_transform(size / 2, _rot(), Vector2.ONE * zoom); draw_texture_rect(tex, Rect2(Vector2(m[0], m[1]) - center, Vector2(m[2] - m[0], m[3] - m[1])), false); draw_set_transform(Vector2.ZERO)
	var rt: PackedVector2Array = main.route
	if rt.size() > 1:
		var pts := PackedVector2Array(); for q in rt: pts.append(w2s(q))
		draw_polyline(pts, Color(0, 0.05, 0.15, 0.7), 9.0, true); draw_polyline(pts, Ui.GOLD, 5.0, true)
	for l in City.meta.landmarks:
		var f: bool = Profile.d.found.has(l.id); _pin(Vector2(l.x, l.z), Ui.GOLD if f else Color(0.6, 0.68, 0.8), "star", l.name if full and (zoom > 0.3) else "")
	for a in main.acts.marks:
		if a.kind == "home" and not Profile.d.homes.has(a.id) and not full: continue
		_pin(Vector2(a.pos.x, a.pos.z), a.col if Profile.level() >= a.level else Color(0.45, 0.5, 0.6), a.kind, a.name if full and zoom > 0.42 else "")
	if main.car: _dot(Vector2(main.car.global_position.x, main.car.global_position.z), Ui.CYAN, 6.0)
	for id in main.remotes: var r: Dictionary = main.remotes[id]; var rp: Vector3 = r.car.global_position if r.inside else r.p.global_position; _dot(Vector2(rp.x, rp.z), Ui.PINK, 7.0); if full: draw_string(Ui.F_SEMI, w2s(Vector2(rp.x, rp.z)) + Vector2(12, 5), Net.players.get(id, {}).get("name", ""), 0, -1, 16, Ui.INK)
	if main.dest != Vector3.INF: var s2 := w2s(Vector2(main.dest.x, main.dest.z)); s2 = s2 if full else edge(s2); draw_circle(s2, 9.0 + 2.0 * sin(Time.get_ticks_msec() * 0.006), Color(1, 0.77, 0.24, 0.35)); draw_circle(s2, 6.0, Ui.GOLD)
	var pp: Vector3 = main.player_pos(); var c := w2s(Vector2(pp.x, pp.z)); var ry: float = main.car.rotation.y if main.in_car else main.body.rotation.y; var d := Vector2(-sin(ry), -cos(ry)).rotated(_rot()); var n := Vector2(-d.y, d.x); var tri := PackedVector2Array([c + d * 13, c - d * 8 + n * 9, c - d * 4, c - d * 8 - n * 9]); draw_colored_polygon(tri, Color.WHITE); draw_polyline(tri + PackedVector2Array([tri[0]]), Ui.NAVY, 2.0, true)
func edge(s: Vector2) -> Vector2: var o := s - size / 2; var r := minf(size.x, size.y) / 2 - 14.0; return size / 2 + (o.limit_length(r))
func _dot(p: Vector2, c: Color, r: float) -> void: var s := w2s(p); if Rect2(Vector2.ZERO, size).has_point(s): draw_circle(s, r + 2.0, Ui.NAVY); draw_circle(s, r, c)
func _pin(p: Vector2, c: Color, kind: String, t: String) -> void:
	var s := w2s(p); if not Rect2(Vector2(-20, -20), size + Vector2(40, 40)).has_point(s): return
	var r := 11.0 if full else 7.5; draw_circle(s, r + 1.5, Ui.NAVY); draw_circle(s, r, c); icon(self, kind, s, r * 0.62, Ui.NAVY)
	if t != "": draw_string_outline(Ui.F_SEMI, s + Vector2(r + 5, 5), t, 0, -1, 15, 5, Color(0.02, 0.05, 0.12, 0.9)); draw_string(Ui.F_SEMI, s + Vector2(r + 5, 5), t, 0, -1, 15, Ui.INK)
static func icon(ci: CanvasItem, k: String, s: Vector2, r: float, c: Color) -> void:
	if k in ["star", "tour"]:
		var a := PackedVector2Array()
		for i in 10: a.append(s + Vector2(sin(i * PI / 5), -cos(i * PI / 5)) * r * (1.15 if i % 2 == 0 else 0.5))
		ci.draw_colored_polygon(a, c)
	elif k == "trial": ci.draw_arc(s, r * 0.8, 0, TAU, 20, c, r * 0.28, true); ci.draw_line(s, s + Vector2(0, -r * 0.6), c, r * 0.25, true)
	elif k == "park": ci.draw_string(Ui.F_BOLD, s + Vector2(-r * 0.65, r * 0.75), "P", 0, -1, int(r * 2.1), c)
	elif k == "shop": ci.draw_rect(Rect2(s + Vector2(-r * 0.8, -r * 0.2), Vector2(r * 1.6, r * 1.0)), c); ci.draw_arc(s + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 12, c, r * 0.25, true)
	elif k == "home": ci.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -r), s + Vector2(r, 0), s + Vector2(r * 0.65, 0), s + Vector2(r * 0.65, r * 0.85), s + Vector2(-r * 0.65, r * 0.85), s + Vector2(-r * 0.65, 0), s + Vector2(-r, 0)]), c)
func _gui_input(e: InputEvent) -> void:
	if not full: return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: _zoom(1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: _zoom(1 / 1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: drag = true; moved = 0.0
			else:
				drag = false
				if moved < 8.0: _pick(e.position)
	elif e is InputEventMouseMotion and drag: center -= e.relative / zoom; moved += e.relative.length()
	elif e is InputEventMagnifyGesture: _zoom(e.factor, e.position)
func _zoom(f: float, at: Vector2) -> void: var w := s2w(at); zoom = clampf(zoom * f, 0.11, 2.5); center += w - s2w(at)
func _pick(at: Vector2) -> void:
	var b := ""; var bd := 20.0; var bp := s2w(at)
	for l in City.meta.landmarks: var d := w2s(Vector2(l.x, l.z)).distance_to(at); if d < bd: bd = d; b = l.name; bp = Vector2(l.x, l.z)
	for a in main.acts.marks: var d := w2s(Vector2(a.pos.x, a.pos.z)).distance_to(at); if d < bd: bd = d; b = a.name; bp = Vector2(a.pos.x, a.pos.z)
	if b == "": var n := Roads.nearest(bp); if n.is_empty(): return
	if b == "": var n2 := Roads.nearest(bp); b = n2.n if n2.n != "" else City.area_name(Vector3(bp.x, 0, bp.y))
	picked.emit(Vector3(bp.x, 0, bp.y), b)
