shader_type canvas_item;
// Studio-Grade Clean Neo-Anime Portrait Shader (v3):
// Supports semantic RGB Mask Textures (`mask_tex`: R=Hair, G=Skin, B=Outfit Trim)
// for 100% zero-bleed live hair color, skin tone & outfit accent recoloring while
// preserving original cel shading, specular highlights & #0B1220 dark ink linework!
// Includes smooth, zero-artifact continuous proportion sculpting.

uniform float face_width : hint_range(0.84, 1.18) = 1.0;
uniform float face_height : hint_range(0.88, 1.14) = 1.0;
uniform float shoulder_width : hint_range(0.85, 1.22) = 1.0;
uniform vec2 head_center_uv = vec2(0.50, 0.26);

uniform sampler2D mask_tex : filter_linear;
uniform bool use_mask = false;

uniform vec4 hair_target : source_color = vec4(0.220, 0.776, 1.0, 1.0);
uniform float hair_tint_strength : hint_range(0.0, 1.0) = 0.0;

uniform vec4 skin_target : source_color = vec4(0.957, 0.831, 0.737, 1.0);
uniform float skin_tint_strength : hint_range(0.0, 1.0) = 0.0;

uniform vec4 outfit_trim_target : source_color = vec4(0.133, 0.890, 1.0, 1.0);
uniform float trim_tint_strength : hint_range(0.0, 1.0) = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	// Ultra-smooth monotonic proportion morphing (wide blend band 0.32..0.60 prevents ANY double-image!)
	float body_blend = smoothstep(0.32, 0.60, UV.y);
	float cur_w = mix(face_width, shoulder_width, body_blend);
	float cur_h = mix(face_height, 1.0, smoothstep(0.34, 0.60, UV.y));

	vec2 m_uv = UV;
	m_uv.x = head_center_uv.x + (UV.x - head_center_uv.x) / max(cur_w, 0.65);
	m_uv.y = head_center_uv.y + (UV.y - head_center_uv.y) / max(cur_h, 0.70);

	if (m_uv.x <= 0.002 || m_uv.x >= 0.998 || m_uv.y <= 0.002 || m_uv.y >= 0.998) {
		discard;
	}

	vec4 tex = texture(TEXTURE, m_uv);
	if (tex.a < 0.04) {
		discard;
	}

	vec3 rgb = tex.rgb;
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	float ink_keep = 1.0 - smoothstep(0.07, 0.18, lum);

	if (use_mask) {
		vec3 m = texture(mask_tex, m_uv).rgb;
		float hair_m = m.r * (1.0 - ink_keep);
		float skin_m = m.g * (1.0 - ink_keep);
		float trim_m = m.b * (1.0 - ink_keep);

		if (hair_tint_strength > 0.01 && hair_m > 0.01) {
			// Normalize shading luminance dynamically around mid-tone so BOTH dark brown
			// and bright sky-blue hair recolor richly into silver, copper, gold, or obsidian!
			float shade = clamp(pow(max(lum, 0.05) / 0.46, 0.62), 0.34, 1.38);
			vec3 hair_mapped = hair_target.rgb * shade;
			// Preserve crisp anime hair specular sheen on brightest strands
			float spec = smoothstep(0.68, 0.92, lum) * 0.24;
			hair_mapped = clamp(hair_mapped + vec3(spec), 0.0, 1.0);
			rgb = mix(rgb, hair_mapped, hair_m * hair_tint_strength);
		}

		if (skin_tint_strength > 0.01 && skin_m > 0.01) {
			float s_shade = clamp(lum / 0.76, 0.42, 1.18);
			vec3 skin_mapped = skin_target.rgb * s_shade;
			rgb = mix(rgb, skin_mapped, skin_m * skin_tint_strength);
		}

		if (trim_tint_strength > 0.01 && trim_m > 0.01) {
			vec3 trim_mapped = outfit_trim_target.rgb * clamp(lum / 0.66, 0.70, 1.30);
			rgb = mix(rgb, trim_mapped, trim_m * trim_tint_strength);
		}
	} else {
		vec3 hsv = rgb2hsv(rgb);
		if (skin_tint_strength > 0.01) {
			float is_warm_hue = (1.0 - smoothstep(0.09, 0.14, hsv.x)) + smoothstep(0.93, 0.98, hsv.x);
			float is_skin = clamp(is_warm_hue, 0.0, 1.0) * smoothstep(0.11, 0.22, hsv.y) * smoothstep(0.34, 0.52, hsv.z) * (1.0 - ink_keep);
			vec3 remapped = skin_target.rgb * clamp(lum / 0.78, 0.44, 1.16);
			rgb = mix(rgb, remapped, is_skin * skin_tint_strength);
		}
		if (trim_tint_strength > 0.01) {
			float is_cyan = smoothstep(0.32, 0.55, hsv.y) * smoothstep(0.42, 0.50, hsv.x) * (1.0 - smoothstep(0.60, 0.70, hsv.x)) * (1.0 - ink_keep);
			float outside_eyes = smoothstep(0.30, 0.38, m_uv.y);
			vec3 trim_mapped = outfit_trim_target.rgb * clamp(lum / 0.68, 0.65, 1.25);
			rgb = mix(rgb, trim_mapped, is_cyan * outside_eyes * trim_tint_strength);
		}
	}

	COLOR = vec4(rgb * COLOR.rgb, tex.a * COLOR.a);
}
