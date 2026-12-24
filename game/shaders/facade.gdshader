shader_type spatial;
// Buildings: window grids in metres with reflective glass, room depth and night lights.
global uniform float night;
uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int fixed_style = -1;
uniform vec3 fixed_tint : source_color = vec3(0.92, 0.9, 0.85);
varying vec3 wp; varying flat vec3 col; varying flat float seed; varying flat float style; varying vec3 view_t;
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (fixed_style >= 0) { style = float(fixed_style); col = fixed_tint; seed = 0.37; }
	else { style = floor(COLOR.a * 8.0 + 0.5); col = pow(COLOR.rgb, vec3(2.3)); seed = floor(COLOR.r * 255.0 + 0.5) * 0.0137 + floor(COLOR.b * 255.0 + 0.5) * 0.0211 + UV2.x * 0.0; }
	vec3 n = NORMAL; vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-5));
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 v = VERTEX - cam; view_t = vec3(dot(v, t), v.y, -dot(v, n));
}
void fragment(){
	int s = int(style + 0.5);
	if (s == 1 && fixed_style < 0 && h21(vec2(seed, 5.0)) > 0.45) s = 5;
	vec2 bay = s == 0 ? vec2(1.5, 3.6) : s == 1 ? vec2(3.6, 3.1) : s == 2 ? vec2(2.6, 3.3) : s == 3 ? vec2(3.4, 3.0) : s == 5 ? vec2(4.2, fixed_style >= 0 ? 3.42 : 3.1) : vec2(3.0, 4.6);
	vec4 win = s == 0 ? vec4(0.04, 0.12, 0.96, 0.97) : s == 1 ? vec4(0.14, 0.12, 0.86, 0.84) : s == 2 ? vec4(0.24, 0.30, 0.76, 0.80) : s == 3 ? vec4(0.28, 0.30, 0.72, 0.78) : s == 5 ? vec4(0.05, 0.05, 0.95, 0.90) : vec4(0.30, 0.20, 0.70, 0.80);
	vec2 uv = UV / bay; vec2 id = floor(uv); vec2 f = fract(uv);
	vec2 fw = max(fwidth(uv), vec2(1e-4));
	vec2 a = smoothstep(win.xy - fw, win.xy + fw, f) * (1.0 - smoothstep(win.zw - fw, win.zw + fw, f));
	float w = a.x * a.y;
	float far = clamp(max(fw.x, fw.y) * 1.2 - 0.2, 0.0, 1.0);
	float cover = (win.z - win.x) * (win.w - win.y);
	w = mix(w, cover, far);
	float r = h21(id + floor(seed * 97.0) * 7.1);
	vec3 pl = texture(plaster, UV * 0.13).rgb;
	vec3 wall = col * pl;
	// rain streaks and base grime
	float st = texture(plaster, vec2(UV.x * 0.21, UV.y * 0.012)).r;
	wall *= mix(1.0, 0.72 + 0.35 * st, 0.55) * mix(0.78, 1.0, smoothstep(0.0, 2.2, UV.y));
	float ledge = smoothstep(0.03, 0.0, abs(f.y - 0.985)); wall *= 1.0 - 0.25 * ledge * (1.0 - far);
	if (s == 4) { vec2 m = abs(f - vec2(0.5, 0.52)); float tr = step(m.x, 0.27) * step(m.y, 0.37) * (1.0 - w); wall = mix(wall, vec3(0.95), tr * 0.8 * (1.0 - far)); }
	if (s == 2) { float sh = step(abs(f.x - 0.5), 0.40) * step(abs(f.y - 0.55), 0.25) * (1.0 - w); wall = mix(wall, vec3(0.16, 0.30, 0.27) + 0.15 * vec3(r, 0.2 * r, 0.0), sh * (1.0 - far) * step(0.4, h21(vec2(seed, 3.0)))); }
	// room behind the glass
	vec2 q = (f - win.xy) / (win.zw - win.xy); vec3 d = normalize(view_t); d.z = max(d.z, 0.05);
	float depth = 0.9; vec3 p = vec3(q, 0.0); vec3 dd = vec3(d.x / bay.x / (win.z - win.x), d.y / bay.y / (win.w - win.y), d.z / 3.5);
	vec3 tt = vec3((dd.x > 0.0 ? 1.0 - p.x : -p.x) / (dd.x + (dd.x > 0.0 ? 1e-4 : -1e-4)), (dd.y > 0.0 ? 1.0 - p.y : -p.y) / (dd.y + (dd.y > 0.0 ? 1e-4 : -1e-4)), depth / dd.z);
	float tm = min(tt.x, min(tt.y, tt.z)); vec3 hit = p + dd * tm;
	vec3 room = tm == tt.z ? vec3(0.62, 0.56, 0.48) : tm == tt.y ? (dd.y > 0.0 ? vec3(0.85) : vec3(0.32, 0.24, 0.18)) : vec3(0.5, 0.46, 0.42);
	room *= 0.7 + 0.5 * h21(id + 9.0); float curtain = step(0.55, r) * smoothstep(0.36, 0.40, abs(q.x - 0.5)); room = mix(room, vec3(0.78, 0.7, 0.6) * (0.7 + 0.5 * h21(id + 4.0)), curtain);
	float lit = step(1.0 - (s == 0 ? 0.30 : 0.36), h21(id * 1.7 + seed * 31.0)) * step(0.5, UV.y / bay.y);
	lit = mix(lit, 0.20, far);
	vec3 warm = mix(vec3(1.0, 0.72, 0.40), vec3(0.82, 0.92, 1.0), s == 0 ? step(0.35, r) : step(0.86, r));
	vec3 glass = s == 0 ? mix(vec3(0.05, 0.11, 0.15), vec3(0.10, 0.14, 0.15), step(0.5, h21(vec2(seed, 1.0)))) : vec3(0.05, 0.065, 0.075);
	vec3 frame = vec3(0.12);
	// each pane sits a hair out of true, so reflections break up like real glass
	vec2 tilt = (vec2(h21(id + 3.1), h21(id + 8.7)) - 0.5) * 0.035 + (q - 0.5) * 0.018; NORMAL = normalize(NORMAL + (vec3(tilt, 0.0)) * w * (1.0 - far));
	float reveal = (1.0 - smoothstep(0.0, 0.10, 1.0 - q.y)) * 0.55 + (1.0 - smoothstep(0.0, 0.05, q.x)) * 0.35; 
	float mull = s == 5 ? smoothstep(0.012 + fw.x, 0.012, abs(fract(q.x * 3.0) - 0.5) * 0.333) : s == 0 ? smoothstep(0.035 + fw.y, 0.035, abs(f.y - 0.30)) * 0.8 : 0.0;
	float fr = (s == 0 || s == 5) ? mull * (1.0 - far) * w : (1.0 - far) * step(0.0, 0.03 - min(abs(f.x - 0.5), 1.0) * 1.0) * w;
	ALBEDO = mix(wall, mix(glass, room * 0.28, s == 0 ? 0.12 : 0.35), w); ALBEDO = mix(ALBEDO, frame, fr);
	ALBEDO *= 1.0 - reveal * w * (1.0 - far) * (s == 0 ? 0.35 : 0.8);
	ROUGHNESS = mix(0.86, mix(s == 0 ? 0.10 : 0.12, 0.42, far), w * (1.0 - fr)); METALLIC = mix(0.0, s == 0 ? 0.88 : s == 5 ? 0.6 : 0.4, w * (1.0 - fr)); SPECULAR = 0.5;
	if (s == 5) ALBEDO = mix(ALBEDO, vec3(0.20, 0.28, 0.32), w * (1.0 - fr) * 0.45);
	if (s == 0) { ALBEDO = mix(ALBEDO, vec3(0.32, 0.42, 0.48), w * 0.45); }
	EMISSION = room * warm * lit * w * night * (0.55 + 0.9 * r) * 1.5;
	EMISSION += col * night * 0.05 * (1.0 - smoothstep(0.0, 9.0, UV.y)) * vec3(1.0, 0.75, 0.45);
}
