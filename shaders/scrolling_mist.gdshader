shader_type canvas_item;
render_mode unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 fog_color : source_color = vec4(0.86, 0.62, 0.40, 0.18);
uniform vec2 speed_a = vec2(0.012, 0.0);
uniform vec2 speed_b = vec2(-0.006, 0.002);
uniform float density : hint_range(0.0, 1.5) = 1.0;

void fragment() {
	float n1 = texture(noise_tex, UV * vec2(2.0, 1.0) + speed_a * TIME).r;
	float n2 = texture(noise_tex, UV * vec2(3.4, 1.6) + speed_b * TIME).r;
	float mask = smoothstep(0.28, 0.86, (n1 + n2) * 0.5);
	float v_fade = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.65, UV.y);
	COLOR = vec4(fog_color.rgb, clamp(fog_color.a * mask * v_fade * density, 0.0, 0.85));
}
