shader_type canvas_item;
// 구형 브라운관(CRT) 후처리: 화면 전체를 읽어 곡면 왜곡 · RGB 번짐 · 주사선 · 형광체 마스크 ·
// 롤링 바 · 노이즈 · 수평 찢어짐(지직임) · 깜빡임 · 전원 켜짐/꺼짐 연출을 적용합니다.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float enabled = 1.0;          // 0 이면 원본 화면 (F9)
uniform float curvature = 0.07;       // 곡면 왜곡 정도
uniform float aberration = 1.4;       // RGB 번짐 (픽셀)
uniform float scan_strength = 0.22;   // 주사선 어둡기
uniform float mask_strength = 0.22;   // 형광체 RGB 마스크
uniform float noise_strength = 0.045; // 상시 잡음
uniform float vignette_strength = 0.75;
uniform float glitch = 0.0;           // 0~1, 스크립트가 순간적으로 올림
uniform float power_on = 1.0;         // 0 꺼짐 → 1 켜짐
uniform float glow_amount = 1.0;
uniform float wobble_amount = 0.35;   // 울렁거림: 상시 줄 흔들림 · 느린 물결 (질감과 별개)

float rand(vec2 co) { return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453); }

vec2 barrel(vec2 uv) {
	vec2 c = uv * 2.0 - 1.0;
	c *= 1.0 + curvature * (c.yx * c.yx);
	return c * 0.5 + 0.5;
}

void fragment() {
	// crt = 1: 브라운관 질감(곡면 · 주사선 · 마스크 · 비네트 · 상시 잡음)
	// crt = 0: 질감 없이 원본 화면 — 단, 지직임(glitch)과 전원 연출은 그대로 보임
	vec2 px = SCREEN_PIXEL_SIZE;
	float crt = step(0.5, enabled);
	float t = TIME;
	vec2 uv = crt > 0.5 ? barrel(SCREEN_UV) : SCREEN_UV;

	// 전원 연출: 가로 한 줄 → 세로로 펼쳐짐
	float sx = clamp(power_on / 0.25, 0.004, 1.0);
	float sy = clamp((power_on - 0.25) / 0.75, 0.004, 1.0);
	uv = (uv - 0.5) / vec2(sx, sy) + 0.5;

	// 지직임(glitch) + 울렁거림(wobble_amount): 줄 단위 흔들림 · 찢어지는 띠 · 느린 물결
	// 울렁거림은 브라운관 질감과 따로 설정됨
	float wa = wobble_amount;
	float row = floor(uv.y / px.y / 3.0);
	float jit = (rand(vec2(row, floor(t * 30.0))) - 0.5) * (0.0012 * wa + 0.012 * glitch);
	float tear_y = fract(t * 0.53 + rand(vec2(floor(t * 3.0))) );
	float tear = (1.0 - smoothstep(0.0, 0.035, abs(uv.y - tear_y))) * (0.004 * wa + 0.05 * glitch);
	float wobble = sin(uv.y * 220.0 + t * 37.0) * 0.00035 * wa;
	float wave = sin(uv.y * 5.0 + t * 1.3) * sin(t * 0.37) * 0.0016 * wa;
	uv.x += jit * step(0.55, rand(vec2(row * 0.3, floor(t * 12.0)))) + tear + wobble + wave;
	uv.y += sin(t * 0.8) * 0.0007 * wa;
	// 강한 지직임 때 세로 롤 (수직 동기 이탈)
	uv.y += glitch * glitch * 0.06 * sin(t * 23.0);

	float ab = (aberration * crt + glitch * 6.0) * px.x;
	vec3 col;
	col.r = textureLod(screen_tex, uv + vec2(ab, 0.0), 0.0).r;
	col.g = textureLod(screen_tex, uv, 0.0).g;
	col.b = textureLod(screen_tex, uv - vec2(ab, 0.0), 0.0).b;

	if (crt > 0.5) {
		// 형광체 번짐 (가벼운 블룸)
		vec3 glow = textureLod(screen_tex, uv + vec2(px.x * 2.0, 0.0), 0.0).rgb + textureLod(screen_tex, uv - vec2(px.x * 2.0, 0.0), 0.0).rgb
			+ textureLod(screen_tex, uv + vec2(0.0, px.y * 2.0), 0.0).rgb + textureLod(screen_tex, uv - vec2(0.0, px.y * 2.0), 0.0).rgb;
		col += glow * 0.25 * 0.18 * glow_amount;
		// 주사선 (3px 주기)
		float scan = 0.5 + 0.5 * sin(uv.y / px.y * 2.094);
		col *= 1.0 - scan_strength * (1.0 - scan);
		// 형광체 RGB 마스크
		float m = mod(FRAGCOORD.x, 3.0);
		vec3 mask = vec3(m < 1.0 ? 1.0 : 0.7, (m >= 1.0 && m < 2.0) ? 1.0 : 0.7, m >= 2.0 ? 1.0 : 0.7);
		col *= mix(vec3(1.0), mask, mask_strength);
		// 롤링 바 (천천히 내려가는 밝은 띠)
		float bar = fract(uv.y * 0.6 - t * 0.09);
		col += vec3(0.6, 0.75, 0.6) * smoothstep(0.0, 0.12, bar) * (1.0 - smoothstep(0.12, 0.25, bar)) * 0.035;
		// 상시 깜빡임
		col *= 0.975 + 0.025 * rand(vec2(floor(t * 20.0), 3.0));
	}

	// 잡음 (상시 잡음은 질감이 켜졌을 때만, 지직임 잡음은 항상)
	col += (rand(uv * vec2(t * 61.0, t * 47.0)) - 0.5) * (noise_strength * crt + glitch * 0.35);
	// 지직임 때 하얀 잡음 줄
	float streak = step(0.985 - glitch * 0.06, rand(vec2(row, floor(t * 40.0)))) * glitch;
	col = mix(col, vec3(0.85), streak * 0.6);

	float inside = 1.0;
	if (crt > 0.5) {
		// 비네트 + 둥근 모서리 + 화면 밖은 검정
		vec2 d = abs(uv - 0.5) * 2.0;
		float vig = 1.0 - vignette_strength * pow(length(d * vec2(0.85, 0.95)) * 0.72, 2.6);
		col *= clamp(vig, 0.0, 1.0);
		vec2 edge = smoothstep(vec2(1.0), vec2(0.985), d);
		inside = edge.x * edge.y;
		col *= inside;
		// 프레임 테두리 안쪽 유리 반사
		col += vec3(0.04, 0.06, 0.05) * pow(1.0 - clamp(length(uv - vec2(0.3, 0.2)) * 1.6, 0.0, 1.0), 3.0);
	} else if (power_on < 1.0) {
		// 질감이 꺼져 있어도 전원 연출 중에는 화면 밖을 검게
		inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
		col *= inside;
	}

	// 전원 켜질 때 번쩍임
	col += vec3(0.75, 0.9, 0.78) * (1.0 - smoothstep(0.15, 0.7, power_on)) * inside;
	col *= smoothstep(0.0, 0.05, power_on);
	COLOR = vec4(col, 1.0);
}
