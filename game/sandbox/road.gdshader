shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Asphalt in flat tones with clean painted lines. UV is in metres: across the road
// from its centre, and along it from the finish line. UV2.x is half the road width.

uniform vec3 asphalt : source_color = vec3(0.355, 0.35, 0.345);
uniform vec3 paint : source_color = vec3(0.78, 0.76, 0.71);

void fragment() {
	float half_width = UV2.x;
	float across = abs(UV.x);
	vec3 color = asphalt * (across < half_width * 0.55 ? 0.9 : 1.0); // Darker where cars drive.
	bool dash = across < 0.15 && fract(UV.y / 9.0) < 0.4;
	bool border = abs(across - half_width + 0.7) < 0.14;
	if (UV.y < 4.2) {
		color = mod(floor(UV.x / 1.4) + floor(UV.y / 1.4), 2.0) < 1.0 ? paint : asphalt * 0.4;
	} else if (dash || border) {
		color = paint;
	}
	ALBEDO = color;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; // Tight corners flip some faces.
}
