shader_type canvas_item;
// Cinematic Domain-Warped Volumetric Sci-Fi Nebula Cloud Shader (v0.1.2)
// Produces rich swirling plasma filaments, dark cosmic dust lanes, backlit starlight edges,
// and gently drifting ionized gas with zero hard circle edges!
// (Godot 4.7 safe: no early `return` statements in fragment().)

uniform vec4 nebula_color : source_color = vec4(0.13, 0.89, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.65, 0.96, 1.0, 1.0);
uniform vec4 dust_color : source_color = vec4(0.03, 0.05, 0.11, 1.0);
uniform float seed_offset = 0.0;
uniform float density = 0.88;
uniform float flow_speed = 0.045;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += amp * noise2d(p);
		p = rot * p * 2.05 + vec2(1.7, 9.2);
		amp *= 0.50;
	}
	return v;
}

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float dist = length(centered);
	float radial = smoothstep(1.0, 0.12, dist);

	float t = TIME * flow_speed;
	vec2 p = centered * 2.4 + vec2(seed_offset * 3.1, seed_offset * 1.7);

	// 2-stage domain warp creates realistic wispy sci-fi nebula tendrils & filaments!
	vec2 q = vec2(
		fbm(p + vec2(t * 0.8, -t * 0.4)),
		fbm(p + vec2(-t * 0.5 + 5.2, t * 0.7 + 1.3))
	);
	float f = fbm(p + 2.35 * q + vec2(t * 0.35, -t * 0.25));
	float ridge = 1.0 - abs(f * 2.0 - 1.0);
	ridge = pow(clamp(ridge, 0.0, 1.0), 2.2);

	// Dark cosmic dust lanes slicing across bright glowing ridges
	float dust = smoothstep(0.42, 0.72, fbm(p * 1.65 - q * 1.4));
	float cloud = clamp(f * 0.78 + ridge * 0.58, 0.0, 1.0) * radial;

	vec3 col = mix(nebula_color.rgb * 0.58, core_color.rgb, clamp(ridge * 0.85 + smoothstep(0.55, 0.92, cloud) * 0.45, 0.0, 1.0));
	col = mix(col, dust_color.rgb, dust * 0.52 * radial);

	// Subtle ionized shimmer specks inside filaments
	float spark = pow(noise2d(p * 14.0 + vec2(t * 3.0, -t * 2.0)), 10.0) * ridge * radial;
	col += core_color.rgb * spark * 1.8;

	float alpha = smoothstep(0.10, 0.72, cloud) * radial * density * 0.68;
	COLOR = vec4(col, clamp(alpha, 0.0, 0.78));
}
