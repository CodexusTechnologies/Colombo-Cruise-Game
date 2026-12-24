shader_type canvas_item;
// Menu background: blurred city, deep blue tint and slow drifting light.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform float k = 1.0; uniform vec3 accent : source_color = vec3(0.13, 0.88, 1.0);
void fragment(){
	vec2 px = SCREEN_PIXEL_SIZE * 9.0; vec3 g = vec3(0.0); for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; g += textureLod(scr, SCREEN_UV + vec2(cos(a), sin(a)) * px, 3.5).rgb * 0.125; }
	vec2 u = UV; float t = TIME * 0.16; float l1 = exp(-pow(length((u - vec2(0.20 + 0.10 * sin(t), 0.12 + 0.06 * cos(t * 1.3))) * vec2(1.6, 1.0)) * 2.1, 2.0)); float l2 = exp(-pow(length((u - vec2(0.86 + 0.08 * cos(t * 0.8), 0.92 + 0.05 * sin(t))) * vec2(1.6, 1.0)) * 2.0, 2.0));
	vec3 c = mix(g * 0.30, vec3(0.010, 0.022, 0.065), 0.66) + accent * l1 * 0.11 + vec3(0.95, 0.35, 0.70) * l2 * 0.07; float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5); c += (n - 0.5) * 0.008; COLOR = vec4(mix(texture(scr, SCREEN_UV).rgb, c, k), 1.0);
}
