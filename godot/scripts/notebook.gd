class_name Notebook
extends RefCounted
## 수사 수첩(메모.txt): 중요한 단서와 주인공이 오래 마음에 담아 둔 장면을 자동으로 적고,
## 플레이어가 직접 적은 게시물도 모은다. 항목은 state.notes 에 저장된다.
## 문구는 한국어 원문 (화면에서 UI.t 로 번역).
## cat: clue(단서) · impression(인상) · mine(직접 적음)

const CATS := {"clue": "단서", "impression": "인상", "mine": "직접 적음"}

## 게시물 id → 한 건짜리 기록 (처음 볼 때 자동으로 적힘)
const POST_NOTES := {
	"D2-004": {"cat": "clue", "title": "약을 구하는 부모 · June Cole",
		"body": "열 살 딸의 열병. 승인하면 경고와 비용이 따른다. 이름과 IP(101.57.20)를 적어 둔다. 이 사람을 앞으로 또 보게 될 것 같다."},
	"D3-003": {"cat": "clue", "title": "같은 IP, 같은 사람 · June Cole",
		"body": "또 101.57.20. 이번엔 곰팡이 핀 배급 빵 이야기다. 규정 04대로라면 고발해야 한다. 아이에게 줄 빵이 상했다는 말이, 이 나라에서는 고발감이다."},
	"D3-013": {"cat": "clue", "title": "‘처형된 친구’ · 다음 파업",
		"body": "June Cole이 처형된 친구를 기억해 달라고 썼다. 파업은 끝나지 않았다. 누가 다음 차례인지 아직 모른다. IP는 같은 101.57.20."},
	"S04-EZRA": {"cat": "clue", "title": "옛 동료 Ezra Hale의 글",
		"body": "인쇄소 ‘한빛’에서 함께 일하던 Ezra. 안부 같지만 ‘활자를 고르자’는 말은 그냥 안부가 아닌 것 같다. 접속 IP 412.33.07 (구역 4)."},
	"S06-INK": {"cat": "clue", "title": "지하 소식지 ‘잉크’ 제3호",
		"body": "발행인 기록이 Ezra와 일치한다. ‘줄어든 빵만큼 우리의 말도 줄어든다.’ 접속 IP가 407.81.22로 바뀌었다. 같은 구역 안에서 접속 위치를 옮기고 있다."},
	"S06-NET": {"cat": "clue", "title": "‘연락망 안내’ · R. Vale",
		"body": "‘우리 조직은 아직 살아 있습니다.’ 알 수 없는 번호가 말한 바로 그 글이다. 모임 장소는 ‘늘 그 골목’. 잉크와 이어져 있다."},
	"S08-MARA": {"cat": "clue", "title": "‘오빠를 찾습니다’ · Mara Hale",
		"body": "Ezra의 여동생. 오빠가 어젯밤 집 앞에서 연행되었다. 연행 시각과 내 판정 사이의 간격을 계산하고 싶지 않다."},
	"S08-LAST": {"cat": "clue", "title": "‘마지막 호’ · IP가 잊혀지지 않는다",
		"body": "접속 IP는 218.40.66. 412 → 407 → 218, 위치가 매번 바뀐다. ‘원망하지 않아.’ 그 문장이 잊혀지지 않는다. 그는 내가 거기 앉아 있다는 걸 알고 있다."},
	"C43": {"cat": "impression", "title": "석 달째 없는 설탕",
		"body": "생일 케이크를 그림으로 그려 주겠다는 문장. 리나의 생일에 나는 무엇을 줄 수 있을까."},
	"C48": {"cat": "impression", "title": "군대 간 손자의 편지",
		"body": "‘밥을 잘 먹는다, 걱정하지 말라.’ 모든 편지가 같은 문장으로 오는 것 같다. 그 사람은 정말 밥을 먹고 있을까."},
	"C40": {"cat": "clue", "title": "‘파업은 소문입니다’",
		"body": "아무도 묻지 않았는데 먼저 부인하는 글. 부인은 대개 사실의 그림자다. 발전소에 무슨 일이 있었는지 기억해 둔다."},
	"C22": {"cat": "impression", "title": "아이들이 모르는 영화",
		"body": "반체제 인물은 언제나 비참하게 끝났다. 요즘 아이들은 그런 영화가 있었다는 것도 모른다. 지워진 건 인물인가, 영화인가."},
	"C20": {"cat": "impression", "title": "‘폭동 진압 놀이’",
		"body": "아이들이 뉴스로 놀이를 배운다. 리나도 곧 그렇게 될까."},
	"C37": {"cat": "impression", "title": "창가의 참새",
		"body": "빵 부스러기를 남겨 두는 작은 즐거움. 이 도시에서 가장 위험하지 않은 문장이었다. 기각하지 않아도 되는 날은 드물다."},
	"C12": {"cat": "impression", "title": "작업반 개편",
		"body": "‘조직이 개편됩니다.’ 평범한 문장인데, 금지어 하나 때문에 걸린다. 규칙은 문장을 읽지 않고 단어를 읽는다."},
}

