shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// One falling drop, stretched by motion. Bright at its head, brighter against lamps.
global uniform float night;
void vertex(){
	vec3 vel = normalize(vec3(0.09, -1.0, 0.03)); vec3 o = MODEL_MATRIX[3].xyz; vec3 to = normalize(CAMERA_POSITION_WORLD - o); vec3 r = normalize(cross(vel, to)); float d = distance(CAMERA_POSITION_WORLD, o);
	float th = max(0.0042, d * 0.00075); vec3 w = o + r * VERTEX.x * th * 2.0 - vel * VERTEX.y * (0.70 + 0.40 * INSTANCE_CUSTOM.x); VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	COLOR.a = smoothstep(0.5, 2.0, d) * smoothstep(24.0, 12.0, d) * (0.0042 / th * 0.7 + 0.3);
}
void fragment(){ float x = abs(UV.x - 0.5) * 2.0; float a = (1.0 - x * x) * smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.95, UV.y); ALBEDO = mix(vec3(0.70, 0.77, 0.84), vec3(0.42, 0.44, 0.50), night); ALPHA = a * COLOR.a * 0.62; }
