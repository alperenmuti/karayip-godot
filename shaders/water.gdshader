shader_type canvas_item;
render_mode blend_mix;
// Karayip denizi — GL Compatibility uyumlu.
// Dünya-uzayında kayan çok bileşenli dalgalar + tepe köpüğü + derinlik + parıltı.

uniform vec2 cam_pos = vec2(0.0);      // kamera dünya konumu
uniform vec2 view_size = vec2(720.0, 1280.0);
uniform float zoom = 1.0;
uniform float roughness = 1.0;         // fırtınada yükselir
uniform vec2 wind_dir = vec2(1.0, 0.0);
uniform float time_of_day = 0.35;      // 0..1 gündüz döngüsü
uniform vec3 shallow = vec3(0.10, 0.42, 0.52);
uniform vec3 deep = vec3(0.03, 0.13, 0.26);
uniform vec3 foam_col = vec3(0.85, 0.93, 0.95);

float hash(vec2 p){ return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }

float noise(vec2 p){
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// WaveField.gd ile yakın: bileşenlerin toplamı
float wave_h(vec2 w, float t){
	float ang = atan(wind_dir.y, wind_dir.x);
	mat2 R = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang)));
	float h = 0.0;
	h += sin(dot(R * vec2(1.0, 0.0), w) * 0.0121 + t * 0.9) * 9.0;
	h += sin(dot(R * vec2(0.87, 0.48), w) * 0.019 - t * 1.15) * 6.0;
	h += sin(dot(R * vec2(0.76, -0.64), w) * 0.030 + t * 1.5) * 4.0;
	h += sin(dot(R * vec2(0.36, 0.93), w) * 0.052 - t * 1.9) * 2.4;
	return h * roughness;
}

void fragment() {
	float t = TIME;
	// ekran UV -> dünya konumu
	vec2 world = cam_pos + (UV - 0.5) * view_size * zoom;

	float h = wave_h(world, t);
	// eğim (köpük ve gölge için sonlu fark)
	float hx = wave_h(world + vec2(3.0, 0.0), t) - h;
	float hy = wave_h(world + vec2(0.0, 3.0), t) - h;
	float slope = length(vec2(hx, hy));

	// derinlik hissi: yükseklik bazlı renk
	float d = clamp(h / (18.0 * roughness) + 0.5, 0.0, 1.0);
	vec3 col = mix(deep, shallow, d);

	// hareketli detay dalgacıkları
	vec2 fw = world * 0.06 + wind_dir * t * 6.0;
	float rip = noise(fw) * 0.5 + noise(fw * 2.3 - t * 0.7) * 0.5;
	col += (rip - 0.5) * 0.05;

	// tepe köpüğü (sadece dalga tepelerinde, sakin)
	float crest = smoothstep(0.68, 1.05, d) * smoothstep(0.6, 1.5, slope * 0.8 + roughness * 0.15);
	float foam_n = noise(world * 0.10 + t * 0.4);
	crest *= smoothstep(0.55, 0.9, foam_n);
	col = mix(col, foam_col, clamp(crest, 0.0, 0.7));

	// gündüz/gece tonlaması
	float daylight = clamp(sin(time_of_day * 6.2831 - 1.2) * 0.5 + 0.6, 0.2, 1.0);
	col *= mix(vec3(0.35, 0.4, 0.6), vec3(1.05, 1.0, 0.95), daylight);

	// güneş parıltısı (kaba)
	float glint = pow(clamp(rip, 0.0, 1.0), 8.0) * daylight * 0.5;
	col += glint;

	COLOR = vec4(col, 1.0);
}
