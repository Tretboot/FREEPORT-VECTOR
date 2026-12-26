shader_type canvas_item;
// Clean Neo-Anime Cel-Shading Paperdoll Tint Shader!
// Preserves crisp dark ink outlines (#0B1220) and specular white glints while cleanly
// tinting neutral grayscale/silver cel-shaded hair or outfit layers to any target color.

uniform vec4 tint_color : source_color = vec4(0.220, 0.776, 1.0, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 1.0;
uniform float highlight_boost : hint_range(0.0, 0.5) = 0.18;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.02) {
		discard;
	}
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	// Keep dark ink lines dark navy-black so linework stays super crisp
	float ink_keep = 1.0 - smoothstep(0.06, 0.18, lum);

	// 3-band Neo-Anime cel luminance response (preserves rich dark/natural browns & blacks too!)
	vec3 shadow_col = tint_color.rgb * 0.48;
	vec3 mid_col = tint_color.rgb;
	vec3 hi_col = mix(tint_color.rgb, vec3(1.0), 0.24 + highlight_boost * 0.45);

	vec3 tinted;
	if (lum < 0.55) {
		tinted = mix(shadow_col, mid_col, clamp((lum - 0.16) / 0.39, 0.0, 1.0));
	} else {
		tinted = mix(mid_col, hi_col, clamp((lum - 0.55) / 0.40, 0.0, 1.0));
	}

	vec3 final_rgb = mix(tex.rgb, tinted, tint_strength * (1.0 - ink_keep));
	COLOR = vec4(final_rgb * COLOR.rgb, tex.a * COLOR.a);
}
