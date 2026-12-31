shader_type spatial;
render_mode cull_disabled;
// Worn asphalt with painted lines. UV is in metres: across the road from its
// centre, and along it from the finish line.

uniform float half_width;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

void fragment() {
	float wear = texture(noise, UV / 60.0).r - 0.5;
	float grain = texture(noise, UV / 5.0).r - 0.5;
	float driven = smoothstep(half_width * 0.8, half_width * 0.2, abs(UV.x)); // Rubber on the racing line.
	vec3 color = vec3(0.185, 0.183, 0.178) * (1.0 + wear * 0.35 + grain * 0.22 - driven * 0.22);

	bool dash = abs(UV.x) < 0.13 && fract(UV.y / 9.0) < 0.4;
	bool border = abs(abs(UV.x) - half_width + 0.7) < 0.12;
	vec3 paint = vec3(0.52, 0.51, 0.47) * (1.0 + grain * 0.7);
	if (UV.y < 4.2) {
		color = mix(color, mod(floor(UV.x / 1.4) + floor(UV.y / 1.4), 2.0) < 1.0 ? paint : vec3(0.03), 0.85);
	} else if (dash || border) {
		color = mix(color, paint, 0.8);
	}
	ALBEDO = color;
	ROUGHNESS = 0.85;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; // Tight corners flip some faces.
}
