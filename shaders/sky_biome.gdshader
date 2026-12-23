shader_type canvas_item;

uniform vec4 color_top : source_color = vec4(0.106, 0.078, 0.094, 1.0);
uniform vec4 color_mid : source_color = vec4(0.290, 0.149, 0.157, 1.0);
uniform vec4 color_horizon : source_color = vec4(0.608, 0.290, 0.231, 1.0);
uniform vec4 sun_color : source_color = vec4(0.98, 0.86, 0.62, 1.0);
uniform vec2 sun_pos = vec2(0.76, 0.62);
uniform float sun_radius = 0.09;
uniform float sun_strength = 0.35;
uniform float star_strength = 0.25;
uniform float dither_amount = 0.006;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	float y = UV.y;
	vec3 col;
	if (y < 0.52) {
		col = mix(color_top.rgb, color_mid.rgb, smoothstep(0.0, 0.52, y));
	} else {
		col = mix(color_mid.rgb, color_horizon.rgb, smoothstep(0.52, 0.96, y));
	}

	// Dynamic viewport aspect keeps sun circular on 20:9 phones and 4:3 tablets
	float aspect = clamp(SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.00001), 1.0, 2.8);
	float dist = length((UV - sun_pos) * vec2(aspect, 1.0));
	float core = smoothstep(sun_radius, sun_radius * 0.15, dist);
	float halo = smoothstep(sun_radius * 4.2, 0.0, dist);
	col += sun_color.rgb * (core * 0.85 + halo * 0.35) * sun_strength;

	// High-altitude stars (subtle twinkling dots in upper sky)
	if (star_strength > 0.01 && y < 0.58) {
		vec2 cell = floor(UV * vec2(180.0, 100.0));
		float rnd = hash(cell);
		if (rnd > 0.993) {
			float tw = 0.65 + 0.35 * sin(TIME * 2.1 + rnd * 90.0);
			float fade = smoothstep(0.58, 0.05, y);
			col += vec3(0.92, 0.95, 1.0) * tw * fade * star_strength;
		}
	}

	// Anti-banding dither for mobile 8-bit buffers
	float d = (hash(FRAGCOORD.xy) - 0.5) * dither_amount;
	COLOR = vec4(clamp(col + d, 0.0, 1.0), 1.0);
}
