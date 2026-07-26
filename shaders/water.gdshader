shader_type canvas_item;
render_mode blend_mix;
// PIXEL-ART deniz — DÜNYAYA SABİT. Gemi hareket etmedikçe su da hareket etmez
// (kayan dalga yok → baş dönmesi yok). Rastgele pixel köpük/dalga izleri.

uniform vec2 cam_pos = vec2(0.0);
uniform vec2 view_size = vec2(1080.0, 1920.0);
uniform float zoom = 1.0;
uniform float time_of_day = 0.4;

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 world = cam_pos + (UV - 0.5) * view_size * zoom;
	float PX = 13.0;                       // pixel hücre boyutu (dünya birimi)
	vec2 cell = floor(world / PX);

	// düz renk bantları (büyük lekeler) — dünyaya sabit
	float n  = hash(floor(cell / 7.0));
	float n2 = hash(floor(cell / 3.0) + 5.3);
	vec3 deep  = vec3(0.05, 0.15, 0.27);
	vec3 mid   = vec3(0.08, 0.22, 0.35);
	vec3 light = vec3(0.12, 0.29, 0.43);
	vec3 col = deep;
	if (n  > 0.55) col = mid;
	if (n2 > 0.82) col = light;

	// rastgele SABİT köpük/dalga pikselleri (dünyaya sabit, sadece gemiyle kayar)
	float f = hash(cell);
	// çok hafif, yavaş bir pırıltı (yön yok → baş döndürmez)
	float tw = hash(cell + floor(TIME * 0.6) * 1.7);
	if (f > 0.987 && tw > 0.5) {
		col = vec3(0.58, 0.76, 0.85);       // köpük tepesi (seyrek)
	} else if (f > 0.955) {
		col += 0.035;                        // çok hafif dalga izi
	}

	// gündüz/gece tonlaması
	float daylight = clamp(sin(time_of_day * 6.2831 - 1.2) * 0.5 + 0.62, 0.32, 1.0);
	col *= mix(vec3(0.45, 0.52, 0.68), vec3(1.05, 1.0, 0.95), daylight);
	COLOR = vec4(col, 1.0);
}
