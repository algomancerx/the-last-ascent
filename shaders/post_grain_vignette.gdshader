shader_type canvas_item;
render_mode unshaded;

// Single-pass Android gl_compatibility-safe vignette + 35mm film grain (zero hint_screen_texture fetch)
uniform float grain_strength : hint_range(0.0, 0.12) = 0.028;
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
	float n = hash12(floor(uv * vec2(640.0, 360.0)) + vec2(fract(TIME * 16.0) * 113.0));
	float grain = (n - 0.5) * grain_strength;
	vec3 col = mix(vignette_color, vec3(step(0.0, grain)), clamp(abs(grain) * 10.0, 0.0, 0.45));
	float alpha = clamp(vig + abs(grain), 0.0, 0.88);
	COLOR = vec4(col, alpha);
}
