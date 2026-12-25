class_name Endings
## 엔딩 15종: 어떤 엔딩이 나올지 정하고, 엔딩 기록(수집)에 쓰는 정보.
## 문자열은 한국어 원문이며 화면에 쓸 때 UI.t 로 번역함. 본문의 %s · %d 는 pick() 이 채움.

const REEDUCATION_WARNINGS := 15

## 엔딩 기록에서 못 본 상태로도 힌트를 보여 주는 엔딩 (나머지는 ????)
const OPEN_HINTS := ["normal", "filter"]

## 화면(엔딩 기록) 순서. fail: 근무 계약이 중간에 끝나는 엔딩 · hidden: 찾기 전에는 칸 자체가 가려진 히든 엔딩
const LIST := [
	{"id": "ink", "title": "등사기 당번", "hint": "알 수 없는 번호를 끝까지 믿고 고발 기록을 지운다",
		"text": "기록을 지운 게 들켰다. 감사일 아침에 출근하니 04-B에 다른 사람이 앉아 있었다. 뒤도 안 보고 나왔다.\n\n지금은 구역 4 지하에서 활자를 뽑는다. 여덟 달을 쉬었더니 손이 느리다. 필터는 잉크 사람들이 어디서 구해 왔다. 리나는 새 이름이 더 예쁘다고 한다."},
	{"id": "nextissue", "title": "다음 호는 같은 골목에서", "hint": "알 수 없는 번호를 끝까지 돕는다",
		"text": "계속 심사원으로 일한다. 낮에는 규정대로 하고, 가끔 한 건씩 놓친다. 실수로 처리된다.\n\n우편함에 종이가 한 장 와 있었다. ‘잉크 제4호’. 맨 밑에 작게 ‘04-B 님, 이번 호는 오타 없음’이라고 찍혀 있다.\n두 번 읽고 태웠다."},
	{"id": "eye", "title": "감사관 보좌", "hint": "연락망과 옛 동료를 모두 신고한다",
		"text": "연락망도 에즈라도 내가 신고했다. 보스가 어깨를 두드렸다. “다음 달부터 감사관 보좌입니다.”\n\n새 사무실에는 창문이 있다. 이제 렌즈는 내가 돌린다. 조종기가 책상 서랍에 있다. 리나 필터는 제일 비싼 걸로 바꿨다. 리나가 요즘은 학교 얘기를 안 한다."},
	{"id": "correction", "title": "기록 정정반", "hint": "정확도 95% 이상, 경고 2회 이하로 근무를 마친다",
		"text": "정확도 %d%%. 기록 정정반으로 승진했다. 첫 일감은 여덟 달 전 구역 4 신문이다.\n\n‘인쇄소 한빛, 폐업’이라는 줄이 있었다. 지침대로 지우고 ‘해당 업소 없음’이라고 썼다. 점심 전에 끝났다."},
	{"id": "drawing", "title": "냉장고 옆 그림", "hint": "리나의 부탁을 세 번 이상 들어주고, 건강하게 근무를 마친다",
		"text": "마지막 근무를 마치고 오니 리나가 그림을 줬다. 초록 지붕 아래 둘이 서 있다. 이번에는 내 얼굴도 있다. 전에는 맨날 뒤통수였다.\n\n벽 단말기에서 안 보이는 자리를 찾아서 붙였다. 냉장고 옆이 딱 맞았다."},
	{"id": "warmth", "title": "한 명은 약, 한 명은 고발", "hint": "규정을 어겨 아이를 돕고, 고발도 한다",
		"text": "아이는 약을 받았다. 배급 빵 얘기를 쓴 사람은 내가 고발했다. 둘은 같은 주소였다.\n\n이번 달 필터 값은 된다. 영수증을 정리하다가 그 주소를 또 봤다. 101.57.20."},
	{"id": "exception", "title": "작은 예외", "hint": "규정을 어겨 아이를 돕는다",
		"text": "경고장 한 장, 개인 부담금 영수증 한 장. 약을 보낸 기록은 그게 다다.\n\n집에 오니 리나가 물었다. “오늘은 무슨 글 읽었어?”\n아픈 애가 있었는데 약을 받았다고 했다. 리나는 다행이라고 하고 밥을 더 달라고 했다."},
	{"id": "loyal", "title": "이상 없음", "hint": "지침대로 고발하며 근무를 마친다",
		"text": "보고서는 한 번에 통과됐다. 감사 의견란에는 ‘이상 없음’이라고만 적혀 있었다.\n\n퇴근길에 한빛 앞을 지났다. 유리창에 마지막 신문이 아직 붙어 있는데 햇빛에 바래서 제목도 안 보인다. 부고란이 있던 면이다."},
	{"id": "handtomouth", "title": "본전", "hint": "지갑에 $10도 남기지 못하고 근무를 마친다",
		"text": "마지막 일당까지 받고 지갑에 남은 돈은 %s.\n\n옴니코프가 재계약서를 내밀었다. 조건은 같은데 글씨가 더 작다. 서명했다. 내일도 9시 출근이다."},
	{"id": "winter", "title": "늦은 필터", "hint": "리나의 건강이 30% 이하인 채로 근무를 마친다",
		"text": "근무는 다 채웠다. 필터와 저녁을 너무 많이 걸렀다. 리나의 건강은 %d%%.\n\n정산금으로 새 필터를 샀다. 의사는 이번에는 3분보다 오래 봤다. 봄까지는 학교를 쉬어야 한다고 했다."},
	{"id": "normal", "title": "정상 작동", "hint": "별일 없이 근무를 마친다",
		"text": "%d일을 채웠다. 기록부가 세 권 나왔는데 첫 권은 벌써 창고로 갔다.\n\n리나 기침은 좀 줄었다. 나는 활자 대신 버튼을 누른다. 손톱은 깨끗하다."},
	{"id": "filter", "fail": true, "title": "필터가 멈췄다", "hint": "리나의 건강이 0%가 된다",
		"text": "필터를 살 돈이 없었다. 리나는 밤새 기침을 했다. 건강 %d%%.\n\n아침에 결근한다고 연락했더니 단말기가 결근 사유를 고르라고 했다. 목록에 맞는 게 없었다."},
	{"id": "frozen", "fail": true, "title": "계정 동결", "hint": "크레딧이 마이너스가 된다",
		"text": "잔액이 마이너스가 되자 사원증이 안 찍혔다. 경비가 사물함 짐을 봉투에 담아 줬다.\n\n필터 자격도 오늘까지다. 집에 있는 건 내일이면 다 쓴다."},
	{"id": "evicted", "fail": true, "title": "방을 비워 주십시오", "hint": "집세를 두 번 연속 밀린다",
		"text": "집세를 두 번 밀렸다. 집주인 하그로브가 미안하다면서 열쇠를 받아 갔다.\n\n필터 상자, 담요 두 장, 리나 크레파스. 손수레 하나에 다 실렸다. 회사에서는 주소가 없는 직원은 쓸 수 없다고 했다."},
	{"id": "reeducation", "fail": true, "title": "재교육 대상", "hint": "경고를 15회 쌓는다",
		"text": "경고 %d회. 사물함에 통지서가 있었다. ‘재교육 과정 입소, 기간 미정’. 감사관 보스 서명이 있다.\n\n리나는 구호 시설로 간다고 한다. 입소하는 날 정어 사전을 한 권씩 나눠 줬다. 작년 판보다 얇다."},
	# ---------------------------------------------------------------- 히든 엔딩
	{"id": "flawless", "hidden": true, "title": "오차 없음", "hint": "단 한 번도 틀리지 않는다",
		"text": "판정 %d건, 오답 0건. 감사 부서가 기록을 세 번 다시 봤다.\n\n보스가 물었다. “어떻게 한 번을 안 틀립니까?” 칭찬인 줄 알았는데 받아 적고 있었다. 다음 날 04-B에 자동 심사기가 들어왔다. 내 기록으로 학습시켰다고 한다."},
	{"id": "silent", "hidden": true, "title": "고발 0건", "hint": "끝까지 한 명도 고발하지 않는다",
		"text": "한 명도 고발하지 않았다. 경고장이 많아서 서랍이 안 닫힌다.\n\n마지막 날 사물함에 쪽지가 있었다. ‘저 아직 배급소 다녀요. 고맙습니다.’ 이름은 없다. 누군지 짐작 가는 사람이 열 명쯤 된다."},
	{"id": "warmroom", "hidden": true, "title": "우리 집은 부자", "hint": "아무것도 거르지 않고 리나의 부탁을 모두 들어준다",
		"text": "필터, 난방, 끼니, 집세. 한 번도 안 밀렸다. 리나가 사 달라는 것도 다 사 줬다. 지갑에는 늘 동전뿐이었다.\n\n마지막 날 밤에 리나가 배를 두드리면서 말했다. “우리 집 부자지?”\n그렇다고 했다."},
]


