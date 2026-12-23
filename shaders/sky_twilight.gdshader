shader_type canvas_item;
render_mode unshaded;

uniform vec3 sky_zenith : source_color = vec3(0.071, 0.086, 0.180);
uniform vec3 sky_mid : source_color = vec3(0.169, 0.165, 0.322);
uniform vec3 sky_horizon : source_color = vec3(0.769, 0.427, 0.231);
uniform vec3 sky_gold : source_color = vec3(0.902, 0.643, 0.357);
uniform vec2 sun_pos = vec2(0.76, 0.72);
uniform float sun_radius : hint_range(0.05, 0.8) = 0.38;
uniform float dharma_warmth : hint_range(-1.0, 1.0) = 0.0;
uniform float progress_x : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float y = UV.y;
	vec3 col;
	if (y < 0.42) {
		col = mix(sky_zenith, sky_mid, smoothstep(0.0, 0.42, y));
	} else if (y < 0.74) {
		col = mix(sky_mid, sky_horizon, smoothstep(0.42, 0.74, y));
	} else {
		col = mix(sky_horizon, sky_gold, smoothstep(0.74, 1.0, y));
	}

	// Subtle twilight sun halo that gently warms or cools near the Eastern Gate
	vec2 aspect_diff = (UV - sun_pos) * vec2(1.77, 1.0);
	float d = length(aspect_diff);
	float halo = smoothstep(sun_radius, 0.0, d);
	vec3 warm_shift = mix(vec3(0.72, 0.56, 0.52), vec3(1.0, 0.82, 0.54), clamp(dharma_warmth * 0.5 + 0.5, 0.0, 1.0));
	col += warm_shift * halo * (0.28 + 0.22 * progress_x);

	// Subtle eastern mist lift as Yudhishthira nears Chapter 1 boundary
	float east_haze = smoothstep(0.55, 1.0, y) * progress_x * (0.24 + 0.12 * max(0.0, dharma_warmth));
	col = mix(col, warm_shift, clamp(east_haze, 0.0, 0.55));

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