## 태그 → 같은 종류의 글을 한 항목으로 모아 적는다 (게시물 제목이 아래에 이어 붙음)
const TAG_NOTES := {
	"unperson": {"cat": "clue", "title": "지워진 이름 · Ezra Hale를 기억하는 이웃들",
		"body": "기록에서 지워진 사람인데, 이웃들은 아직 그의 이름을 쓴다. 우편함에 편지가 쌓이고, 외상 장부에도 남아 있다. 기록은 지울 수 있어도 사람들의 기억은 지울 수 없다."},
	"unperson2": {"cat": "clue", "title": "빈자리 · 04-C의 레나 오스트로바",
		"body": "옆자리 04-C의 동료가 사라졌다. 파란 보온병과 놀이터의 아이만 남았다. 그 아이는 지금 어디서 자고 있을까."},
	"rationComplaint": {"cat": "impression", "title": "줄어드는 배급, 늘어나는 한숨",
		"body": "빵은 상하고, 우유는 묽고, 설탕은 석 달째 없다. 불평하는 글은 전부 같은 방향을 가리킨다. 이 문장들을 내가 기각한다."},
	"war_south": {"cat": "clue", "title": "남부 연맹과의 ‘전쟁’",
		"body": "남부 전선, 규탄 대회, 전쟁 채권. 어느 글이든 적의 이름을 외운 듯이 쓴다. 이 이름을 적어 둔다. 나중에 다시 볼 일이 있을 것 같다."},
	"war_east": {"cat": "clue", "title": "동부 연맹은 ‘언제나 우리의 적이었다’",
		"body": "‘언제나’라는 단어가 이상하다. 내 기억으로는 남부 연맹이 적이던 때가 있었다. 적은 필요에 따라 바뀌고, 사람들은 과거까지 새로 외운다."},
}

## 상황별 기록 (게임 흐름에서 키로 호출)
const EVENT_NOTES := {
	"ezra-reported": {"cat": "impression", "title": "내 손으로 찍은 도장",
		"body": "Ezra의 소식지에 고발 도장을 찍었다. 인쇄소의 잉크 냄새가 손에서 가시지 않는다. 규정대로 했다. 그 말이 이렇게 가벼운 줄 몰랐다."},
	"ezra-spared": {"cat": "impression", "title": "찍지 않은 도장",
		"body": "Ezra의 소식지를 고발하지 않았다. 규정에는 어긋난다. 감사 기록에는 한 줄이 남을 것이다. 그래도 손이 떨리지 않았다."},
	"resist-r1": {"cat": "clue", "title": "알 수 없는 번호의 문자",
		"body": "발신자 불명. 내가 어느 단말기 앞에 앉아 있는지 아는 사람이다. 단말기 안쪽의 누군가거나, 바깥의 누군가다."},
	"resist-helped": {"cat": "impression", "title": "통과시킨 한 글",
		"body": "‘연락망 안내’를 승인했다. 규정상 기각 대상이다. 내가 한 일은 단 한 번의 ‘승인’이지만, 이 단말기의 모든 기록에 남을 것이다."},
	"resist-blocked": {"cat": "impression", "title": "막아 버린 한 글",
		"body": "‘연락망 안내’를 기각했다. 그쪽에서도 곧 알게 될 것이다. 이 방의 누군가가 문을 닫았다는 것을."},
	"inc-ink": {"cat": "clue", "title": "문서 사이에 끼어든 글",
		"body": "검토 문서가 잠깐 다른 글로 바뀌었다. 몇 초 뒤 원래대로 돌아왔다. 처리 기록에는 아무것도 없다. 누군가 이 단말기 안에 들어올 수 있다."},
	"inc-wrong": {"cat": "clue", "title": "이전 사용자에게 온 메시지",
		"body": "04-B를 쓰던 사람에게 집에서 메시지가 온다. 회사는 그런 사람이 없다고 했단다. 나는 그 사람의 의자에 앉아 있다."},
	"inc-arrest": {"cat": "clue", "title": "04-C 앞에서 멈춘 발소리",
		"body": "군홧발이 옆자리에서 멈췄다. 레나를 불렀다. 보온병이 구르는 소리. 나는 화면에서 눈을 떼지 않았다. 뚜껑에 작은 별이 그려진 보온병이다."},
}


