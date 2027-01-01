shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Ground in flat colours. COLOR.a says how much of a face is bare rock, which shows level layers.

const vec3 TO_SUN = vec3(0.304, 0.848, -0.434); // As in sandbox.gd.

uniform vec3 layers[8];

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
	vec3 rock = mix(layers[(n + 7) % 8], layers[n % 8], smoothstep(0.0, soft, fract(level)));
	ALBEDO = mix(COLOR.rgb, rock * lift, COLOR.a);
}
