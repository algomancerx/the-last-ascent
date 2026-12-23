shader_type canvas_item;

uniform vec4 rim_color : source_color = vec4(0.92, 0.68, 0.44, 0.42);
uniform vec4 haze_color : source_color = vec4(0.14, 0.12, 0.18, 1.0);
uniform float haze_amount : hint_range(0.0, 0.45) = 0.08;
uniform float rim_strength : hint_range(0.0, 1.2) = 0.48;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.02) {
		discard;
	}

	// Sample slightly upward to detect top/sky-facing silhouette rim
	float up_a = texture(TEXTURE, UV + vec2(0.0, -TEXTURE_PIXEL_SIZE.y * 2.5)).a;
	float side_a = texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x * 2.0, 0.0)).a;
	float edge = clamp((tex.a - up_a) * 1.15 + (tex.a - side_a) * 0.45, 0.0, 1.0);

	// Blend subtle biome atmospheric haze into the dark silhouette body
	vec3 col = mix(tex.rgb, haze_color.rgb, haze_amount);
	// Add biome sky-tinted rim highlight along upper/leading silhouette contour
	col += rim_color.rgb * edge * rim_color.a * rim_strength;

	COLOR = vec4(col, tex.a) * COLOR;
}
