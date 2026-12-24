shader_type spatial;
render_mode cull_back;
// Digital advertising boards. UV2.x is the first artwork, UV2.y holds the playlist length plus a phase.
global uniform float night;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 grid = vec2(4.0, 8.0); uniform vec2 res = vec2(320.0, 160.0);
varying flat float first; varying flat float count; varying flat float phase;
float h11(float p){ return fract(sin(p * 91.345) * 47453.545); }
float h21(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex(){ first = floor(UV2.x + 0.5); count = max(1.0, floor(UV2.y)); phase = fract(UV2.y); }
vec3 art(float i, vec2 u, vec2 dx, vec2 dy, float zoom){
	i = first + mod(i, count); u = (u - 0.5) * zoom + 0.5; u = clamp(u, vec2(0.006), vec2(0.994));
	return textureGrad(atlas, (vec2(mod(i, grid.x), floor(i / grid.x)) + u) / grid, dx * zoom / grid, dy * zoom / grid).rgb;
}
void fragment(){
	vec2 u = UV; vec2 dx = dFdx(UV); vec2 dy = dFdy(UV); float T = TIME / 6.5 + phase * 37.0; float slot = floor(T); float t = fract(T);
	float k = smoothstep(0.86, 1.0, t); float kind = floor(h11(slot + phase * 19.0) * 5.0); if (count < 1.5) k = 0.0;
	float za = 0.95 + 0.05 * cos((t + 0.14) * 2.0); float zb = 0.955;
	vec3 c;
	if (kind < 1.0) { float e = k * k * (3.0 - 2.0 * k); vec2 p = u + vec2(e, 0.0); c = p.x < 1.0 ? art(slot, p, dx, dy, za) : art(slot + 1.0, p - vec2(1.0, 0.0), dx, dy, zb); }
	else if (kind < 2.0) { float e = k * k * (3.0 - 2.0 * k); vec2 p = u + vec2(0.0, -e); c = p.y > 0.0 ? art(slot, p, dx, dy, za) : art(slot + 1.0, p + vec2(0.0, 1.0), dx, dy, zb); }
	else if (kind < 3.0) { float e = u.x * 0.7 + u.y * 0.3; float m = smoothstep(e - 0.04, e + 0.04, k * 1.1 - 0.05); c = mix(art(slot, u, dx, dy, za), art(slot + 1.0, u, dx, dy, zb), m) + vec3(0.8, 0.9, 1.0) * smoothstep(0.05, 0.0, abs(e - (k * 1.1 - 0.05))) * step(0.001, k) * step(k, 0.999); }
	else if (kind < 4.0) { float b = h21(floor(u * vec2(16.0, 9.0)) + slot); c = mix(art(slot, u, dx, dy, za), art(slot + 1.0, u, dx, dy, zb), step(b, k * 1.02 - 0.01)); }
	else c = mix(art(slot, u, dx, dy, za - 0.12 * k), art(slot + 1.0, u, dx, dy, zb), k);
	// light sweep right after a new picture arrives
	float sw = t * 7.0 - 0.6; c += vec3(1.0) * 0.16 * smoothstep(0.10, 0.0, abs(u.x + u.y * 0.35 - sw));
	// the diode grid shows up close
	vec2 px = u * res; float fw = max(fwidth(px.x), fwidth(px.y)); float near = 1.0 - smoothstep(0.12, 0.45, fw); vec2 d = fract(px) - 0.5; c *= mix(1.0, 0.72 + 0.5 * smoothstep(0.52, 0.18, length(d)), near);
	ALBEDO = c * 0.10; EMISSION = c * mix(0.85, 1.25, night); ROUGHNESS = 0.25; SPECULAR = 0.4;
}
