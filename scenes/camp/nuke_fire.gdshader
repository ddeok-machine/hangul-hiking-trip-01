shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
#include "res://scenes/camp/nuke_noise.gdshaderinc"

// The fireball (K6b-3): a ball whose surface boils with noise in the colours of heat (white, yellow, orange, red), and, with
// u_halo, the soft glow round it (a bigger ball that is brightest in the middle and fades to nothing at its rim). The clock is
// set by nuke_far.gd, never TIME.

uniform float u_clock = 0.0;
uniform float u_heat = 1.0;
uniform float u_alpha = 1.0;
uniform float u_halo = 0.0;       // 0 the fireball itself, 1 its glow
uniform float u_noise_scale = 0.01;
uniform float u_gain = 1.6;
uniform vec3 u_origin = vec3(0.0);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 w = (v_world - u_origin) * u_noise_scale;
	if (u_halo > 0.5) {
		float g = pow(ndv, 2.4);
		ALBEDO = heat_color(clamp(u_heat * 1.1, 0.0, 1.05)) * u_gain;
		ALPHA = clamp(g * u_alpha, 0.0, 1.0);
	} else {
		float n = vnoise(w * 3.0 + vec3(0.0, u_clock * 0.9, 0.0)) * 0.6 + vnoise(w * 8.0 - vec3(0.0, u_clock * 1.7, 0.0)) * 0.4;
		float h = clamp(u_heat * (0.7 + 0.5 * n) * (0.8 + 0.3 * ndv), 0.0, 1.1);
		ALBEDO = heat_color(h) * u_gain;
		ALPHA = u_alpha;
	}
}