## 기록 추가. 이미 있으면 false. extra: ip, pids, day
static func add(state: Dictionary, key: String, cat: String, title: String, body: String, extra := {}) -> bool:
	var notes: Array = state.get("notes", [])
	for n in notes:
		if n.key == key:
			return false
	var e := {"key": key, "day": int(state.get("day", 1)), "cat": cat, "title": title, "body": body}
	e.merge(extra, true)
	notes.append(e)
	state.notes = notes
	return true


static func add_event(state: Dictionary, ev_key: String) -> bool:
	if not EVENT_NOTES.has(ev_key):
		return false
	var d: Dictionary = EVENT_NOTES[ev_key]
	return add(state, "ev:" + ev_key, d.cat, d.title, d.body)


## 게시물을 열었을 때 자동 기록. 새로 적힌 제목(없으면 "")을 돌려줌
## (한 게시물이 개별 단서이면서 묶음 기록에도 들어갈 수 있음)
static func on_post(state: Dictionary, p: Dictionary) -> String:
	var pid := str(p.id)
	var first := ""
	if POST_NOTES.has(pid):
		var d: Dictionary = POST_NOTES[pid]
		if add(state, "p:" + pid, d.cat, d.title, d.body, {"ip": p.ip, "pids": [pid]}):
			first = d.title
	for tag in p.get("tags", []):
		if TAG_NOTES.has(tag):
			var t: Dictionary = TAG_NOTES[tag]
			var notes: Array = state.get("notes", [])
			var found := false
			for n in notes:
				if n.key == "t:" + tag:
					found = true
					var pids: Array = n.get("pids", [])
					if not pids.has(pid):
						pids.append(pid)
						n.pids = pids
					break
			if not found:
				add(state, "t:" + tag, t.cat, t.title, t.body, {"pids": [pid]})
				if first == "":
					first = t.title
	return first


## 직접 적기(핀): 켜져 있으면 지우고 false, 없으면 추가하고 true
static func toggle_pin(state: Dictionary, p: Dictionary) -> bool:
	var key := "m:" + str(p.id)
	var notes: Array = state.get("notes", [])
	for i in notes.size():
		if notes[i].key == key:
			notes.remove_at(i)
			state.notes = notes
			return false
	add(state, key, "mine", "", "", {"ip": p.ip, "pids": [str(p.id)]})
	return true


static func is_pinned(state: Dictionary, p: Dictionary) -> bool:
	for n in state.get("notes", []):
		if n.key == "m:" + str(p.id):
			return true
	return false


## Ezra 의 접속 IP 변화 (기록된 순서대로)
static func ip_trail(state: Dictionary) -> Array:
	var out := []
	for k in ["p:S04-EZRA", "p:S06-INK", "p:S08-LAST"]:
		for n in state.get("notes", []):
			if n.key == k:
				out.append(str(n.ip))
	return out


static func remove(state: Dictionary, key: String) -> void:
	var notes: Array = state.get("notes", [])
	for i in notes.size():
		if notes[i].key == key:
			notes.remove_at(i)
			break
	state.notes = notes
