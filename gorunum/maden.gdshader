shader_type canvas_item;
render_mode unshaded;
// Bütün maden tek dörtgen: hücre türü ve doluluk küçük veri dokularından okunur. Kazınca tek piksel değişir, çizim yeniden kurulmaz.
uniform sampler2D dolu : filter_linear, repeat_disable;      // r: dolu, g: görüldü
uniform sampler2D tur : filter_nearest, repeat_disable;      // r: tür, g: boş hücrenin dolu komşusunun türü, b: rastgele
uniform sampler2D doku : filter_linear, repeat_enable;       // r toprak, g taş, b tünel arkası, a ana kaya
uniform sampler2D cevher : filter_linear, repeat_disable;    // 4 sütun: kömür, demir, kristal, dolgu, duvar
uniform vec2 lamba[2];
uniform float gun = 1.0;
varying vec2 w;
const vec2 HARITA = vec2(40.0, 46.0);

void vertex() { w = VERTEX / 32.0; }

int al(float v) { return int(v * 255.0 + 0.5); }

void fragment() {
	vec4 t0 = texture(tur, w / HARITA);
	int a = al(t0.r);
	vec4 g = texture(doku, w * 0.042);
	vec2 p = w;
	if (a < 7) p += (g.rg - 0.5) * 0.42 + (texture(doku, w * 0.11).bg - 0.5) * 0.2;
	float s = texture(dolu, p / HARITA).r;
	vec4 d = texture(doku, w * 0.125);
	if (s < 0.5 && a < 7) {
		// Tünelin arka duvarı: kenara yakın yer gölgede.
		float yakin = texture(dolu, (p + vec2(-0.12, -0.3)) / HARITA).r;
		vec3 c = mix(vec3(0.085, 0.06, 0.055), vec3(0.25, 0.185, 0.155), d.b);
		c *= 1.0 - 0.62 * smoothstep(0.0, 0.62, max(yakin, s * 1.2));
		COLOR = vec4(c, smoothstep(2.98, 3.06, w.y));
	} else {
		vec4 t1 = texture(tur, p / HARITA);
		int b = a >= 7 ? a : al(t1.r);
		if (b == 0 || (b >= 7 && a < 7)) b = al(b == 0 ? t1.g : t0.g);
		float ton = d.r;
		vec3 ko = vec3(0.17, 0.105, 0.075), ac = vec3(0.60, 0.42, 0.29);
		if (b >= 2 && b <= 5) { ton = d.g; ko = vec3(0.15, 0.15, 0.18); ac = vec3(0.62, 0.61, 0.64); }
		else if (b == 6) { ton = d.a; ko = vec3(0.055, 0.05, 0.075); ac = vec3(0.27, 0.25, 0.32); }
		// Fenere bakan pütürler parlar.
		vec2 l = lamba[0] - w, l2 = lamba[1] - w;
		if (dot(l2, l2) < dot(l, l)) l = l2;
		float u = length(l);
		vec4 d2 = texture(doku, (w + l / (u + 0.01) * 0.045) * 0.125);
		float ton2 = b == 6 ? d2.a : (b >= 2 ? d2.g : d2.r);
		ton = clamp(ton + (ton - ton2) * 1.5 * smoothstep(7.0, 1.0, u), 0.0, 1.15);
		vec3 c = mix(ko, ac, ton) * (0.86 + 0.28 * g.a);
		if (a >= 3 && a != 6) {
			vec2 q = fract(w);
			if (a < 7 && t0.b > 0.5) q.x = 1.0 - q.x;
			float sut = floor(fract(t0.b * 2.0) * 3.99);
			float sat = a < 6 ? float(a - 3) : float(a - 4);
			if (a >= 7) sut = mod(floor(w.x), 4.0);
			vec4 o = texture(cevher, (vec2(sut, sat) + clamp(q, 0.02, 0.98)) / vec2(4.0, 5.0));
			c = mix(c, o.rgb, o.a);
		}
		// Kenar: üstte ışıklı pah, altta koyu.
		if (a < 7) {
			float ust = texture(dolu, (p + vec2(0.0, -0.22)) / HARITA).r, alt = texture(dolu, (p + vec2(0.0, 0.22)) / HARITA).r;
			float kenar = 1.0 - smoothstep(0.5, 0.74, s);
			c *= 1.0 - 0.5 * kenar;
			c += vec3(0.42, 0.30, 0.18) * smoothstep(0.1, 0.42, alt - ust) * smoothstep(0.86, 0.6, s) * smoothstep(0.5, 0.56, s);
			if (w.y < 3.6 && a == 1) {
				// Çimen: yalnız yüzeyde.
				float boy = 3.13 + 0.26 * d.r + 0.14 * g.g;
				float m = smoothstep(boy + 0.03, boy - 0.03, w.y) * max(smoothstep(0.3, 0.45, alt - ust), smoothstep(3.1, 3.04, w.y));
				c = mix(c, mix(vec3(0.17, 0.22, 0.11), vec3(0.46, 0.53, 0.26), d.g) * (0.3 + 0.7 * gun), m);
			}
		}
		COLOR = vec4(c, 1.0);
	}
}
