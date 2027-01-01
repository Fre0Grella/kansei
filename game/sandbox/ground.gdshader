shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Ground in flat colours. COLOR.a says how much of a face is bare rock, which shows level layers.

const vec3 TO_SUN = vec3(0.304, 0.848, -0.434); // As in sandbox.gd.
const vec3 LAYERS[4] = { vec3(0.47, 0.40, 0.31), vec3(0.42, 0.355, 0.28), vec3(0.50, 0.43, 0.33), vec3(0.445, 0.385, 0.315) };

uniform vec3 rock_tint = vec3(1.0);

varying vec3 place;
varying float lift;

void vertex() {
	place = VERTEX;
	// The camera mostly sees the faces turned away from the sun: they must not go black.
	lift = mix(1.75, 1.0, smoothstep(-0.1, 0.5, dot(NORMAL, TO_SUN)));
}

void fragment() {
	float level = (place.y + sin(place.x * 0.09 + place.z * 0.05) * 0.7) / 1.9;
	float soft = max(fwidth(level), 0.001);
	int n = int(floor(level)) + 40;
	vec3 rock = mix(LAYERS[(n + 3) % 4], LAYERS[n % 4], smoothstep(0.0, soft, fract(level)));
	ALBEDO = mix(COLOR.rgb, rock * rock_tint * lift, COLOR.a);
}
