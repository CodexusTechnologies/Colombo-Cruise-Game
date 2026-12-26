shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The small crown a drop throws up when it lands.
global uniform float night;
void vertex(){ mat4 b = mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); MODELVIEW_MATRIX = VIEW_MATRIX * b; COLOR.a = INSTANCE_CUSTOM.y; COLOR.r = INSTANCE_CUSTOM.x; }
void fragment(){
	float t = COLOR.a; vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y); float a = 0.0;
	for (int i = 0; i < 6; i++) { float f = float(i) / 5.0 * 2.0 - 1.0; float h = fract(sin(float(i) * 12.9 + COLOR.r * 78.0) * 437.5); vec2 c = vec2(f * (0.15 + 0.75 * t), (0.55 + 0.45 * h) * t * 3.0 * (1.0 - t)); a += smoothstep(0.085, 0.02, length((p - c) * vec2(1.0, 0.8))); }
	a += smoothstep(0.10, 0.0, abs(length(p * vec2(1.0, 3.2)) - t * 0.95)) * 0.5; ALBEDO = mix(vec3(0.80, 0.86, 0.90), vec3(0.45, 0.46, 0.52), night); ALPHA = clamp(a, 0.0, 1.0) * (1.0 - t) * 0.30;
}
