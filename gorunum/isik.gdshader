shader_type canvas_item;
render_mode unshaded, blend_mul;
// Işık katmanı: sabit ışıklar küçük dokudan (yalnız değişince yenilenir), baret fenerleri burada hesaplanır ve kaya gölge yapar.
uniform sampler2D dolu : filter_linear, repeat_disable;
uniform sampler2D sabit : filter_linear, repeat_disable;
uniform vec2 lamba[2];
uniform vec2 yon[2];
uniform float guc[2];
uniform int adim = 9;
uniform float gun = 1.0;
varying vec2 w;
const vec2 HARITA = vec2(40.0, 46.0);

void vertex() { w = VERTEX / 32.0; }

void fragment() {
	vec2 uv = w / HARITA;
	float gor = smoothstep(0.18, 0.8, texture(dolu, uv).g);
	vec3 l = texture(sabit, uv).rgb * 1.6;
	for (int i = 0; i < 2; i++) {
		vec2 f = w - lamba[i];
		float u = length(f);
		if (guc[i] <= 0.0 || u > 8.5) continue;
		float koni = smoothstep(0.55, 0.95, dot(f / (u + 0.001), yon[i]));
		float r = mix(5.2, 8.5, koni);
		float s = clamp(1.0 - u / r, 0.0, 1.0);
		if (s <= 0.0) continue;
		float yol = 0.0;
		for (int k = 1; k <= adim; k++) yol += smoothstep(0.35, 0.65, texture(dolu, (lamba[i] + f * (float(k) - 0.5) / float(adim)) / HARITA).r);
		yol *= u / float(adim);
		s = s * (0.55 + 0.45 * s) * (1.35 + 0.75 * koni) * exp(-max(0.0, yol - 0.75) * 0.75) * guc[i];
		l += vec3(1.0, 0.84, 0.62) * s;
	}
	l = l / (1.0 + max(vec3(0.0), l - 0.75) * 0.55);
	float yuz = smoothstep(3.35, 2.75, w.y);
	COLOR = vec4(mix(l * gor, vec3(1.0), yuz), 1.0);
}
