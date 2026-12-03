shader_type canvas_item;
// 도장 잉크: 잉크가 덜 묻은 부분(얼룩 · 긁힘)을 노이즈로 깎아냅니다. 부모의 재질을 자식이 그대로 씁니다.
uniform float wear : hint_range(0.0, 1.0) = 0.24;
varying vec2 lp;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	float n = vnoise(lp * 0.32) * 0.6 + vnoise(lp * 1.0) * 0.4;
	vec4 c = COLOR;   // 4.x 에서는 이미 텍스처 색이 곱해져 있음
	c.a *= smoothstep(wear, wear + 0.14, n);
	COLOR = c;
}
