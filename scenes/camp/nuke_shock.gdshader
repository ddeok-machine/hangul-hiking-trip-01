shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://scenes/camp/nuke_noise.gdshaderinc"

// The shock front over the ground (K6b-3) and the pale ring in the air over it: a thin open wall (a cylinder with no lids, set
// by nuke_far.gd to the radius and height of the moment) whose opacity is broken up by noise. As the skirt (u_band 0) it is dust,
// thickest at the ground and thinning upward; as the band (u_band 1) it is a thin pale ring that is thickest in the middle of its
// height. The clock is set by nuke_far.gd, never TIME.

uniform float u_clock = 0.0;
uniform float u_alpha = 1.0;
uniform float u_band = 0.0;
uniform float u_fall = 1.6;
uniform float u_noise_len = 300.0;     // metres of the biggest lump
uniform vec3 u_color = vec3(0.5, 0.45, 0.4);
uniform vec3 u_origin = vec3(0.0);

varying vec3 v_world;
varying float v_h;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_h = VERTEX.y + 0.5;
}

void fragment() {
	vec3 w = (v_world - u_origin) / max(u_noise_len, 1.0);
	float n = vnoise(w + vec3(0.0, 0.0, u_clock * 0.2)) * 0.5 + vnoise(w * 2.7 + 3.0) * 0.3 + vnoise(w * 7.1 + 9.0) * 0.2;
	float h = clamp(v_h, 0.0, 1.0);
	float skirt = pow(1.0 - h, u_fall) * smoothstep(0.0, 0.04, h);
	float band = sin(3.14159265 * h);
	float profile = mix(skirt, band, u_band);
	float a = u_alpha * profile * smoothstep(0.2, 0.7, n + 0.2);
	ALBEDO = u_color * (0.7 + 0.6 * n);
	ALPHA = clamp(a, 0.0, 1.0);
}
