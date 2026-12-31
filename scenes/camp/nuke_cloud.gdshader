shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
#include "res://scenes/camp/nuke_noise.gdshaderinc"

// The mushroom cloud (K6b-3) as ONE volume: the fragment shader of a box that holds it marches a ray through a density made of
// the cloud's shape (a ball that becomes a dome with a rolled rim, a stem of dust that widens at the foot, a second collar on it,
// a skirt of dust on the ground) bulged by three octaves of noise that the vortex carries round, lit from the side of the
// fireball and glowing from inside as long as there is heat. There is no card and no sprite in it, and nothing in it comes from TIME:
// every number below is set by nuke_far.gd from the show's own clock, so a pause freezes it.

uniform vec3 u_origin = vec3(0.0);        // the foot of the cloud, in the world
uniform vec3 u_box_min = vec3(-1.0);      // the box that holds it, in the world
uniform vec3 u_box_max = vec3(1.0);
uniform int u_steps = 24;
uniform float u_head_y = 100.0;
uniform float u_head_r = 100.0;
uniform float u_cap_u = 0.0;
uniform float u_stem_u = 0.0;
uniform float u_stem_top = 0.0;
uniform float u_stem_r = 10.0;
uniform float u_collar_u = 0.0;
uniform float u_collar_y = 0.0;
uniform float u_collar_r = 10.0;
uniform float u_base_r = 50.0;
uniform float u_base_h = 10.0;
uniform float u_bulge = 60.0;             // how far the noise pushes the surface in and out (m)
uniform float u_edge = 40.0;              // how soft the edge is (m)
uniform float u_noise_freq = 0.01;        // 1 / metres of the biggest lump
uniform float u_sigma = 0.05;             // opacity a metre inside
uniform float u_roll = 0.0;               // the vortex's turning (carries the noise round the rim)
uniform float u_shear = 0.0;              // the wind's lean at the top (m)
uniform float u_heat = 1.0;               // 0..1 the glow from inside
uniform float u_glow = 1.5;               // its strength
uniform float u_lit = 1.0;                // 0..1 the fireball's light on it
uniform vec3 u_light_pos = vec3(0.0);
uniform vec3 u_light_col = vec3(1.0, 0.7, 0.4);
uniform float u_light_reach = 3000.0;
uniform vec3 u_ambient = vec3(0.05, 0.05, 0.08);
uniform vec3 u_dust = vec3(0.34, 0.3, 0.27);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float sd_ellipsoid(vec3 p, vec3 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k0 * (k0 - 1.0) / max(k1, 1e-6);
}

