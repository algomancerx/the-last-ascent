shader_type canvas_item;

uniform float shimmer_strength = 0.035;
uniform float reveal_state = 0.0; // 0 = neutral shimmer, 1 = solid verified, -1 = illusion dissolve
uniform vec4 tint_solid : source_color = vec4(0.85, 0.90, 1.0, 0.96);
uniform vec4 tint_illusion : source_color = vec4(0.76, 0.52, 0.48, 0.22);

void fragment() {
	vec2 uv = UV;
	float settle = 1.0 - clamp(abs(reveal_state), 0.0, 1.0) * 0.85;
	float wave_y = sin(uv.x * 18.0 + TIME * 4.4) * shimmer_strength * settle
		+ sin(uv.x * 33.0 - TIME * 2.9) * (shimmer_strength * 0.45) * settle;
	float y_dist = uv.y + wave_y;

	// Soft SDF silhouette top & bottom shimmer edge (works on untextured ColorRects/Polygon2Ds)
	float edge_mask = smoothstep(0.0, 0.14, y_dist) * smoothstep(1.0, 0.82, y_dist);
	float side_fade = smoothstep(0.0, 0.06, uv.x) * smoothstep(1.0, 0.94, uv.x);
	float ribs = 0.5 + 0.5 * sin((uv.x * 26.0 + uv.y * 5.0) - TIME * 3.4);
	float top_rim = smoothstep(0.24, 0.06, y_dist) * (0.45 + 0.55 * ribs);

	vec4 base = COLOR;
	base.rgb += vec3(0.24, 0.30, 0.42) * top_rim * (0.45 + 0.45 * settle);
	base.a *= edge_mask * side_fade;

	if (reveal_state > 0.1) {
		base.rgb = mix(base.rgb, tint_solid.rgb, reveal_state * 0.50);
		base.a = clamp(base.a * mix(1.0, 1.15, reveal_state), 0.0, 0.98);
	} else if (reveal_state < -0.1) {
		float d = -reveal_state;
		float breakup = smoothstep(0.25, 0.85, ribs);
		base.rgb = mix(base.rgb, tint_illusion.rgb, d * 0.85);
		base.a *= mix(1.0, 0.16 * breakup, d);
	} else {
		float flicker = 0.80 + 0.20 * sin(TIME * 3.8 + uv.x * 14.0);
		base.a *= flicker;
	}
	COLOR = base;
}
