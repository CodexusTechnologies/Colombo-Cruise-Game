class_name HomeArt
extends Control
## Small illustrated card for each property.
var seed_v := 1
var tier := 0
func _draw() -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed_v; var s := size; var g := PackedColorArray([Color("1c2b6b"), Color("1c2b6b"), Color("ff9a5a"), Color("ff9a5a")]); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), g); draw_circle(Vector2(s.x * 0.74, s.y * 0.55), 22, Color("ffe0a0"))
	for i in 9: var w := r.randf_range(14, 30); var h := r.randf_range(20, 62); draw_rect(Rect2(i * 24 - 4, s.y * 0.86 - h, w, h), Color(0.10, 0.10, 0.26, 0.75))
	draw_rect(Rect2(0, s.y * 0.84, s.x, s.y * 0.16), Color("0c1a3d")); var n := [2, 4, 2, 5, 2, 7, 9][tier] as int; var bw := [64, 60, 92, 70, 118, 66, 58][tier] as int; var bh := n * 12 + 8; var x := s.x * 0.3 - bw * 0.35; var y := s.y * 0.88 - bh; draw_rect(Rect2(x, y, bw, bh), Color("f2e9d8") if tier < 5 else Color("bfe6f2"))
	for i in n: for j in int(bw / 14): draw_rect(Rect2(x + 5 + j * 14, y + 6 + i * 12, 8, 6), Color("ffd36b") if r.randf() < 0.6 else Color("39507d"))
	if tier in [0, 2, 4]: draw_colored_polygon(PackedVector2Array([Vector2(x - 8, y), Vector2(x + bw + 8, y), Vector2(x + bw * 0.75, y - 20), Vector2(x + bw * 0.25, y - 20)]), Color("b4492d"))
