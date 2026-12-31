shader_type spatial;
render_mode specular_disabled;
// Muted water in flat facets that drift downstream. UV.x is the depth in metres and UV.y the
// slope of the bed, so depth / slope is the distance to the bank. UV2 is the middle of the face.

uniform vec3 deep : source_color = vec3(0.25, 0.36, 0.37);
uniform vec3 shallow : source_color = vec3(0.42, 0.52, 0.47);
uniform vec3 foam : source_color = vec3(0.68, 0.74, 0.70);
uniform float dam_foot = -1000.0; // z where falling water churns.

varying vec3 place;
varying flat float tone;

float wave(vec2 p, float t) {
	return sin(p.x * 0.19 + p.y * 0.07 - t * 0.3) + sin(p.y * 0.16 - p.x * 0.05 - t * 0.55) + 0.8 * sin(p.x * 0.47 + p.y * 0.33 * sin(p.x * 0.05) - t * 0.4);
}

void vertex() {
	place = VERTEX;
	float height = wave(UV2, TIME);
	tone = floor((height + 2.8) * 1.1) / 6.0; // Few steps, so that neighbours join into larger facets.
}

void fragment() {
	float bank = UV.x / max(UV.y, 0.12);
	float churn = smoothstep(16.0, 0.0, abs(place.z - dam_foot));
	float lap = 0.12 * sin(TIME * 0.9 + place.x * 0.35 + place.z * 0.27);
	vec3 color = mix(shallow, deep, clamp(floor(UV.x * 1.6 + tone * 1.5) / 4.0, 0.0, 1.0));
	color *= 0.9 + 0.22 * tone;
	float edge = 0.3 + lap + churn * (1.5 + 1.2 * sin(place.x * 0.8 + TIME));
	color = mix(foam, color, smoothstep(edge, edge + 0.12, bank));
	ALBEDO = color;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}
