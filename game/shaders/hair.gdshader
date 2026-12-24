shader_type spatial;
render_mode cull_disabled;
// Layered strands. UV2.x is the layer height, UV2.y the hairline mask.
uniform vec3 color : source_color = vec3(0.03, 0.022, 0.018);
uniform bool solid = false;
varying vec3 op;
float h(vec2 p){ p = fract(p * vec2(233.34, 851.73)); p += dot(p, p + 23.45); return fract(p.x * p.y); }
void vertex(){ op = VERTEX; }
void fragment(){
	vec2 g = UV * vec2(46.0, 60.0); vec2 id = floor(g); float r = h(id); vec2 c = fract(g) - 0.5; float d = length(c + (vec2(h(id + 3.1), h(id + 7.7)) - 0.5) * 0.5);
	float t = UV2.x; float streak = h(vec2(floor(UV.x * (solid ? 220.0 : 46.0)), solid ? 1.0 : id.y));
	if (!solid) { float edge = UV2.y; if (t > 0.03 && (d > 0.78 * (1.0 - t * 0.72) || r * 0.35 + t * 0.62 > edge)) discard; if (t <= 0.03 && edge < 0.25 + r * 0.5) discard; }
	ALBEDO = color * (0.45 + 0.75 * t) * (0.75 + 0.6 * streak); ROUGHNESS = 0.42; SPECULAR = 0.35; ANISOTROPY = 0.0; RIM = 0.25; RIM_TINT = 0.6;
}
