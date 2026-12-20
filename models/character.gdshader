shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_nearest, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform int part = 0; // 0..3 dyes, 4 solid accessories, 5 vertex-painted backpack
uniform bool custom_tint = false;
uniform float belt_offset = 0.0;
uniform vec4 belt_line : source_color = vec4(0.0);
uniform int bars = 0;
uniform bool retro = true;
uniform float sheen = 0.0;
uniform int cut = 0; // 1 ringer tee, 2 jersey, 3 leggings, 4 basketball shorts

varying float exposure;
varying float edge;
varying float glint;

// Low-poly Gouraud lighting. The orthographic camera looks down the -Z axis.
void vertex() {
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float key = dot(n, vec3(0.66, 0.51, 0.55));
	exposure = clamp(0.24 + 0.15 * n.y + 0.93 * key, 0.0, 1.0);
	edge = max(0.0, dot(n, vec3(-0.88, 0.42, -0.22)));
	glint = max(0.0, dot(n, vec3(0.38, 0.29, 0.88)));
}

vec3 dye_atlas(vec3 c, vec3 dye) {
	float lum = dot(c, vec3(0.28, 0.55, 0.17));
	if (part == 0) { c *= dye; }
	if (part == 1 && c.b > c.r * 1.2) { c = dye * clamp(lum * 15.0, 0.14, 2.2); }
	if (part == 2) { c = dye * clamp(lum * 52.0, 0.21, 2.3); }
	if (part == 3 && c.r > c.b * 1.25 && c.r > c.g && c.r > 0.10) {
		c *= dye / vec3(1.0, 0.58, 0.36);
	}
	return c;
}

vec3 classic_light(vec3 c, vec3 n) {
	float key = max(0.0, dot(n, vec3(0.727, 0.410, 0.560)));
	float fill = max(0.0, dot(n, vec3(-0.72, 0.37, -0.22)));
	float brightness = min((0.464 + 0.08 * n.y + 0.839 * key + 0.18 * fill) * 1.08, 1.14);
	vec3 tone = mix(vec3(0.75, 0.811, 1.279), vec3(1.12, 1.041, 0.99), clamp(brightness * 0.74, 0.0, 1.0));
	return c * brightness * tone;
}

// 4x4 ordered dithering locked to the character viewport. No time-based noise.
float bayer4(vec2 pixel) {
	ivec2 cell = ivec2(pixel) % 4;
	const int grid[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(grid[cell.x + 4 * cell.y]) + 0.5) / 16.0 - 0.5;
}

vec3 retro_light(vec3 c, float noise, float detail) {
	float grain = noise * detail * (part == 3 ? 0.59 : 0.94);
	float light_band = floor(exposure * 4.0 + 0.5 + grain * 0.86) / 4.0;
	float value = mix(exposure, light_band, 0.82);
	vec3 shade = vec3(0.28, 0.32, 0.57);
	vec3 light_color = mix(shade, vec3(1.33, 1.22, 1.12), value);
	float bounce = smoothstep(0.36, 0.90, edge);
	vec3 lit = c * light_color + bounce * (0.10 * c + vec3(0.016, 0.041, 0.095));
	if (part == 2) { lit += smoothstep(0.82, 0.96, glint) * vec3(0.010, 0.018, 0.035); }
	lit += sheen * smoothstep(0.88, 0.98, glint) * vec3(1.0, 0.9, 0.68);
	// Quantize display values, not linear light, to keep detail in dark hair.
	vec3 rgb = pow(clamp(lit, vec3(0.0), vec3(1.0)), vec3(1.0 / 2.2));
	return floor(rgb * 31.0 + 0.5 + grain) / 31.0;
}

// Garment UVs are bound to the rest pose so trim and print follow the rig.
vec3 sports_color(vec3 fabric, vec2 uv, vec3 dye) {
	vec3 base = pow(fabric, vec3(2.2));
	if (cut == 1) {
		if (custom_tint && fabric.r > 0.91) { base *= dye; }
		if (uv.y > 0.51 && uv.y < 0.62 && abs(uv.x) < 0.15) {
			base = uv.y > 0.55 ? vec3(0.025,0.075,0.21) : vec3(0.9,0.16,0.055);
		}
	}
	if (cut == 2) {
		if (custom_tint && fabric.b > 0.69 && fabric.r < 0.3) { base = dye; }
		if (abs(uv.x) > 0.108 && uv.y > 0.11 && uv.y < 0.78) {
			base = abs(uv.x) > 0.116 ? vec3(0.015,0.04,0.12) : vec3(1.0,0.63,0.13);
		}
		vec2 p = floor(vec2(uv.x * 58.0 + 3.5, (uv.y - 0.31) * 17.0));
		bool zero = p.x >= 0.0 && p.x < 3.0 && (p.x != 1.0 || p.y == 0.0 || p.y == 4.0);
		bool seven = (p.y == 4.0 && p.x >= 4.0 && p.x <= 6.0) || p.x == (p.y > 1.0 ? 6.0 : 5.0);
		if ((zero || seven) && p.y >= 0.0 && p.y < 5.0) { base = vec3(1.0,0.84,0.5); }
	}
	if (cut >= 3 && custom_tint && fabric.r < 0.3) { base = dye * (0.34 + fabric.b); }
	if (cut == 4 && abs(uv.x) > 0.13 && abs(uv.y) < 0.026) {
		base = abs(uv.y) < 0.016 ? vec3(0.82,0.09,0.07) : vec3(0.91,0.92,0.85);
	}
	return base;
}

void fragment() {
	vec3 c = texture(atlas, UV + vec2(0.0, belt_offset)).rgb;
	vec3 dye = tint.rgb;
	if (OUTPUT_IS_SRGB) {
		c = pow(c, vec3(2.2));
		dye = pow(dye, vec3(2.2));
	}
	if (custom_tint && part < 4) { c = dye_atlas(c, dye); }
	if (custom_tint && (part == 6 || part == 7)) {
		float lightness = dot(c, vec3(0.28, 0.55, 0.17));
		c = mix(c, dye * (0.23 + 0.92 * lightness), 0.80);
	}
	if (part == 9 || part == 10) {
		float down = UV2.x;
		float mid = part == 10 ? 0.123 : 0.155;
		c = dye;
		if (belt_line.a > 0.5 && abs(down - mid) < mid * 0.35) {
			c = OUTPUT_IS_SRGB ? pow(belt_line.rgb, vec3(2.2)) : belt_line.rgb;
		}
		if (part == 10 && down > 0.72 && down < 0.963 && UV2.y > 0.60) {
			float band = (0.949 - down) / 0.055;
			c = (band >= 0.0 && band < float(bars) && fract(band) < 0.58) ? vec3(1.0) : vec3(0.009);
		}
	}
	if (part == 4) { c = dye; }
	if (part == 5) { c = sports_color(COLOR.rgb, UV, dye); }

	if (retro) {
		// A fine pattern in the lobby, reduced contrast on small moving figures.
		float detail = smoothstep(200.0, 670.0, VIEWPORT_SIZE.y);
		float noise = bayer4(FRAGCOORD.xy / (VIEWPORT_SIZE.y > 600.0 ? 3.0 : 2.0));
		vec3 rgb = retro_light(c, noise, detail);
		ALBEDO = OUTPUT_IS_SRGB ? rgb : pow(rgb, vec3(2.2));
	} else {
		vec3 lit = classic_light(c, normalize(NORMAL));
		ALBEDO = OUTPUT_IS_SRGB ? pow(lit, vec3(1.0 / 2.2)) : lit;
	}
}
