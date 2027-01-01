shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The road in flat tones. UV is in metres: across the road from its centre, and along it
// from the finish line. UV2.x is half the road width, UV2.y the surface:
// 0 asphalt with clean painted lines, 1 packed dirt of the quarry, 2 the deck of the viaduct,
// -1 the paving stones of the village.

uniform vec3 asphalt : source_color = vec3(0.355, 0.35, 0.345);
uniform vec3 paint : source_color = vec3(0.78, 0.76, 0.71);
uniform vec3 dirt : source_color = vec3(0.475, 0.43, 0.36);
uniform vec3 rut : source_color = vec3(0.385, 0.34, 0.28);
uniform vec3 gravel : source_color = vec3(0.43, 0.395, 0.335);
uniform vec3 stone : source_color = vec3(0.51, 0.482, 0.431);
uniform vec3 joint : source_color = vec3(0.365, 0.341, 0.306);
uniform vec3 concrete : source_color = vec3(0.46, 0.45, 0.425);
uniform vec4 sand : source_color = vec4(0.0); // Blown over the edges of the asphalt; alpha says how much, and how worn the paint is.

// A zigzag between -1 and 1: broken edges without a texture.
float zigzag(float x) {
	return abs(fract(x) - 0.5) * 4.0 - 1.0;
}

float random(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.99, 78.23))) * 437.58);
}

// Rows of stones across the road, each row and stone a little different.
vec3 paving(vec2 at, float half_width) {
	float row = floor(at.y / 1.15);
	float x = at.x / 1.45 + random(vec2(row, 3.0)) * 7.0;
	x += 0.16 * sin(x * 2.4 + row); // Uneven widths.
	vec2 inside = abs(vec2(fract(x), fract(at.y / 1.15)) - 0.5) * vec2(1.45, 1.15); // From the middle of the stone.
	vec2 gap = vec2(0.725, 0.575) - inside;
	float width = fwidth(at.y) + 0.001;
	float shade = 1.0 - 0.17 * random(vec2(floor(x), row));
	if (abs(at.x) > half_width - 0.9) { // A gutter of long stones along both sides.
		gap = vec2(half_width - 0.1 - abs(at.x), 0.0);
		gap.x = min(gap.x, abs(at.x) - half_width + 0.9);
		gap.y = (0.5 - abs(fract(at.y / 2.3) - 0.5)) * 2.3;
		shade = 1.08 - 0.12 * random(vec2(floor(at.y / 2.3), sign(at.x)));
	}
	return mix(joint, stone * shade, smoothstep(0.07 - width, 0.07 + width, min(gap.x, gap.y)));
}

void fragment() {
	float half_width = UV2.x;
	float across = abs(UV.x);
	float torn = 0.6 * zigzag(UV.x * 0.17 + 0.1) + 0.4 * zigzag(UV.x * 0.41 + UV.y * 0.03);
	vec3 color;
	if (UV2.y < -0.5) {
		color = paving(UV, half_width);
	} else if (UV2.y > 1.5) {
		// Concrete slabs, with a steel plate under each wheel track.
		float plate = abs(across - 2.7);
		color = plate < 1.15 ? asphalt * 1.12 : concrete;
		color *= fract(UV.y / 6.0) < 0.025 || abs(plate - 1.15) < 0.07 ? 0.72 : 1.0;
	} else if (UV2.y + 0.16 * torn > 0.5) {
		float bend = 0.45 * zigzag(UV.y / 31.0) + 0.2 * zigzag(UV.y / 9.7);
		float beside_rut = abs(abs(UV.x + bend) - 2.7) + 0.12 * zigzag(UV.y / 6.7);
		float loose = half_width - across + 0.6 * zigzag(UV.y / 17.3) + 0.35 * zigzag(UV.y / 6.1);
		color = beside_rut < 0.85 ? rut : loose < 2.0 ? gravel : dirt;
	} else {
		color = asphalt * (across < half_width * 0.55 ? 0.9 : 1.0); // Darker where cars drive.
		bool dash = across < 0.15 && fract(UV.y / 9.0) < 0.4;
		bool border = abs(across - half_width + 0.7) < 0.14;
		if (UV.y < 4.2) {
			color = mod(floor(UV.x / 1.4) + floor(UV.y / 1.4), 2.0) < 1.0 ? paint : asphalt * 0.4;
		} else if (UV2.y + 0.1 * torn > 0.22) {
			color = mix(color, dirt, 0.3); // Dust, and the paint is worn off.
		} else if ((dash || border) && random(vec2(floor(UV.y / 0.6), sign(UV.x))) >= sand.a * 0.35) {
			color = paint;
		}
		// Tongues of sand with a thinner seam, different on each side.
		float bare = half_width - across - sand.a * (1.1 + 1.3 * zigzag(UV.y / 41.0 + 0.3 * sign(UV.x)) + 0.55 * zigzag(UV.y / 9.3) + 0.2 * zigzag(UV.y / 2.7));
		if (sand.a > 0.0 && bare < 0.7) {
			color = mix(color, sand.rgb, bare < 0.0 ? 1.0 : 0.4);
		}
	}
	ALBEDO = color;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; // Tight corners flip some faces.
}
