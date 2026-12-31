shader_type spatial;
render_mode cull_disabled, specular_disabled;
// The road in flat tones. UV is in metres: across the road from its centre, and along it
// from the finish line. UV2.x is half the road width, UV2.y the surface:
// 0 asphalt with clean painted lines, 1 packed dirt of the quarry, 2 the deck of the viaduct.

uniform vec3 asphalt : source_color = vec3(0.355, 0.35, 0.345);
uniform vec3 paint : source_color = vec3(0.78, 0.76, 0.71);
uniform vec3 dirt : source_color = vec3(0.475, 0.43, 0.36);
uniform vec3 rut : source_color = vec3(0.385, 0.34, 0.28);
uniform vec3 gravel : source_color = vec3(0.43, 0.395, 0.335);
uniform vec3 concrete : source_color = vec3(0.46, 0.45, 0.425);

// A zigzag between -1 and 1: broken edges without a texture.
float zigzag(float x) {
	return abs(fract(x) - 0.5) * 4.0 - 1.0;
}

void fragment() {
	float half_width = UV2.x;
	float across = abs(UV.x);
	float torn = 0.6 * zigzag(UV.x * 0.17 + 0.1) + 0.4 * zigzag(UV.x * 0.41 + UV.y * 0.03);
	vec3 color;
	if (UV2.y > 1.5) {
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
		} else if (dash || border) {
			color = paint;
		}
	}
	ALBEDO = color;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; // Tight corners flip some faces.
}
