shader_type canvas_item;
// Clean Neo-Anime Live Facial & Body Morphing + Skin Tone & Outfit Accent Shader!
// Allows players to smoothly sculpt Face Width (narrow <-> broad), Face Length,
// Shoulder/Body Width, Skin Tone (8 natural/alien/synth tones), and Outfit Trim LIVE!

uniform float face_width : hint_range(0.80, 1.22) = 1.0;
uniform float face_height : hint_range(0.86, 1.15) = 1.0;
uniform float shoulder_width : hint_range(0.84, 1.22) = 1.0;
uniform vec2 head_center_uv = vec2(0.50, 0.24);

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
	// 1. Smooth Facial & Shoulder Proportion Morphing (head zone smoothly blends into torso zone!)
	float body_blend = smoothstep(0.33, 0.44, UV.y);
	float cur_w = mix(face_width, shoulder_width, body_blend);
	float cur_h = mix(face_height, 1.0, body_blend);

	vec2 m_uv = UV;
	m_uv.x = head_center_uv.x + (UV.x - head_center_uv.x) / max(cur_w, 0.5);
	m_uv.y = head_center_uv.y + (UV.y - head_center_uv.y) / max(cur_h, 0.5);

	if (m_uv.x < 0.0 || m_uv.x > 1.0 || m_uv.y < 0.0 || m_uv.y > 1.0) {
		discard;
	}

	vec4 tex = texture(TEXTURE, m_uv);
	if (tex.a < 0.02) {
		discard;
	}

	vec3 rgb = tex.rgb;
	vec3 hsv = rgb2hsv(rgb);
	float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
	float ink_keep = 1.0 - smoothstep(0.07, 0.19, lum);

	// 2. Live Skin-Tone Remapping (detects warm peach/tan skin hues cleanly without touching cool steel jackets!)
	if (skin_tint_strength > 0.01) {
		float is_warm_hue = (1.0 - smoothstep(0.09, 0.15, hsv.x)) + smoothstep(0.92, 0.98, hsv.x);
		float is_skin = clamp(is_warm_hue, 0.0, 1.0) * smoothstep(0.10, 0.22, hsv.y) * smoothstep(0.32, 0.50, hsv.z) * (1.0 - ink_keep);
		// Preserve 3-tone anime shading while shifting base tone cleanly to chosen skin_target!
		vec3 remapped = skin_target.rgb * clamp(lum / 0.78, 0.42, 1.18);
		rgb = mix(rgb, remapped, is_skin * skin_tint_strength);
	}

	// 3. Live Outfit Accent Trim Recoloring (cyan collar/shoulder glows -> chosen outfit trim!)
	if (trim_tint_strength > 0.01) {
		float is_cyan = smoothstep(0.32, 0.55, hsv.y) * smoothstep(0.42, 0.50, hsv.x) * (1.0 - smoothstep(0.60, 0.70, hsv.x)) * (1.0 - ink_keep);
		// Keep eyes untouched (head_center_uv.y +/- 0.06) so jacket trim recolors cleanly without changing eye color!
		float outside_eyes = smoothstep(0.28, 0.36, m_uv.y);
		vec3 trim_mapped = outfit_trim_target.rgb * clamp(lum / 0.68, 0.65, 1.25);
		rgb = mix(rgb, trim_mapped, is_cyan * outside_eyes * trim_tint_strength);
	}

	COLOR = vec4(rgb * COLOR.rgb, tex.a * COLOR.a);
}