const FILTER_UNBOUGHT := "돈이 없던 건 아니다. 필터를 미룬 날이 너무 많았다. 리나는 밤새 기침을 했다. 건강 %d%%.\n\n아침에 결근한다고 연락했더니 단말기가 결근 사유를 고르라고 했다. 목록에 맞는 게 없었다."


static func by_id(id: String) -> Dictionary:
	for e in LIST:
		if e.id == id:
			return e
	return LIST[0]


## 기본 엔딩 수 (히든 제외)
static func main_count() -> int:
	var n := 0
	for e in LIST:
		if not e.get("hidden", false):
			n += 1
	return n


static func index_of(id: String) -> int:
	for i in LIST.size():
		if LIST[i].id == id:
			return i
	return -1


## 근무가 끝났을 때 나올 엔딩 (위에서부터 먼저 맞는 것)
static func pick(state: Dictionary, game_over: bool) -> String:
	var hp: int = int(state.daughter_health)
	if game_over:
		if state.get("evicted", false):
			return "evicted"
		if state.get("reeducated", false):
			return "reeducation"
		if hp <= 0:
			return "filter"
		return "frozen"
	var judged: int = int(state.judged)
	var acc := 0.0 if judged == 0 else 100.0 * int(state.accurate) / judged
	# 히든 엔딩이 먼저
	if judged >= 90 and int(state.accurate) >= judged and int(state.warnings) == 0:
		return "flawless"
	if judged >= 60 and int(state.reports_filed) == 0 and not state.get("resist_reported", false):
		return "silent"
	if int(state.get("wishes_total", 0)) >= 3 and int(state.get("wishes_granted", 0)) >= int(state.get("wishes_total", 0)) \
			and int(state.get("meals_skipped", 0)) == 0 and int(state.get("cold_nights", 0)) == 0 \
			and int(state.get("filter_skipped", 0)) == 0 and int(state.get("rent_late", 0)) == 0 and hp > 0:
		return "warmroom"
	if state.get("resist_wiped", false):
		return "ink"
	if state.get("resist_helped", false):
		return "nextissue"
	if state.get("resist_reported", false) and state.get("ezra_reported", false):
		return "eye"
	if hp <= 30:
		return "winter"
	if state.get("rescued_child", false) and int(state.reports_filed) > 0:
		return "warmth"
	if state.get("rescued_child", false):
		return "exception"
	if int(state.cash) < 10:
		return "handtomouth"
	if int(state.get("wishes_granted", 0)) >= 3 and hp >= 70:
		return "drawing"
	if acc >= 95.0 and int(state.warnings) <= 2 and judged >= 30:
		return "correction"
	if int(state.reports_filed) > 0:
		return "loyal"
	return "normal"