float sd_torus(vec3 p, vec2 t) {
	vec2 q = vec2(length(p.xz) - t.x, p.y);
	return length(q) - t.y;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// The shape in metres: negative inside.
float shape(vec3 q) {
	vec3 c = q - vec3(0.0, u_head_y, 0.0);
	float d = length(c) - u_head_r;
	if (u_cap_u > 0.001) {
		float dome = sd_ellipsoid(c - vec3(0.0, u_head_r * 0.05, 0.0), vec3(u_head_r * 0.95, u_head_r * 0.62, u_head_r * 0.95));
		float ring = sd_torus(c - vec3(0.0, -u_head_r * 0.18, 0.0), vec2(u_head_r * 0.78, u_head_r * 0.3));
		d = mix(d, smin(dome, ring, u_head_r * 0.22), u_cap_u);
	}
	if (u_stem_u > 0.001) {
		float top = max(u_stem_top * u_stem_u, 1.0);
		float y = clamp(q.y / top, 0.0, 1.0);
		float r = u_stem_r * (1.0 + 1.1 * (1.0 - y) * (1.0 - y));
		float ds = max(length(q.xz) - r, max(-q.y - u_stem_r * 0.5, q.y - top));
		d = smin(d, ds, u_head_r * 0.25);
	}
	if (u_collar_u > 0.001) {
		float dc = sd_torus(q - vec3(0.0, u_collar_y, 0.0), vec2(u_collar_r, max(u_collar_r * 0.3 * u_collar_u, 1.0)));
		d = smin(d, dc, u_head_r * 0.12);
	}
	d = smin(d, sd_ellipsoid(q, vec3(u_base_r, max(u_base_h, 1.0), u_base_r)), u_head_r * 0.2);
	return d;
}

// How the air turns round the rim: up in the middle, out over the top, down on the outside, in underneath.
vec3 flow_of(vec3 q) {
	float rr = length(q.xz);
	vec2 dir = rr > 1.0 ? q.xz / rr : vec2(0.0);
	vec2 rel = vec2(rr - u_head_r * 0.78, q.y - (u_head_y - u_head_r * 0.18)) / max(u_head_r * 0.35, 1.0);
	rel = clamp(rel, vec2(-2.0), vec2(2.0));
	vec2 v = vec2(rel.y, -rel.x);
	float k = u_head_r * 0.18 * u_cap_u;
	vec3 f = vec3(dir.x * v.x, v.y, dir.y * v.x) * k;
	f.y += u_head_r * 0.12 * (1.0 - u_cap_u);
	return f;
}

float density(vec3 p, bool full, out float depth, out float nn) {
	depth = 0.0;
	nn = 0.5;
	vec3 q = p - u_origin;
	float k = clamp(q.y / max(u_head_y, 1.0), 0.0, 2.0);
	q.x -= u_shear * k * k;
	float d = shape(q);
	if (d > 0.5 * u_bulge) {
		return 0.0;
	}
	vec3 w = q - flow_of(q) * u_roll;
	float n = vnoise(w * u_noise_freq) * 0.58 + vnoise(w * u_noise_freq * 2.7 + 11.3) * 0.28;
	n += full ? vnoise(w * u_noise_freq * 7.3 + 5.1) * 0.14 : 0.07;
	nn = n;
	depth = clamp(-d / (0.5 * u_head_r), 0.0, 1.0);
	d += (0.5 - n) * u_bulge;
	return clamp(-d / u_edge, 0.0, 1.0);
}

void fragment() {
	vec3 ro = INV_VIEW_MATRIX[3].xyz;
	vec3 rd = normalize(v_world - ro);
	vec3 inv = vec3(1.0) / (rd + vec3(1e-6));
	vec3 t0 = (u_box_min - ro) * inv;
	vec3 t1 = (u_box_max - ro) * inv;
	vec3 tlo = min(t0, t1);
	vec3 thi = max(t0, t1);
	float t_in = max(max(max(tlo.x, tlo.y), tlo.z), 0.0);
	float t_out = min(min(thi.x, thi.y), thi.z);
	if (t_out <= t_in) {
		discard;
	}
	float dt = (t_out - t_in) / float(u_steps);
	float jitter = hash13(vec3(FRAGCOORD.xy, 3.7));
	vec3 col = vec3(0.0);
	float trans = 1.0;
	for (int i = 0; i < 64; i++) {
		if (i >= u_steps) {
			break;
		}
		float s = t_in + (float(i) + jitter) * dt;
		vec3 p = ro + rd * s;
		float depth;
		float nn;
		float dens = density(p, true, depth, nn);
		if (dens > 0.003) {
			vec3 to_light = u_light_pos - p;
			float dist = length(to_light);
			vec3 ld = to_light / max(dist, 1.0);
			float d2;
			float n2;
			float shade = exp(-density(p + ld * u_edge * 1.4, false, d2, n2) * 2.2);
			float reach = 1.0 / (1.0 + pow(dist / u_light_reach, 2.0));
			vec3 lit = u_light_col * (u_lit * shade * reach);
			float hot = clamp(u_heat * (0.3 + 0.9 * depth) * (0.55 + 0.9 * nn), 0.0, 1.2);
			vec3 emit = heat_color(hot) * u_glow * smoothstep(0.02, 0.2, u_heat);
			vec3 c = u_dust * (u_ambient + lit) + emit;
			float a = 1.0 - exp(-dens * dt * u_sigma);
			col += trans * a * c;
			trans *= 1.0 - a;
			if (trans < 0.02) {
				break;
			}
		}
	}
	float alpha = 1.0 - trans;
	if (alpha < 0.002) {
		discard;
	}
	ALBEDO = min(col / alpha, vec3(2.0));
	ALPHA = alpha;
}
