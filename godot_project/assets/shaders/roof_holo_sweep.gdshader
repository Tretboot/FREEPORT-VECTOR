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

void vertex() {
	ship_uv = (VERTEX - hull_min) / max(hull_size, vec2(1.0));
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

	// Preserve crisp dark ink outlines (#0B1220) untouched!
	float ink_mask = 1.0 - smoothstep(0.08, 0.19, lum);
	// Detect electric cyan stripes & canopy glass (broad clean band so gold/crimson liveries never turn greenish!)
	float is_cyan = smoothstep(0.20, 0.45, hsv.y) * smoothstep(0.40, 0.48, hsv.x) * (1.0 - smoothstep(0.62, 0.72, hsv.x));
	// Detect deep steel-navy secondary armor frames
	float is_secondary = (1.0 - is_cyan) * (1.0 - ink_mask) * (1.0 - smoothstep(0.36, 0.56, lum));
	// Detect bright titanium-white primary armor plates
	float is_primary = (1.0 - is_cyan) * (1.0 - ink_mask) * smoothstep(0.46, 0.68, lum);

	vec3 recolored = tex.rgb;
	vec3 pri_mapped = hull_primary.rgb * clamp(lum / 0.84, 0.42, 1.15);
	vec3 sec_mapped = hull_secondary.rgb * clamp(lum / 0.32, 0.50, 1.30);
	vec3 stripe_mapped = mix(hull_stripe.rgb, canopy_tint.rgb, smoothstep(0.62, 0.88, lum)) * clamp(lum / 0.66, 0.75, 1.25);

	recolored = mix(recolored, pri_mapped, is_primary * livery_strength);
	recolored = mix(recolored, sec_mapped, is_secondary * livery_strength);
	// Full 1.0 replacement on accent stripes so cyan -> gold/crimson/magenta stays 100% pure!
	recolored = mix(recolored, stripe_mapped, is_cyan);

	float out_alpha = tex.a * COLOR.a;
	vec3 out_rgb = recolored * COLOR.rgb;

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
