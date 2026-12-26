class_name TouchPad
extends Control
## Touch controls: a movement stick on the left, actions on the right and
## free camera dragging everywhere else.
var main: Node
var stick := -1
var origin := Vector2.ZERO
var knob := Vector2.ZERO
var cams := {}
var held := {}
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
func btns() -> Array:
	var s := size; var o := []
	if main.photo: return [["photo", "Close", Vector2(s.x - 90, 90), 44.0], ["use", "Snap", Vector2(s.x - 120, s.y * 0.5), 64.0]]
	if main.in_car: o = [["gas", "Go", Vector2(s.x - 110, s.y - 150), 72.0], ["rev", "Brake", Vector2(s.x - 270, s.y - 110), 58.0], ["brake", "Drift", Vector2(s.x - 250, s.y - 260), 42.0], ["horn", "Horn", Vector2(s.x - 90, s.y - 300), 38.0], ["lights", "Light", Vector2(s.x - 190, s.y - 350), 34.0]]
	else: o = [["run", "Run", Vector2(s.x - 110, s.y - 140), 58.0], ["call", "Car", Vector2(s.x - 240, s.y - 110), 40.0], ["brake", "Jump", Vector2(s.x - 110, s.y - 262), 44.0], ["emote1", "Wave", Vector2(s.x - 226, s.y - 230), 34.0]]
	o.append(["use", "Use", Vector2(s.x - 400, s.y - 110), 46.0]); o.append(["camera", "View", Vector2(s.x - 70, s.y * 0.47), 32.0]); o.append(["phone", "Phone", Vector2(s.x - 70, s.y * 0.47 - 84), 32.0]); o.append(["photo", "Photo", Vector2(s.x - 150, s.y * 0.47), 32.0]); o.append(["menu", "Menu", Vector2(s.x - 60, 60), 34.0])
	if Net.on: o.append(["talk", "Talk", Vector2(s.x - 230, s.y * 0.47), 34.0]); o.append(["chat", "Chat", Vector2(s.x - 310, s.y * 0.47), 32.0])
	return o
func _process(_d: float) -> void:
	visible = Config.touch() and main and main.playing and not main.ui.blocking()
	if visible: queue_redraw()
	elif main and (stick >= 0 or not held.is_empty()): stick = -1; main.touch_move = Vector2.ZERO; main.touch_btn.clear(); held.clear()
func _draw() -> void:
	var c := origin if stick >= 0 else Vector2(170, size.y - 170); draw_circle(c, 95, Color(0.05, 0.1, 0.2, 0.35)); draw_arc(c, 95, 0, TAU, 60, Color(0.5, 0.9, 1, 0.45), 2.5, true); draw_circle(c + knob, 40, Color(0.13, 0.88, 1.0, 0.65))
	for b in btns(): var on: bool = held.values().has(b[0]); draw_circle(b[2], b[3], Color(0.13, 0.7, 0.9, 0.55) if on else Color(0.05, 0.1, 0.2, 0.5)); draw_arc(b[2], b[3], 0, TAU, 48, Color(0.5, 0.9, 1, 0.6), 2.0, true); var fs := int(b[3] * 0.42); var w := Ui.F_SEMI.get_string_size(b[1], 0, -1, fs).x; draw_string(Ui.F_SEMI, b[2] + Vector2(-w / 2, fs * 0.35), b[1], 0, -1, fs, Ui.INK)
func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			for b in btns():
				if p.distance_to(b[2]) < b[3] * 1.15:
					held[e.index] = b[0]; main.touch_btn[b[0]] = true
					if b[0] == "menu": main.ui.toggle_menu()
					elif b[0] in ["use", "call", "emote1", "camera", "photo", "lights", "chat", "phone"]: main.do(b[0])
					get_viewport().set_input_as_handled(); return
			if p.x < size.x * 0.42 and p.y > size.y * 0.35 and stick < 0: stick = e.index; origin = p; knob = Vector2.ZERO
			elif p.y > 60: cams[e.index] = true
		else:
			if held.has(e.index): main.touch_btn[held[e.index]] = false; held.erase(e.index)
			if e.index == stick: stick = -1; knob = Vector2.ZERO; main.touch_move = Vector2.ZERO
			cams.erase(e.index)
	elif e is InputEventScreenDrag:
		if e.index == stick: var p2: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position; knob = (p2 - origin).limit_length(95.0); main.touch_move = knob / 95.0 if knob.length() > 12.0 else Vector2(0.0001, 0)
		elif cams.has(e.index): main.look(e.relative * 0.0045)
