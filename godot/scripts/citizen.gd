class_name Citizen
extends RefCounted
## 시민 등급: 판정 · 가계 · 선택이 점수(0~100)로 쌓여 A~D 등급이 됨. 등급은 가격 · 일당 · 감시 강도에 영향.

const START := 60
const LETTERS := ["D", "C", "B", "A"]
const NAMES := ["감시 대상", "주의", "일반", "모범"]
const COLORS := [Color("a8322a"), Color("a8741f"), Color("3d5457"), Color("2f6a2a")]


## 점수 → 등급 번호 (0=D · 1=C · 2=B · 3=A)
static func grade(score: int) -> int:
	if score >= 80:
		return 3
	if score >= 60:
		return 2
	if score >= 40:
		return 1
	return 0


static func letter(score: int) -> String:
	return LETTERS[grade(score)]


## 감시 강도 0(느슨)~3(삼엄). challenge 가 있으면 한 단계 올라감
static func watch_level(score: int, extra := 0) -> int:
	return clampi(3 - grade(score) + extra, 0, 3)


## 생활비 가격 보정 (필터 · 난방 · 식료품만)
static func price_delta(g: int, key: String) -> int:
	if key == "filter" or key == "heat" or key == "food":
		match g:
			3: return -1
			0: return 2 if key == "filter" else 1
	return 0


## 일당 보정
static func wage_delta(g: int) -> int:
	return 2 if g == 3 else (-2 if g == 0 else 0)


## 판정 없이 가만히 있어도 되는 시간(초)
static func idle_seconds(level: int) -> float:
	return 40.0 - 8.0 * level
