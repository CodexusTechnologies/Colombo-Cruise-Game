shader_type canvas_item;
// Frosted glass for panels. The style box supplies shape, tint and rim.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable; uniform float blur = 3.2; uniform float keep = 0.34;
void fragment(){
	vec3 g = vec3(0.0); vec2 px = SCREEN_PIXEL_SIZE * 5.0; for (int i = 0; i < 4; i++) { vec2 o = vec2(i < 2 ? -1.0 : 1.0, (i % 2) == 0 ? -1.0 : 1.0); g += textureLod(scr, SCREEN_UV + o * px, blur).rgb * 0.25; }
	vec4 c = COLOR; float k = smoothstep(0.45, 0.8, c.a); vec3 m = mix(c.rgb, g * 0.55 + c.rgb, keep); COLOR = vec4(mix(c.rgb, m, k), mix(c.a, min(1.0, c.a * 1.12), k));
}
