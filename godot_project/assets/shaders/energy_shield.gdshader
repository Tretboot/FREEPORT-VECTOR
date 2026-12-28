shader_type canvas_item;
// Dynamic Sci-Fi Energy Shield Impact Ripple & Hex-Grid Fresnel Shader (v0.1.2)
// Flashes & ripples outward from the exact laser impact angle when struck!

uniform vec4 shield_color : source_color = vec4(0.13, 0.89, 1.0, 1.0);
uniform float shield_ratio = 1.0;     // 0..1 remaining shield strength
uniform float hit_flash = 0.0;        // 1.0 on impact -> decays to 0.0
uniform float hit_angle = 0.0;        // impact angle around ship in radians

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	// Elliptical hull rim falloff
	float rim = smoothstep(0.62, 0.94, r) * smoothstep(1.02, 0.92, r);
	float inner = smoothstep(0.96, 0.35, r) * 0.16;

	// Subtle hexagonal / diagonal energy lattice pattern
	float grid_a = abs(sin((p.x * 16.0 + p.y * 9.0) + TIME * 1.6));
	float grid_b = abs(sin((p.x * 16.0 - p.y * 9.0) - TIME * 1.3));
	float hex = smoothstep(0.86, 0.99, max(grid_a, grid_b));

	// Impact directional ripple wave radiating from hit_angle!
	float d_ang = abs(atan(sin(ang - hit_angle), cos(ang - hit_angle)));
	float dir_mask = exp(-d_ang * 2.2);
	float wave = sin(r * 22.0 - (1.0 - hit_flash) * 18.0) * 0.5 + 0.5;
	float impact = hit_flash * dir_mask * (0.55 + 0.45 * wave) * smoothstep(1.0, 0.2, r);

	float vis_base = clamp(shield_ratio, 0.0, 1.0);
	float alpha = (rim * 0.32 * vis_base + inner * vis_base * (0.25 + 0.6 * hex) + impact * 0.85) * step(r, 1.0);
	vec3 col = mix(shield_color.rgb, vec3(0.95, 1.0, 1.0), clamp(impact * 0.85 + hex * 0.25, 0.0, 1.0));
	COLOR = vec4(col, clamp(alpha, 0.0, 0.92));
}
