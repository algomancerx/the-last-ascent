shader_type canvas_item;

uniform vec4 surface_color : source_color = vec4(0.36, 0.13, 0.12, 0.78);
uniform vec4 deep_color : source_color = vec4(0.10, 0.04, 0.04, 0.96);
uniform vec4 crest_color : source_color = vec4(0.72, 0.35, 0.27, 0.88);
uniform float wave_amp = 0.018;
uniform float wave_freq = 16.0;
uniform float wave_speed = 1.8;

void fragment() {
	float ph1 = UV.x * wave_freq + TIME * wave_speed;
	float ph2 = UV.x * wave_freq * 2.3 - TIME * wave_speed * 1.4;
	float wave = sin(ph1) * wave_amp + sin(ph2) * (wave_amp * 0.45);
	float slope = cos(ph1) + cos(ph2) * 0.6;
	float y = UV.y + wave;
	if (y < 0.0) {
		discard;
	}
	vec3 col = mix(surface_color.rgb, deep_color.rgb, smoothstep(0.0, 0.82, y));

	// Crisp shoreline foam rim + animated specular water glints
	float crest = smoothstep(0.055, 0.0, y);
	col = mix(col, crest_color.rgb, crest * 0.88);

	float ripple = sin(UV.x * 140.0 + TIME * 2.4 + y * 24.0) * sin(UV.x * 65.0 - TIME * 1.7);
	float glint = smoothstep(0.55, 0.96, ripple * 0.5 + 0.5 + slope * 0.22) * smoothstep(0.55, 0.02, y);
	col += crest_color.rgb * glint * 0.34;

	float alpha = mix(surface_color.a, deep_color.a, smoothstep(0.0, 0.7, y));
	COLOR = vec4(clamp(col, 0.0, 1.0), alpha);
}
