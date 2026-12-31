// Shared by the shaders of the distant mushroom cloud (K6b-3): a hash and a value noise made of arithmetic only (no texture, so
// nothing repeats and nothing has to be made first) and the colour of heat.

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash13(i);
	float b = hash13(i + vec3(1.0, 0.0, 0.0));
	float c = hash13(i + vec3(0.0, 1.0, 0.0));
	float d = hash13(i + vec3(1.0, 1.0, 0.0));
	float e = hash13(i + vec3(0.0, 0.0, 1.0));
	float g = hash13(i + vec3(1.0, 0.0, 1.0));
	float h = hash13(i + vec3(0.0, 1.0, 1.0));
	float k = hash13(i + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(a, b, f.x), mix(c, d, f.x), f.y), mix(mix(e, g, f.x), mix(h, k, f.x), f.y), f.z);
}

// 1 white-yellow, then yellow, orange, red, a dull dark red, 0 nothing.
vec3 heat_color(float h) {
	vec3 c = mix(vec3(0.0), vec3(0.3, 0.05, 0.02), smoothstep(0.0, 0.2, h));
	c = mix(c, vec3(0.8, 0.18, 0.04), smoothstep(0.15, 0.4, h));
	c = mix(c, vec3(1.0, 0.5, 0.1), smoothstep(0.35, 0.62, h));
	c = mix(c, vec3(1.0, 0.85, 0.4), smoothstep(0.6, 0.85, h));
	c = mix(c, vec3(1.0, 0.98, 0.9), smoothstep(0.82, 1.05, h));
	return c;
}
