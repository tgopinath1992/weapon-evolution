shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 high : source_color = vec3(0.25, 0.55, 0.9);
uniform vec3 low : source_color = vec3(0.8, 0.92, 1.0);
uniform vec3 under : source_color = vec3(0.45, 0.62, 0.72);
uniform vec3 sun_dir = vec3(0.3, 0.5, 0.4);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.8);
uniform float stars = 0.0;
uniform float clouds = 0.6;
uniform float clock = 0.0;
// How far below the eye the horizon lies, for places that float in the sky.
uniform float drop = 0.0;
varying vec3 dir;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	d = normalize(vec3(d.x, d.y + drop, d.z));
	vec3 c = d.y > 0.0 ? mix(low, high, pow(d.y, 0.55)) : mix(low, under, pow(-d.y, 0.4));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_color * (pow(s, 600.0) * 2.0 + pow(s, 14.0) * 0.16);
	if (clouds > 0.01) {
		vec3 q = d * vec3(3.0, 9.0, 3.0) + vec3(clock * 0.02, 0.0, clock * 0.012);
		float n = noise(q) * 0.6 + noise(q * 2.3) * 0.3 + noise(q * 5.1) * 0.12;
		c = mix(c, mix(low, vec3(1.0), 0.75), smoothstep(0.52, 0.74, n) * clouds * smoothstep(-0.25, 0.25, d.y));
	}
	if (stars > 0.01) {
		vec3 q = d * 60.0;
		float h = hash(floor(q));
		float r = length(fract(q) - 0.5);
		c += vec3(0.9, 0.95, 1.0) * step(0.985, h) * smoothstep(0.3, 0.0, r) * stars * (0.6 + 0.4 * sin(clock * 2.0 + h * 900.0));
	}
	ALBEDO = c;
}
