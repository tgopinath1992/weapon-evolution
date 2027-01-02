shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// One look for all models. Alpha of the vertex colour is the surface, UV and UV2 the joint.
// INSTANCE_CUSTOM: x = phase, y = how much it walks or drives, z = light from inside, w = bend.
uniform float clock = 0.0;
uniform float night = 0.0;
uniform vec3 rim : source_color = vec3(1.0, 0.95, 0.85);
varying float surface;
varying float inner;

vec2 spin(vec2 p, vec2 c, float a) {
	p -= c;
	return c + vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

void vertex() {
	surface = COLOR.a;
	inner = INSTANCE_CUSTOM.z;
	float kind = UV2.y;
	float far = UV2.x;
	float t = INSTANCE_CUSTOM.x;
	float go = INSTANCE_CUSTOM.y;
	if (kind > -0.5) {
		if (kind < 0.5) {
			float a = sin(t) * 0.65 * far * go;
			VERTEX.yz = spin(VERTEX.yz, UV, a);
			NORMAL.yz = spin(NORMAL.yz, vec2(0.0), a);
		} else if (kind < 1.5) {
			float a = (sin(t * 2.0) * 0.75 * go + 0.1) * far;
			VERTEX.xy = spin(VERTEX.xy, UV, a);
			NORMAL.xy = spin(NORMAL.xy, vec2(0.0), a);
		} else if (kind < 2.5) {
			float a = clock * far * 2.0;
			VERTEX.xz = spin(VERTEX.xz, UV, a);
			NORMAL.xz = spin(NORMAL.xz, vec2(0.0), a);
		} else if (kind < 3.5) {
			float a = t * far;
			VERTEX.yz = spin(VERTEX.yz, UV, a);
			NORMAL.yz = spin(NORMAL.yz, vec2(0.0), a);
		} else if (kind < 4.5) {
			float h = max(VERTEX.y - UV.x, 0.0);
			VERTEX.x += sin(clock * 1.7 + t + VERTEX.y * 0.8) * 0.045 * h * far;
			VERTEX.z += cos(clock * 1.3 + t + VERTEX.x) * 0.03 * h * far;
		} else if (kind < 5.5) {
			float a = clock * far;
			VERTEX.xy = spin(VERTEX.xy, UV, a);
			NORMAL.xy = spin(NORMAL.xy, vec2(0.0), a);
		} else {
			float a = sin(clock * 5.0 + t) * 0.35 * far;
			float k = UV.y - VERTEX.z;
			VERTEX.x += a * k;
		}
	}
	VERTEX.x += INSTANCE_CUSTOM.w * VERTEX.y;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.82;
	SPECULAR = 0.25;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = COLOR.rgb * rim * edge * 0.28 * (1.0 - night * 0.6) + COLOR.rgb * inner;
	if (surface < 0.3) {
		EMISSION += COLOR.rgb * (0.55 + night * 0.9);
	} else if (surface < 0.5) {
		ROUGHNESS = 0.12;
		SPECULAR = 0.7;
		EMISSION += vec3(1.0, 0.62, 0.22) * night * 1.15;
	} else if (surface < 0.7) {
		ROUGHNESS = 0.3;
		METALLIC = 0.35;
		SPECULAR = 0.7;
	} else if (surface < 0.9) {
		ROUGHNESS = 0.22;
		SPECULAR = 0.6;
	}
}
