shader_type canvas_item;
// Clean Neo-Anime Live Ship Livery + Unified Ship-Wide Cyan Holographic Roof-Sweep Shader!
// Uses local VERTEX coordinates so a single glowing cyan scanline sweeps cleanly across
// all modular exterior hull armor tiles from bow (+X) to stern (-X), matching Style A!

uniform vec4 hull_primary : source_color = vec4(0.863, 0.902, 0.941, 1.0);
uniform vec4 hull_secondary : source_color = vec4(0.122, 0.231, 0.427, 1.0);
uniform vec4 hull_stripe : source_color = vec4(0.133, 0.890, 1.0, 1.0);
uniform vec4 canopy_tint : source_color = vec4(0.133, 0.890, 1.0, 1.0);
uniform float livery_strength : hint_range(0.0, 1.0) = 0.88;

uniform vec2 hull_min = vec2(-360.0, -240.0);
uniform vec2 hull_size = vec2(720.0, 480.0);
uniform float roof_progress : hint_range(0.0, 1.0) = 1.0;
uniform float sweep_width : hint_range(0.01, 0.20) = 0.055;
uniform float holo_time = 0.0;
uniform bool enable_sweep = true;

varying vec2 ship_uv;
varying vec4 v_modulate;

void vertex() {
	ship_uv = (VERTEX - hull_min) / max(hull_size, vec2(1.0));
	v_modulate = COLOR;
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.02) {
		discard;
	}

	vec3 hsv = rgb2hsv(tex.rgb);
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));

	// Preserve crisp dark ink outlines (#0B1220) and port/stbd red-green nav beacons untouched!
	float ink_mask = 1.0 - smoothstep(0.08, 0.17, lum);
	float is_nav = smoothstep(0.45, 0.75, hsv.y) * (step(hsv.x, 0.10) + step(0.88, hsv.x) + step(0.28, hsv.x) * step(hsv.x, 0.40));
	// Detect ONLY pure bright emissive cyan stripes & canopy glass (zero overlap with dark steel-navy hull V~0.38!)
	float is_cyan = smoothstep(0.20, 0.36, hsv.y) * smoothstep(0.68, 0.82, hsv.z) * smoothstep(0.44, 0.48, hsv.x) * (1.0 - smoothstep(0.555, 0.585, hsv.x));
	// Detect deep steel-navy secondary armor frames
	float is_secondary = (1.0 - is_cyan) * (1.0 - is_nav) * (1.0 - ink_mask) * (1.0 - smoothstep(0.36, 0.52, lum));
	// Detect bright titanium-white primary armor plates
	float is_primary = (1.0 - is_cyan) * (1.0 - is_nav) * (1.0 - ink_mask) * smoothstep(0.46, 0.62, lum);

	vec3 recolored = tex.rgb;
	vec3 pri_mapped = hull_primary.rgb * clamp(lum / 0.74, 0.52, 1.18);
	vec3 sec_mapped = hull_secondary.rgb * clamp(lum / 0.30, 0.55, 1.35);
	vec3 stripe_mapped = mix(hull_stripe.rgb, canopy_tint.rgb, smoothstep(0.65, 0.90, lum)) * clamp(lum / 0.64, 0.85, 1.35);

	recolored = mix(recolored, pri_mapped, is_primary * livery_strength);
	recolored = mix(recolored, sec_mapped, is_secondary * livery_strength);
	recolored = mix(recolored, stripe_mapped, is_cyan);

	float out_alpha = tex.a * v_modulate.a;
	vec3 out_rgb = recolored * v_modulate.rgb;

	if (enable_sweep) {
		// Sweep cleanly from bow (ship_uv.x = 1.0) to stern (ship_uv.x = 0.0) just like Style A!
		float cutoff = mix(1.0 + sweep_width * 2.0, -sweep_width * 2.0, roof_progress);
		float coord = ship_uv.x + (ship_uv.y - 0.5) * 0.16;
		float mask = smoothstep(cutoff - sweep_width * 0.45, cutoff + sweep_width * 0.45, coord);

		float active_trans = step(0.015, roof_progress) * step(roof_progress, 0.985);
		float edge_dist = abs(coord - cutoff);
		float beam = (1.0 - smoothstep(0.0, sweep_width * 0.95, edge_dist)) * active_trans;
		float scanline = 0.84 + 0.16 * sin(ship_uv.y * 240.0 + holo_time * 14.0);

		out_rgb = mix(out_rgb, vec3(0.18, 0.92, 1.0) * 1.4 * scanline, beam * 0.95);
		out_alpha *= clamp(mask + beam * 0.72, 0.0, 1.0);
	}

	COLOR = vec4(out_rgb, out_alpha);
}
