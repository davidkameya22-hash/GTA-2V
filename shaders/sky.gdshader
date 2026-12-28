shader_type sky;
// Gradient sky with drifting clouds, sun disc and stars.

uniform vec3 top : source_color = vec3(0.25, 0.52, 0.85);
uniform vec3 horizon : source_color = vec3(0.74, 0.85, 0.95);
uniform float night = 0.0;
uniform float drift = 0.0;
uniform float clouds = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float total = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		total += noise(p) * amp;
		p *= 2.03;
		amp *= 0.5;
	}
	return total;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col = mix(horizon, top, pow(max(d.y, 0.0), 0.55));
	if (d.y < 0.0) {
		col = mix(horizon, top * 0.4, clamp(-d.y * 4.0, 0.0, 1.0));
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		col += LIGHT0_COLOR * (pow(s, 900.0) * 5.0 * (1.0 - night * 0.8) + pow(s, 10.0) * 0.16);
	}
	if (d.y > 0.01) {
		vec2 uv = d.xz / (d.y + 0.12) * 1.5 + vec2(drift, drift * 0.35);
		float c = fbm(uv);
		float cover = smoothstep(0.47, 0.76, c) * clamp(d.y * 5.0, 0.0, 1.0) * clouds;
		vec3 lit = mix(mix(horizon, vec3(1.0), 0.75), top, night * 0.75);
		lit *= 1.0 - 0.35 * smoothstep(0.64, 0.95, c);
		vec3 cell = floor(d * 230.0);
		float star = step(0.9978, hash(cell.xy + cell.z * 17.0));
		col += vec3(star) * night * (1.0 - cover);
		col = mix(col, lit, cover * 0.92);
	}
	COLOR = col;
}
