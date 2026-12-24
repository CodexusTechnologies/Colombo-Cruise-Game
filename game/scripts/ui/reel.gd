class_name Reel
extends Control
## Moving artwork used by the menus: adverts, the logo ribbon and the animated title.
var kind := "ad"
var tall := false
var list := [0, 1]
var text := ""
var font_size := 120
var top := Color.WHITE
var bottom := Color.WHITE
var hold := 4.5
var t := 0.0
static var logos := ["savion", "vagrona", "flaventia", "ewowe", "electronics", "motors", "agro", "publications", "xivix", "adlab", "codexus"]

static func ad(l: Array, is_tall := false, hold_s := 4.5) -> Reel: var r := Reel.new(); r.list = l; r.tall = is_tall; r.hold = hold_s; r.clip_contents = true; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func title(s: String, size_px: int, a: Color, b: Color) -> Reel:
	var r := Reel.new(); r.kind = "title"; r.text = s; r.font_size = size_px; r.top = a; r.bottom = b; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.custom_minimum_size = Vector2(Ui.F_BOLD.get_string_size(s, 0, -1, size_px).x + s.length() * 3.0, size_px * 0.92)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ui_shine.gdshader"); m.set_shader_parameter("top", a); m.set_shader_parameter("bottom", b); m.set_shader_parameter("height", size_px * 0.95); r.material = m; return r
static func ribbon() -> Reel: var r := Reel.new(); r.kind = "ribbon"; r.clip_contents = true; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.custom_minimum_size.y = 40; return r
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt if not Config.shot else 0.12
	if kind == "title": material.set_shader_parameter("phase", fposmod(t * 520.0, 3600.0) - 300.0)
	queue_redraw()
func _draw() -> void:
	match kind:
		"ad":
			var n: int = list[1]; var k := int(t / hold); var f := smoothstep(0.82, 1.0, fposmod(t, hold) / hold); var tex: Texture2D = load("res://assets/brands/ads_%s.jpg" % ("tall" if tall else "wide")); var g := Vector2(6, 4) if tall else Vector2(4, 8); var c := tex.get_size() / g
			for q in ([[k, 0.0, fposmod(t, hold) / hold], [k + 1, 1.0 - f, 0.0]] if f > 0.0 and n > 1 else [[k, 0.0, fposmod(t, hold) / hold]]):
				var i: int = int(list[0]) + int(q[0]) % n; var z: float = 0.03 * q[2]; draw_texture_rect_region(tex, Rect2(Vector2(size.x * q[1], 0), size), Rect2(Vector2(i % int(g.x), i / int(g.x)) * c + c * (0.004 + z * 0.5), c * (0.992 - z)))
		"title":
			var x := 0.0; var f := Ui.F_BOLD
			for i in text.length():
				var k := clampf((t - 0.35 - i * 0.07) / 0.75, 0.0, 1.0); var e := 1.0 - pow(1.0 - k, 4.0); draw_string(f, Vector2(x, font_size * 0.80 + (1.0 - e) * font_size * 0.55), text[i], 0, -1, font_size, Color(1, 1, 1, e)); x += f.get_string_size(text[i], 0, -1, font_size).x + 3.0
		"ribbon":
			var x := -fposmod(t * 38.0, _span()); var guard := 0
			while x < size.x and guard < 60:
				var l: String = logos[guard % logos.size()]; var tx: Texture2D = load("res://assets/brands/logo_%s.png" % l); var h := size.y if l in ["motors", "agro", "publications"] else size.y * 0.56; var w := h * tx.get_width() / tx.get_height()
				if x + w > 0: draw_texture_rect(tx, Rect2(x, (size.y - h) / 2, w, h), false, Color(1, 1, 1, 0.92))
				x += w + 64.0; guard += 1
var _sp := 0.0
func _span() -> float:
	if _sp == 0.0:
		for l in logos: var tx: Texture2D = load("res://assets/brands/logo_%s.png" % l); var h := size.y if l in ["motors", "agro", "publications"] else size.y * 0.56; _sp += h * tx.get_width() / tx.get_height() + 64.0
	return maxf(_sp, 1.0)
