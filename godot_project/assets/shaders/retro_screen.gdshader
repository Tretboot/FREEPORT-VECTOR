shader_type canvas_item;

// ============================================================================
// FREEPORT VECTOR — globales 80er/90er-Retro-BildFX (Autoload: RetroFx).
// Samplet den Live-Screen (hint_screen_texture) & rendert ihn mit optionaler
// Downscaling-/Pixel-Grid-Quantisierung, Scanlines, Farbtiefe-Quantisierung +
// geordnetem Bayer-4x4-Dithering, chromatischem Versatz, CRT-Ballungskrümmer
// & Vignette. Gesteuert über GameState.gfx_config (F1 -> GRAFIK & RETRO-FX).
// Preset "clean" = Layer ausgeblendet = null Overhead, null Bildänderung.
// ============================================================================

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 screen_res = vec2(1920.0, 1080.0);
uniform float pixel_size = 1.0;         // 1.0 = aus; N > 1 = Downscale auf 1/N-Auflösung
uniform float scanline_strength = 0.0;  // 0..1
uniform float scanline_period = 3.0;    // Pixel-Zyklen pro Scanline-Muster (im Grid-Space)
uniform float quantize_steps = 0.0;     // 0 = aus; N = Stufen pro Kanal (5..10 = Retro)
uniform float dither_strength = 0.0;    // 0..1 geordnetes (Bayer 4x4) Dithering
uniform float vignette_strength = 0.0;  // 0..1
uniform float aberration_px = 0.0;      // chromatischer Versatz in Quellpixeln
uniform float curvature = 0.0;          // Ballungskrümmung 0..~0.08

// Bayer-4x4-Matrix (0..15) als Ternary-Kette — dynamisches Array-Indexing
// ist in manchen Godot-4-Shading-Pfaden unzuverlässig, das ist es nicht.
float bayer4x4(vec2 ip) {
	ivec2 p = ivec2(int(mod(ip.x, 4.0)), int(mod(ip.y, 4.0)));
	int x = p.x;
	int y = p.y;
	int v = 0;
	if (y == 0)      v = x == 0 ? 0  : (x == 1 ? 8  : (x == 2 ? 2  : 10));
	else if (y == 1) v = x == 0 ? 12 : (x == 1 ? 4  : (x == 2 ? 14 : 6));
	else if (y == 2) v = x == 0 ? 3  : (x == 1 ? 11 : (x == 2 ? 1  : 9));
	else             v = x == 0 ? 15 : (x == 1 ? 7  : (x == 2 ? 13 : 5));
	return float(v) / 16.0;
}

void fragment() {
	vec2 uv = SCREEN_UV;

	// 1) CRT-Ballung (subtile Röhrenkwölbung) — außerhalb => schwarz.
	// (Hinweis: 'return' ist im fragment-Processor unzulässig → oob-Maske am Ende.)
	float oob = 0.0;
	if (curvature > 0.0005) {
		vec2 c = uv * 2.0 - 1.0;
		float r2 = dot(c, c);
		vec2 cuv = uv + c * r2 * curvature;
		oob = float(cuv.x < 0.0 || cuv.x > 1.0 || cuv.y < 0.0 || cuv.y > 1.0);
		uv = cuv;
	}

	// 2) Pixel-Grid: Downscale-Quantisierung der Sample-UVs auf Zellmitten.
	float px = max(pixel_size, 1.0);
	vec2 grid_pos = uv * screen_res / px;
	vec2 base_uv = uv;
	if (px > 1.0) {
		base_uv = (floor(grid_pos) * px + px * 0.5) / screen_res;
	}

	// 3) Sampling (+ optional chromatischer Versatz in R/B).
	vec3 col3;
	if (aberration_px > 0.01) {
		vec2 off = vec2(aberration_px, 0.0) / screen_res;
		col3.r = texture(screen_tex, base_uv + off).r;
		col3.g = texture(screen_tex, base_uv).g;
		col3.b = texture(screen_tex, base_uv - off).b;
	} else {
		col3 = texture(screen_tex, base_uv).rgb;
	}
	vec4 color = vec4(col3, 1.0);

	// 4) Scanlines (im Grid-Space, damit sie zum Pixel-Look passen).
	if (scanline_strength > 0.001) {
		float row = grid_pos.y;
		float wave = 0.5 + 0.5 * sin(row * 6.28318530718 / max(scanline_period, 1.0));
		color.rgb *= mix(1.0, 0.45 + 0.55 * wave, scanline_strength);
	}

	// 5) Farbtiefe-Quantisierung + geordnetes Dithering (Amiga/DOS-Look).
	if (quantize_steps > 0.5) {
		float steps = quantize_steps;
		vec2 dpos = grid_pos;
		vec3 dth = vec3(
			bayer4x4(dpos),
			bayer4x4(dpos + vec2(2.0, 1.0)),
			bayer4x4(dpos + vec2(1.0, 2.0))
		) - vec3(0.5);
		color.rgb = floor((color.rgb + dth * dither_strength) * steps + 0.5) / steps;
	}

	// 6) Vignette.
	if (vignette_strength > 0.001) {
		vec2 vc = uv - 0.5;
		float vig = 1.0 - vignette_strength * dot(vc, vc) * 2.4;
		color.rgb *= clamp(vig, 0.0, 1.0);
	}

	// 7) Außerhalb der Ballung => schwarz (Clamp-Ränder maskieren).
	COLOR = vec4(color.rgb * (1.0 - oob), 1.0);
}