class_name Gauge
extends Control
## Animated speed dial.
var main: Node
var v := 0.0
func _process(_d: float) -> void:
	visible = main and main.playing and main.in_car
	if visible: v = lerpf(v, absf(main.car.speed) * (3.6 if int(Config.data.units) == 0 else 2.237), 0.2); queue_redraw()
func _draw() -> void:
	var c := size / 2; var r := size.x * 0.44; var top: float = main.car.stat.top * 1.08 * (1.0 if int(Config.data.units) == 0 else 0.621); var a0 := PI * 0.78; var a1 := PI * 2.22; var k := clampf(v / top, 0.0, 1.0)
	draw_circle(c, r * 1.12, Color(0.02, 0.045, 0.11, 0.78)); draw_arc(c, r * 1.12, 0, TAU, 72, Color(0.4, 0.8, 1, 0.25), 1.5, true); draw_arc(c, r * 0.93, a0, a1, 64, Color(1, 1, 1, 0.12), 9.0, true)
	var n := int(56 * k)
	for i in n: var p := float(i) / 56; draw_arc(c, r * 0.93, lerpf(a0, a1, p), lerpf(a0, a1, p + 1.15 / 56), 4, Ui.CYAN.lerp(Ui.PINK, smoothstep(0.5, 1.0, p)), 9.0, true)
	for i in 9: var a := lerpf(a0, a1, i / 8.0); var d := Vector2(cos(a), sin(a)); draw_line(c + d * r * 0.76, c + d * r * 0.83, Color(1, 1, 1, 0.5), 2.0, true)
	var t := str(int(round(v))); var f := Ui.F_BOLD; var w := f.get_string_size(t, 0, -1, 58).x; draw_string(f, c + Vector2(-w / 2, 16), t, 0, -1, 58, Ui.INK); var u := "km per hour" if int(Config.data.units) == 0 else "miles per hour"; var w2 := Ui.F_REG.get_string_size(u, 0, -1, 14).x; draw_string(Ui.F_REG, c + Vector2(-w2 / 2, 40), u, 0, -1, 14, Ui.DIM)
	var g := "R" if main.car.speed < -0.3 else ("P" if v < 0.6 else "D"); draw_string(f, c + Vector2(-8, -42), g, 0, -1, 24, Ui.GOLD)
	if main.car.lights: draw_circle(c + Vector2(-34, 62), 5, Ui.GREEN)
