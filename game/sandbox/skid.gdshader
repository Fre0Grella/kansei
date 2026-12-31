shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// One piece of tyre mark. It stays dark for a while, then fades slowly.

uniform float now; // Seconds, on the same wrapped clock as the birth time.
uniform float clock;
varying flat float strength;

void vertex() {
	float age = mod(now - INSTANCE_CUSTOM.r + clock, clock);
	strength = 0.5 * (1.0 - smoothstep(5.0, 14.0, age));
}

void fragment() {
	ALBEDO = vec3(0.03);
	ALPHA = strength;
}
