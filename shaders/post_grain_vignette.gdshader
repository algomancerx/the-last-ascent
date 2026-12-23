shader_type canvas_item;
render_mode unshaded;

// Native-resolution Android gl_compatibility-safe vignette + subtle dithered 35mm film grain
uniform float grain_strength : hint_range(0.0, 0.08) = 0.018;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.40;
uniform float vignette_radius : hint_range(0.2, 1.2) = 0.74;
uniform vec3 vignette_color : source_color = vec3(0.04, 0.03, 0.07);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - 0.5;
	float dist = length(centered * vec2(1.0, 0.84));
	float vig = smoothstep(vignette_radius - 0.34, vignette_radius + 0.16, dist) * vignette_intensity;

	// Native pixel-resolution smooth film grain (no 640x360 blocking, no binary speckles)
	float t_step = floor(TIME * 24.0);
	float n1 = hash12(FRAGCOORD.xy + vec2(t_step * 17.3, t_step * 31.7));
	float n2 = hash12(FRAGCOORD.xy + vec2(t_step * 43.1 + 9.2, t_step * 11.9));
	float tri_noise = (n1 + n2) * 0.5; // Triangular PDF centers smoothly around 0.5
	float dither = (tri_noise - 0.5) * (1.5 / 255.0);

	// Subtle dark organic micro-grain modulated slightly stronger in shadows/edges
	float grain_alpha = abs(tri_noise - 0.5) * grain_strength * (0.65 + vig * 1.4);
	vec3 grain_tint = mix(vignette_color, vignette_color + vec3(0.14, 0.11, 0.09), step(0.5, tri_noise));
	float alpha = clamp(vig + dither + grain_alpha, 0.0, 0.86);
	vec3 col = mix(vignette_color, grain_tint, clamp(grain_alpha * 6.0, 0.0, 0.35));
	COLOR = vec4(col, alpha);
}
