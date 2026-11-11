shader_type canvas_item;

// 주사선 · 비네트 · 미세한 깜빡임으로 CRT 단말기 질감을 만듭니다.
uniform float scan_strength = 0.07;
uniform float vignette_strength = 0.55;

void fragment() {
	float line = step(0.5, fract(FRAGCOORD.y * 0.25));
	vec2 uv = SCREEN_UV - vec2(0.5);
	float vig = smoothstep(0.35, 0.85, length(uv * vec2(1.0, 1.15)));
	float flick = 0.012 * (0.5 + 0.5 * sin(TIME * 9.0)) * step(0.92, fract(TIME * 0.14));
	float a = (1.0 - line) * scan_strength + vig * vignette_strength + flick;
	COLOR = vec4(0.0, 0.02, 0.01, clamp(a, 0.0, 0.85));
}
