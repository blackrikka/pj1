class_name Endings
## 엔딩 15종: 어떤 엔딩이 나올지 정하고, 엔딩 기록(수집)에 쓰는 정보.
## 문자열은 한국어 원문이며 화면에 쓸 때 UI.t 로 번역함. 본문의 %s · %d 는 pick() 이 채움.

const REEDUCATION_WARNINGS := 15

## 엔딩 기록에서 못 본 상태로도 힌트를 보여 주는 엔딩 (나머지는 ????)
const OPEN_HINTS := ["normal", "filter"]

## 화면(엔딩 기록) 순서. fail: 근무 계약이 중간에 끝나는 엔딩 · hidden: 찾기 전에는 칸 자체가 가려진 히든 엔딩
const LIST := [
	{"id": "ink", "title": "잉크가 된 사람", "hint": "알 수 없는 번호를 끝까지 믿고, 기록을 지운다",
		"text": "고발 기록을 지운 일은 결국 드러났습니다. 감사일 아침, 단말기 04-B는 다른 사람에게 배정되었습니다.\n\n그날부터 당신의 이름은 어떤 기록에도 없습니다. 하지만 구역 4의 지하실에서는 오늘도 등사기가 돌아가고, 활자를 고르는 손 가운데 하나가 당신의 손입니다. 잉크 사람들이 구해 온 필터가 구석에서 낮게 웅웅거립니다. 리나는 새 이름을 금방 외웠습니다."},
	{"id": "nextissue", "title": "다음 호는 같은 골목에서", "hint": "알 수 없는 번호를 끝까지 돕는다",
		"text": "당신은 심사원으로 남았습니다. 낮에는 규정대로 판정하고, 가끔은 한 줄을 못 본 척합니다.\n\n어느 날 우편함에 얇은 종이 한 장이 꽂혀 있었습니다. ‘잉크 제4호’. 맨 아래에 작은 글씨로: 04-B에게 감사를.\n당신은 그 종이를 다 외운 뒤에 태웁니다."},
	{"id": "eye", "title": "수호자의 눈", "hint": "연락망과 옛 동료를 모두 신고한다",
		"text": "연락망을 신고하고, 옛 동료를 보고서에 올렸습니다. 감사관 보스가 당신의 어깨를 두드립니다. “다음 달부터 감사관 보좌입니다.”\n\n새 사무실의 창은 크고, 렌즈는 더 이상 당신을 향하지 않습니다. 이제 당신이 렌즈 뒤에 앉으니까요. 리나의 필터는 최고급으로 바뀌었습니다. 리나는 요즘 당신에게 말을 잘 걸지 않습니다."},
	{"id": "correction", "title": "기록 정정반", "hint": "정확도 95% 이상, 경고 2회 이하로 근무를 마친다",
		"text": "정확도 %d%%. 옴니코프는 당신을 기록 정정반으로 승진시켰습니다. 첫 업무는 8개월 전 구역 4의 신문 기록을 정리하는 일입니다.\n\n‘인쇄소 한빛 · 폐업’. 당신은 그 줄을 지우고 ‘인쇄소 한빛 · 존재하지 않음’이라고 고쳐 씁니다. 손은 떨리지 않습니다. 이제는."},
	{"id": "drawing", "title": "리나의 그림", "hint": "리나의 부탁을 세 번 이상 들어주고, 건강하게 근무를 마친다",
		"text": "근무 기간 동안 리나의 작은 부탁들을 하나씩 들어주었습니다.\n\n마지막 날 밤, 리나가 그림을 한 장 내밉니다. 초록 지붕 아래 두 사람이 손을 잡고 있습니다. 화면도, 렌즈도 없는 그림입니다. 당신은 그 그림을 단말기가 보이지 않는 쪽 벽에 붙입니다."},
	{"id": "warmth", "title": "틈새로 새어든 온기", "hint": "규정을 어겨 아이를 돕고, 고발도 한다",
		"text": "아이에게 약이 도착했고, 당신은 배급품 불만 게시물을 고발했습니다. 아이 하나의 생명과 한 사람의 죽음이 같은 기록부에 남았습니다. 리나의 필터는 이번 달도 교체할 수 있습니다.\n\n그날 밤, 당신은 오래전 인쇄소에서 맡던 잉크 냄새를 떠올렸습니다."},
	{"id": "exception", "title": "작은 예외", "hint": "규정을 어겨 아이를 돕는다",
		"text": "당신은 규정을 어기고 아이에게 약을 보냈습니다. 공식 기록에는 경고가 남고, 익명의 아이에게는 내일이 남았습니다.\n\n집에 돌아오자 리나가 묻습니다. “오늘은 무슨 글을 읽었어?” 당신은 처음으로 대답할 말을 찾았습니다."},
	{"id": "loyal", "title": "충성의 기록", "hint": "지침대로 고발하며 근무를 마친다",
		"text": "모든 지침을 이행했습니다. 보고서는 승인되었고, 근무 기록은 깨끗합니다. 고발된 사람의 이름은 부고장에만 남았습니다.\n\n퇴근길, 문 닫힌 인쇄소 앞을 지납니다. 유리창에 붙은 마지막 신문은 글자가 바래 더는 읽을 수 없습니다."},
	{"id": "handtomouth", "title": "하루 벌어 하루", "hint": "지갑에 $10도 남기지 못하고 근무를 마친다",
		"text": "마지막 날의 일당을 받고 나니 지갑에는 %s가 남았습니다. 근무 계약이 끝나도 생활은 끝나지 않습니다.\n\n옴니코프가 다음 계약서를 내밉니다. 펜을 잡은 손이 잠깐 멈췄다가, 서명합니다. 내일도 9시까지 출근입니다."},
	{"id": "winter", "title": "기침이 멎지 않는 겨울", "hint": "리나의 건강이 30% 이하인 채로 근무를 마친다",
		"text": "근무는 끝까지 마쳤습니다. 하지만 필터와 끼니를 거른 날이 너무 많았습니다. 리나의 건강은 %d%%.\n\n최종 결산 수당으로 새 필터를 샀지만, 의사는 고개를 젓습니다. “조금만 더 일찍 왔더라면.” 당신은 그 말을 판정할 수 없습니다."},
	{"id": "normal", "title": "정상 작동", "hint": "아무 일도 없었던 것처럼 근무를 마친다",
		"text": "당신은 %d일의 심사를 마쳤습니다. 기록부에는 판정과 수당, 그리고 지나간 사람들의 글이 남아 있습니다.\n\n리나의 기침은 조금 잦아들었습니다. 당신은 글을 퍼뜨리던 손으로, 이제 글을 지우며 살아갑니다."},
	{"id": "filter", "fail": true, "title": "필터가 멈췄습니다", "hint": "리나의 건강이 0%가 된다",
		"text": "크레딧이 부족해 교체 필터를 구하지 못했습니다. 리나의 기침 소리가 밤새 이어졌습니다. 건강은 %d%%까지 떨어졌습니다.\n\n단말기는 아무 일 없다는 듯 다음 판정을 기다립니다."},
	{"id": "frozen", "fail": true, "title": "계정 동결", "hint": "크레딧이 마이너스가 된다",
		"text": "누적 벌금과 생활비로 크레딧이 마이너스가 되었습니다. 옴니코프는 근무 계약을 즉시 종료했습니다.\n\n필터 구매 자격도 함께 사라졌습니다. 다음 달 리나의 필터 값은, 이제 누가 낼까요."},
	{"id": "evicted", "fail": true, "title": "방을 비워 주십시오", "hint": "집세를 두 번 연속 밀린다",
		"text": "집세가 두 번 밀렸습니다. 집주인 하그로브는 미안하다는 말을 세 번 하고, 열쇠를 받아 갔습니다.\n\n필터 상자와 담요 두 장, 리나의 크레파스. 짐은 손수레 하나에 다 들어갔습니다. 옴니코프는 주소지가 없는 직원과 계약을 유지하지 않습니다."},
	{"id": "reeducation", "fail": true, "title": "재교육 대상", "hint": "경고를 15회 쌓는다",
		"text": "경고가 %d회 쌓였습니다. 사물함에 감사관 보스가 직접 서명한 통지서가 들어 있었습니다. ‘재교육 과정 입소 · 기간 미정’.\n\n리나는 구호 시설로 옮겨진다고 합니다. 입소 첫날, 교관이 정어 사전 한 권을 건넵니다. 얇습니다. 작년보다 더."},
	# ---------------------------------------------------------------- 히든 엔딩
	{"id": "flawless", "hidden": true, "title": "오차 없음", "hint": "단 한 번도 틀리지 않는다",
		"text": "판정 %d건, 오답 0건. 감사 부서는 당신의 기록을 세 번이나 다시 검토했습니다.\n\n보스가 말합니다. “사람은 실수를 합니다. 실수하지 않는 사람은 무언가를 숨기고 있거나, 사람이 아니거나.” 다음 날 단말기 04-B에는 새 자동 심사 프로그램이 설치되었습니다. 당신의 자리는 더 이상 필요하지 않습니다. 렌즈는 여전히 켜져 있습니다."},
	{"id": "silent", "hidden": true, "title": "아무도 고발하지 않은 사람", "hint": "끝까지 단 한 사람도 고발하지 않는다",
		"text": "근무 기간 내내 당신은 단 한 사람도 고발하지 않았습니다. 경고장이 서랍을 가득 채웠습니다.\n\n마지막 날, 사물함에 이름 없는 쪽지 한 장이 들어 있었습니다. ‘우리는 당신을 기억합니다.’ 누가 썼는지 당신은 모릅니다. 렌즈도 모릅니다. 그것으로 충분합니다."},
	{"id": "warmroom", "hidden": true, "title": "따뜻한 방", "hint": "한 번도 거르지 않고, 리나의 부탁을 모두 들어준다",
		"text": "근무 기간 내내 필터도 난방도 끼니도 거르지 않았고, 집세도 밀리지 않았고, 리나의 부탁은 모두 들어주었습니다. 그 대가로 지갑은 늘 비어 있었습니다.\n\n마지막 밤, 방은 따뜻하고 리나는 배가 부릅니다. 리나가 잠들기 전에 말합니다. “우리 집은 부자야.” 당신은 그 말을 고쳐 주지 않습니다."},
]


const FILTER_UNBOUGHT := "교체 필터를 사지 않고 넘긴 밤이 너무 많았습니다. 리나의 기침 소리가 밤새 이어졌습니다. 건강은 %d%%까지 떨어졌습니다.\n\n지갑에는 아직 돈이 남아 있습니다. 단말기는 아무 일 없다는 듯 다음 판정을 기다립니다."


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
