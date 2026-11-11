class_name World
## 세계관: 유니타스 연방 (모티브: 조지 오웰 『1984』 — 이름과 문구는 이 게임만의 것)
## - 수호자: 아무도 본 적 없는 지도자. 거리마다 초상, 단말기마다 렌즈
## - 정어(正語) 사전: 해마다 단어가 지워짐. 금지어는 그 일부
## - 끝나지 않는 전쟁: 적이 바뀌면 과거 기록도 ‘정정’됨
## - 기록 정정: 사라진 사람은 처음부터 없던 사람이 됨
## 문자열은 한국어 원문이며 화면에 쓸 때 UI.t 로 번역함.

const TRIAD := "“침묵은 안전이다 · 망각은 평화다 · 감시는 사랑이다”"
const WATCHING := "   |   ● 관찰 중"
const IDLE_WARNING := "단말기 04-B · 화면에서 눈을 떼지 마십시오. 시선 기록은 보관됩니다."
const IDLE_SECONDS := 40.0

## 날짜별 국가 공문 [보낸 이, 제목, 본문]
const STATE_MAIL := {
	3: ["수호자 공보실", "오늘의 수호자 말씀",
		"“나는 너희를 본다. 그러므로 너희는 혼자가 아니다.”\n\n이 말씀은 오늘 하루 모든 단말기 바탕에 표시됩니다. 단말기의 렌즈를 가리는 행위는 근무 태만으로 기록됩니다."],
	5: ["정어 위원회", "정어 사전 제11판 배포",
		"정어 사전 제11판이 배포되었습니다. 이번 판에서는 [b]214개[/b]의 단어가 삭제되었습니다.\n쓰지 않는 단어는 곧 떠오르지 않게 됩니다. 그것이 사전의 목적입니다.\n\n규정집의 금지어는 사전에서 지워진 단어의 일부일 뿐입니다."],
	7: ["전쟁 정보부", "전황 정정 공지",
		"연방은 [b]동부 연맹[/b]과 전쟁 중입니다. 연방은 언제나 동부 연맹과 전쟁 중이었습니다.\n\n남부 연맹은 우리의 오랜 동맹국입니다. ‘남부 연맹과의 전쟁’을 언급한 과거 기록은 모두 인쇄 오류이며, 기록 정정반이 처리하고 있습니다."],
	9: ["기록 정정반", "기록 정정 지시 · 열람 후 파기",
		"구역 4 등록 시민 [b]USR-4417[/b]에 관한 모든 기록은 오류로 판명되었습니다.\n해당 번호는 발급된 적이 없으며, 해당 인물은 존재한 적이 없습니다.\n\n이 지시를 기억할 필요는 없습니다."],
	12: ["전쟁 정보부", "전황 정정 공지",
		"연방은 [b]남부 연맹[/b]과 전쟁 중입니다. 연방은 언제나 남부 연맹과 전쟁 중이었습니다.\n\n동부 연맹은 우리의 오랜 동맹국입니다. 지난 기록의 오류는 이미 정정되었습니다."],
	16: ["정어 위원회", "정어 사전 제12판 예고",
		"다음 판에서는 ‘어제’라는 단어의 쓰임이 정리됩니다.\n어제에 대한 기록은 기록 정정반이 관리합니다. 시민은 오늘만 기억하면 됩니다."],
}

## 퇴근 후 장면 (날짜별 덧붙임)
const EVENING := {
	7: "저녁 뉴스는 전쟁 상대가 바뀌었다고 말하지 않습니다. 처음부터 그랬다고 말할 뿐입니다.\n\n리나의 교과서 지도에서 남부 연맹을 칠하던 붉은색이, 하룻밤 사이 동부 연맹으로 옮겨 가 있습니다.",
	9: "리나가 묻습니다. “에즈라 아저씨는 이제 안 와?”\n\n당신은 대답합니다. “그런 사람은 없었어.”\n리나는 잠시 당신을 보다가 고개를 끄덕입니다. 일곱 살도 이 나라의 규칙은 압니다.",
	12: "리나의 교과서 지도가 또 바뀌었습니다. 이번에는 아무도 그 사실을 말하지 않습니다. 리나도, 당신도.",
}
const EVENING_GENERIC := [
	"저녁 7시, 모든 집의 스피커에서 ‘규탄 방송’이 흘러나옵니다. 벽 너머 이웃들이 함께 소리칩니다.\n당신도 소리칩니다. 소리치지 않는 집은 기록되니까요.",
	"복도 끝 집의 문에 봉인 테이프가 붙었습니다. 어제까지 인사하던 이웃입니다.\n오늘 아침 배급 명단에서 그 집의 번호가 빠져 있었습니다. 아무도 묻지 않습니다.",
	"골목마다 수호자의 초상이 걸려 있습니다. 어느 쪽으로 걸어도 그 눈은 당신을 따라옵니다.\n당신은 그 눈을 마주 보지 않는 법을 이미 배웠습니다.",
]
const ENDING_TAIL := "\n\n퇴근길 모퉁이에서 수호자의 초상이 오늘도 당신을 내려다봅니다. 단말기의 붉은 렌즈는 당신이 떠난 뒤에도 꺼지지 않습니다."

# ---------------------------------------------------------------- 규정 08 · 09 (판정은 태그로: 언어와 무관)
const WAR_FROM := 7        # 규정 08 전황 정정: 7일차에 적이 남부 → 동부, 12일차에 다시 남부
const WAR_BACK := 12
const UNPERSON_FROM := 9   # 규정 09 존재하지 않는 인물
const ENEMY_NAME := {"south": "남부 연맹", "east": "동부 연맹"}
const UNPERSON := "Ezra Hale (USR-4417)"


## 그날 연방의 적국
static func enemy(day: int) -> String:
	return "east" if day >= WAR_FROM and day < WAR_BACK else "south"


## 정정되어 이제 ‘틀린 과거’가 된 적국 (규정이 없으면 "")
static func outdated_enemy(day: int) -> String:
	if day < WAR_FROM:
		return ""
	return "south" if enemy(day) == "east" else "east"


## 이 글이 규정 08 위반인가: 옛 적국을 적으로 부름
static func breaks_war(p: Dictionary, day: int) -> bool:
	var old := outdated_enemy(day)
	return old != "" and ("war_" + old) in p.get("tags", [])


static func breaks_unperson(p: Dictionary, day: int) -> bool:
	return day >= UNPERSON_FROM and "unperson" in p.get("tags", [])


## 그날 그 순번에 끼워 넣을 세계관 게시물 ID ("" 이면 없음)
## 5~6일차: 남부 연맹을 적이라 부르는 글(아직 정답은 승인) / 7일차부터: 현재 적국 글 하나 + 옛 적국 글 하나
## 9일차부터: 지워진 인물을 언급하는 글 하나
static func injected(day: int, index: int) -> String:
	if index == 2 and day >= 5:
		var side := "south" if day < WAR_FROM else (enemy(day) if day % 2 == 0 else outdated_enemy(day))
		return "%s-%d" % ["WS" if side == "south" else "WE", day % 6 + 1]
	if index == 11 and day >= WAR_FROM:
		var side2 := outdated_enemy(day) if day % 2 == 0 else enemy(day)
		return "%s-%d" % ["WS" if side2 == "south" else "WE", (day + 3) % 6 + 1]
	if index == 13 and day >= UNPERSON_FROM:
		return "WU-%d" % (day % 6 + 1)
	return ""
