shader_type spatial;
// Buildings: real depth in every opening, frames, rooms with curtains and
// furniture behind the glass, sills, weathered plaster and lights at night.
global uniform float night; global uniform float wet;
uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wear : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int fixed_style = -1;
uniform vec3 fixed_tint : source_color = vec3(0.92, 0.9, 0.85);
uniform float age = 1.0;
varying vec3 wp; varying flat vec3 col; varying flat float seed; varying flat float style; varying vec3 view_t;
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float box2(vec2 p, vec2 a, vec2 b, vec2 w){ vec2 q = smoothstep(a - w, a + w, p) * (1.0 - smoothstep(b - w, b + w, p)); return q.x * q.y; }
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (fixed_style >= 0) { style = float(fixed_style); col = fixed_tint; seed = 0.37; }
	else { style = floor(COLOR.a * 8.0 + 0.5); col = pow(COLOR.rgb, vec3(2.3)); seed = floor(COLOR.r * 255.0 + 0.5) * 0.0137 + floor(COLOR.b * 255.0 + 0.5) * 0.0211 + UV2.x * 0.0; }
	vec3 n = NORMAL; vec3 t = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-5));
	TANGENT = t; BINORMAL = vec3(0.0, 1.0, 0.0);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 v = VERTEX - cam; view_t = vec3(dot(v, t), v.y, -dot(v, n));
}
void fragment(){
	int s = int(style + 0.5);
	if (s == 1 && fixed_style < 0 && h21(vec2(seed, 5.0)) > 0.45) s = 5;
	vec2 bay = s == 0 ? vec2(1.5, 3.6) : s == 1 ? vec2(3.6, 3.1) : s == 2 ? vec2(2.6, 3.3) : s == 3 ? vec2(3.4, 3.0) : s == 5 ? vec2(4.2, fixed_style >= 0 ? 3.42 : 3.1) : vec2(3.0, 4.6);
	vec4 win = s == 0 ? vec4(0.03, 0.10, 0.97, 0.98) : s == 1 ? vec4(0.14, 0.12, 0.86, 0.84) : s == 2 ? vec4(0.24, 0.30, 0.76, 0.80) : s == 3 ? vec4(0.26, 0.28, 0.74, 0.78) : s == 5 ? vec4(0.05, 0.05, 0.95, 0.90) : vec4(0.30, 0.20, 0.70, 0.80);
	float dep = s == 0 ? 0.05 : s == 5 ? 0.34 : s == 1 ? 0.22 : 0.17;
	vec2 uv = UV / bay; vec2 id = floor(uv); vec2 pm = fract(uv) * bay; vec2 a = win.xy * bay; vec2 b = win.zw * bay; vec2 sz = b - a;
	vec2 fw = max(fwidth(UV), vec2(1e-4)); float fm = max(fw.x / bay.x, fw.y / bay.y); float far = clamp(fm * 1.3 - 0.2, 0.0, 1.0); float near = 1.0 - smoothstep(0.02, 0.09, fm);
	float open = box2(pm, a, b, fw * 0.6); open = mix(open, sz.x * sz.y / (bay.x * bay.y), far);
	float r = h21(id + floor(seed * 97.0) * 7.1); float r2 = h21(id * 1.31 + floor(seed * 61.0));
	vec3 d = normalize(view_t); d.z = max(d.z, 0.06);
	// ---- wall
	vec2 pu = UV * 0.13 + seed; vec3 pl = texture(plaster, pu).rgb; vec3 we = texture(wear, vec2(UV.x * 0.085 + seed, -UV.y * 0.045)).rgb; vec3 w2 = texture(wear, vec2(UV.x * 0.19, UV.y * 0.19) + seed).rgb;
	float old = age * (s == 0 ? 0.25 : 0.55 + 0.75 * h21(vec2(seed, 9.0)));
	vec3 wall = col * mix(vec3(1.0), pl, 0.8);
	float under = smoothstep(b.x + 0.12, b.x - 0.05, pm.x) * smoothstep(a.x - 0.12, a.x + 0.05, pm.x) * smoothstep(a.y - 1.3, a.y, pm.y) * step(pm.y, a.y);   // dirt washed down from the sills
	float drip = clamp(we.b * (0.45 + 0.9 * under) + 0.35 * under * we.b, 0.0, 1.0) * old;
	wall = mix(wall, wall * vec3(0.46, 0.45, 0.42), drip * 0.62 * near + drip * 0.30 * (1.0 - near));
	wall = mix(wall, wall * vec3(0.60, 0.62, 0.52), w2.g * 0.40 * old);
	float base = 1.0 - smoothstep(0.0, 1.4 + we.g, UV.y); wall = mix(wall, wall * vec3(0.42, 0.40, 0.36), base * 0.75 * age);
	wall *= 1.0 - w2.r * 0.55 * near * old;
	float slab = smoothstep(0.06, 0.0, abs(pm.y - bay.y + 0.06)); wall *= 1.0 - 0.22 * slab * (1.0 - far); 
	vec3 nm = mix(vec3(0.5, 0.5, 1.0), texture(plaster_n, pu * 3.0).rgb, near * 0.9);
	// raised surround, sill and the shadow it throws
	vec2 e = max(a - pm, pm - b); float ed = max(e.x, e.y); float isw = 1.0 - open; float ao = 0.0;
	if (s == 4) { float tr = step(ed, 0.17) * step(0.0, ed); wall = mix(wall, vec3(0.86, 0.85, 0.80) * pl * (1.0 - drip * 0.4), tr * (1.0 - far)); ao += smoothstep(0.26, 0.17, ed) * step(0.17, ed) * 0.35; }
	if (s == 2 || s == 3 || s == 1) {
		float sill = box2(pm, vec2(a.x - 0.10, a.y - 0.09), vec2(b.x + 0.10, a.y), fw); wall = mix(wall, wall * 1.22 + 0.03, sill * (1.0 - far)); ao += box2(pm, vec2(a.x - 0.08, a.y - 0.24), vec2(b.x + 0.12, a.y - 0.09), vec2(0.03)) * 0.5;
		float hood = box2(pm, vec2(a.x - 0.14, b.y + 0.02), vec2(b.x + 0.14, b.y + 0.11), fw); wall = mix(wall, wall * 1.16, hood * (1.0 - far)); 
	}
	if (s == 2 && h21(vec2(seed, 3.0)) > 0.4) {   // wooden shutters folded open
		float sh = box2(pm, vec2(a.x - 0.50, a.y), vec2(a.x - 0.03, b.y), fw) + box2(pm, vec2(b.x + 0.03, a.y), vec2(b.x + 0.50, b.y), fw); float sl = smoothstep(0.2, 0.9, fract(pm.y * 13.0));
		vec3 sc = mix(vec3(0.06, 0.16, 0.14), vec3(0.24, 0.10, 0.05), step(0.5, h21(vec2(seed, 13.0)))) * (0.55 + 0.6 * mix(sl, 0.5, 1.0 - near)); wall = mix(wall, sc, sh * (1.0 - far)); nm.y = mix(nm.y, 0.5 + 0.3 * (sl - 0.5), sh * near);
	}
	// ---- through the opening to the glass
	vec2 pg = pm + d.xy / d.z * dep; float inside = box2(pg, a, b, fw * 0.6); inside = mix(inside, 1.0, far);
	vec3 rev = col * pl * (pg.y > b.y ? 0.26 : pg.y < a.y ? 0.92 : 0.52);   // top, sill and side of the reveal
	vec2 q = clamp((pg - a) / sz, 0.0, 1.0);
	float bar = 0.055; float fr = 1.0 - box2(pg, a + bar, b - bar, fw * 0.6); float cols_ = s == 5 ? 3.0 : s == 0 ? 1.0 : s == 1 ? 3.0 : 2.0; float bx = abs(fract(q.x * cols_ + 0.5) - 0.5) / cols_ * sz.x; if (cols_ > 1.5) fr = max(fr, 1.0 - smoothstep(0.028, 0.028 + fw.x, bx));
	if (s == 0) fr = max(fr, 1.0 - smoothstep(0.03, 0.03 + fw.y, abs(pg.y - a.y - sz.y * 0.26)));
	if (s == 2 || s == 3 || s == 4) fr = max(fr, 1.0 - smoothstep(0.024, 0.024 + fw.y, abs(pg.y - a.y - sz.y * 0.68)));
	fr = mix(fr, s == 0 ? 0.12 : 0.22, far);
	float grill = 0.0; if ((s == 2 || s == 3) && h21(vec2(seed, 21.0)) > 0.45) grill = (1.0 - smoothstep(0.009, 0.009 + fw.x, abs(fract(pg.x * 7.0) - 0.5) / 7.0)) * near;
	// room behind the glass
	float depth = 0.95; vec3 p = vec3(q, 0.0); vec3 dd = vec3(d.x / sz.x, d.y / sz.y, d.z / 3.6);
	vec3 tt = vec3((dd.x > 0.0 ? 1.0 - p.x : -p.x) / (dd.x + (dd.x > 0.0 ? 1e-4 : -1e-4)), (dd.y > 0.0 ? 1.0 - p.y : -p.y) / (dd.y + (dd.y > 0.0 ? 1e-4 : -1e-4)), depth / dd.z);
	float tm = min(tt.x, min(tt.y, tt.z)); vec3 hit = p + dd * tm; bool back = tm == tt.z;
	vec3 paintc = mix(vec3(0.62, 0.56, 0.48), mix(vec3(0.42, 0.55, 0.55), vec3(0.66, 0.50, 0.38), step(0.5, r2)), step(0.4, r));
	vec3 room = back ? paintc : tm == tt.y ? (dd.y > 0.0 ? vec3(0.82) : vec3(0.26, 0.18, 0.13)) : paintc * 0.8;
	if (back) { float cup = box2(hit.xy, vec2(0.12 + 0.4 * r2, 0.0), vec2(0.38 + 0.4 * r2, 0.55), vec2(0.004)); room = mix(room, vec3(0.20, 0.12, 0.08), cup); float pic = box2(hit.xy, vec2(0.62 - 0.4 * r2, 0.56), vec2(0.80 - 0.4 * r2, 0.80), vec2(0.004)); room = mix(room, vec3(0.75 * r, 0.45, 0.6 * r2), pic); }
	if (dd.y > 0.0 && tm == tt.y && s != 0) room += vec3(1.6) * smoothstep(0.10, 0.05, length((hit.xz - vec2(0.5, 0.5)) * vec2(1.0, 0.8))) * night;
	room *= mix(1.0, 0.45, clamp(hit.z, 0.0, 1.0));
	float side = abs(q.x - 0.5); float edge = 0.5 - (r > 0.55 ? 0.20 : r > 0.25 ? 0.09 : 0.0); float cur = s == 0 ? 0.0 : smoothstep(edge - 0.01, edge + 0.01, side); vec3 cc = mix(mix(vec3(0.78, 0.70, 0.58), vec3(0.62, 0.30, 0.20), step(0.7, r2)), vec3(0.40, 0.52, 0.55), step(0.86, r2)) * (0.62 + 0.38 * sin(q.x * sz.x * 46.0 + r * 9.0));
	float blind = s == 0 ? step(1.0 - 0.75 * r2 * step(0.45, r), q.y) : 0.0; vec3 bl = vec3(0.62, 0.61, 0.58) * (0.72 + 0.28 * sin(pg.y * 95.0) * near);
	room = mix(room, cc, cur); room = mix(room, bl, blind);
	float lit = step(1.0 - (s == 0 ? 0.34 : 0.42), h21(id * 1.7 + seed * 31.0)) * step(0.5, UV.y / bay.y); lit = mix(lit, 0.24, far);
	vec3 warm = mix(vec3(1.0, 0.70, 0.38), vec3(0.80, 0.91, 1.0), s == 0 ? step(0.35, r) : step(0.80, r));
	// glass
	vec2 tilt = (vec2(h21(id + 3.1), h21(id + 8.7)) - 0.5) * 0.05 + (q - 0.5) * 0.03; float fres = pow(1.0 - clamp(d.z, 0.0, 1.0), 3.0);
	vec3 tintg = s == 0 ? mix(vec3(0.13, 0.22, 0.27), vec3(0.24, 0.27, 0.26), step(0.5, h21(vec2(seed, 1.0)))) : vec3(0.22, 0.27, 0.29);
	float refl = clamp((s == 0 ? 0.62 : 0.34) + fres * 0.6, 0.0, 0.95); vec3 gl = mix(room * 0.30, tintg, refl);
	float g = open * inside * (1.0 - fr) * (1.0 - grill);
	vec3 frame = s == 0 ? vec3(0.10, 0.11, 0.12) : h21(vec2(seed, 17.0)) > 0.5 ? vec3(0.80, 0.79, 0.76) : vec3(0.19, 0.11, 0.07);
	float shade = 1.0 - 0.55 * smoothstep(0.35, 0.0, b.y - pg.y) - 0.30 * smoothstep(0.16, 0.0, pg.x - a.x) - 0.2 * smoothstep(0.12, 0.0, b.x - pg.x);
	vec3 hole = mix(rev, mix(mix(gl, frame, fr), vec3(0.08), grill * (1.0 - fr)) * mix(shade, 0.8, far), inside);
	ALBEDO = mix(wall * (1.0 - ao * (1.0 - far)), hole, open) * mix(1.0, 0.72, wet * (1.0 - open) * 0.7);
	NORMAL_MAP = mix(mix(nm, vec3(0.5, 0.5, 1.0), open), vec3(0.5 + tilt, 1.0), g * (1.0 - far)); NORMAL_MAP_DEPTH = 0.8;
	METALLIC = g * refl; ROUGHNESS = mix(mix(0.88, 0.42, wet * 0.8), mix(0.07, 0.34, far), g); ROUGHNESS = mix(ROUGHNESS, 0.45, open * fr); SPECULAR = 0.5; AO = 1.0 - ao * 0.5; 
	EMISSION = room * warm * lit * g * night * (0.6 + 0.9 * r) * 1.7;
	EMISSION += col * night * 0.05 * (1.0 - smoothstep(0.0, 9.0, UV.y)) * vec3(1.0, 0.75, 0.45);
}
