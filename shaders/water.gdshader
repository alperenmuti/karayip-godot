shader_type canvas_item;
render_mode blend_mix;
// Karayip denizi (rüzgarsız, sabit kabarma) — GL Compatibility uyumlu.

uniform vec2 cam_pos = vec2(0.0);
uniform vec2 view_size = vec2(1080.0, 1920.0);
uniform float zoom = 1.0;
uniform float roughness = 1.0;
uniform float time_of_day = 0.35;
uniform vec3 shallow = vec3(0.10, 0.42, 0.52);
uniform vec3 deep = vec3(0.03, 0.13, 0.26);
uniform vec3 foam_col = vec3(0.85, 0.93, 0.95);

const vec2 SWELL = vec2(0.707, 0.707);

float hash(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p){
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}

float wave_h(vec2 w, float t){
	float ang = atan(SWELL.y, SWELL.x);
	mat2 R = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang)));
	float h = 0.0;
	h += sin(dot(R * vec2(1.0, 0.0), w) * 0.0112 + t * 0.9) * 8.0;
	h += sin(dot(R * vec2(0.83, 0.56), w) * 0.0185 - t * 1.1) * 5.5;
	h += sin(dot(R * vec2(0.76, -0.64), w) * 0.0285 + t * 1.4) * 3.5;
	h += sin(dot(R * vec2(0.36, 0.93), w) * 0.048 - t * 1.8) * 2.0;
	return h * roughness;
}

void fragment() {
	float t = TIME;
	vec2 world = cam_pos + (UV - 0.5) * view_size * zoom;
	float h = wave_h(world, t);
	float hx = wave_h(world + vec2(3.0, 0.0), t) - h;
	float hy = wave_h(world + vec2(0.0, 3.0), t) - h;
	float slope = length(vec2(hx, hy));

	float d = clamp(h / (16.0 * roughness) + 0.5, 0.0, 1.0);
	vec3 col = mix(deep, shallow, d);

	vec2 fw = world * 0.05 + SWELL * t * 5.0;
	float rip = noise(fw) * 0.5 + noise(fw * 2.3 - t * 0.6) * 0.5;
	col += (rip - 0.5) * 0.04;

	float crest = smoothstep(0.68, 1.05, d) * smoothstep(0.6, 1.5, slope * 0.8 + roughness * 0.15);
	crest *= smoothstep(0.55, 0.9, noise(world * 0.10 + t * 0.4));
	col = mix(col, foam_col, clamp(crest, 0.0, 0.7));

	float daylight = clamp(sin(time_of_day * 6.2831 - 1.2) * 0.5 + 0.6, 0.2, 1.0);
	col *= mix(vec3(0.35, 0.4, 0.6), vec3(1.05, 1.0, 0.95), daylight);
	col += pow(clamp(rip, 0.0, 1.0), 8.0) * daylight * 0.4;
	COLOR = vec4(col, 1.0);
}
