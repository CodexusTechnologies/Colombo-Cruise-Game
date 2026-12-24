shader_type spatial;
render_mode cull_disabled;
global uniform float wind; global uniform float wet;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable; uniform float reach = 40.0;
varying float up; varying float tone;
void vertex(){
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float n = texture(noise_t, w.xz * 0.013).r; up = UV.y; tone = n + (fract(sin(dot(floor(MODEL_MATRIX[3].xz * 9.0), vec2(12.9, 78.2))) * 4375.5) - 0.5) * 0.45;
	float d = distance(w.xz, CAMERA_POSITION_WORLD.xz); VERTEX *= (1.0 - smoothstep(reach * 0.62, reach * 0.98, d)); VERTEX.y *= 0.75 + 0.6 * n;
	float g = sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.22) + 0.5 * sin(TIME * 4.3 + w.x * 1.7); VERTEX.xz += (inverse(mat3(MODEL_MATRIX)) * vec3(0.8, 0.0, 0.5)).xz * g * 0.045 * UV.y * UV.y * (0.4 + wind);
}
void fragment(){
	vec3 base = mix(vec3(0.030, 0.062, 0.014), vec3(0.052, 0.085, 0.018), tone); vec3 tip = mix(vec3(0.115, 0.215, 0.040), vec3(0.24, 0.29, 0.075), clamp(tone, 0.0, 1.0));
	ALBEDO = mix(base, tip, up) * mix(1.0, 0.7, wet); ROUGHNESS = mix(0.75, 0.35, wet); SPECULAR = 0.25; BACKLIGHT = tip * 0.8 * up; if (!FRONT_FACING) NORMAL = -NORMAL;
}
