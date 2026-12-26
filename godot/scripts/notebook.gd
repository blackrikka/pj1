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
		"body": "딸이 열 살인데 열병. 승인하면 경고에 돈까지 나간다. June Cole, IP 101.57.20. 일단 적어 둔다."},
	"D3-003": {"cat": "clue", "title": "같은 IP, 같은 사람 · June Cole",
		"body": "또 101.57.20. 배급 빵에 곰팡이가 피었다고 한다. 규정 04면 고발이다. 애 먹일 빵 얘기인데."},
	"D3-013": {"cat": "clue", "title": "‘처형된 친구’, 다음 파업",
		"body": "June Cole이 친구 부고를 올렸다. 다음 파업 때 자리를 비워 두겠다고 했다. ‘다음’이 있다는 얘기다. IP는 또 101.57.20."},
	"S04-EZRA": {"cat": "clue", "title": "옛 동료 Ezra Hale의 글",
		"body": "한빛에서 같이 일한 Ezra. 활자 얘기를 왜 여기다 쓰나. 나 보라고 쓴 건가. IP 412.33.07, 구역 4."},
	"S06-INK": {"cat": "clue", "title": "지하 소식지 ‘잉크’ 제3호",
		"body": "발행인이 Ezra로 나온다. 빵 무게를 직접 재서 실었다. IP가 407.81.22로 바뀌었다. 아직 구역 4 안이다."},
	"S06-NET": {"cat": "clue", "title": "‘연락망 안내’, R. Vale",
		"body": "그 번호가 말한 글이 이거다. 모이는 곳은 ‘늘 그 골목’. 인쇄소 골목 말고는 떠오르는 데가 없다."},
	"S08-MARA": {"cat": "clue", "title": "‘오빠를 찾습니다’, Mara Hale",
		"body": "Ezra 동생. 어젯밤에 집 앞에서 끌려갔다고 한다. 내가 고발을 누른 게 이틀 전이다."},
	"S08-LAST": {"cat": "clue", "title": "‘마지막 호’",
		"body": "IP 218.40.66. 412, 407, 이제 218. 이번엔 구역 4도 아니다. 내가 여기 앉아 있는 걸 알고 썼다."},
	"C43": {"cat": "impression", "title": "설탕이 석 달째 안 나온다",
		"body": "케이크를 그림으로 그려 준다고 한다. 리나 생일은 20일 지나서다. 설탕 좀 구해 둬야 한다."},
	"C48": {"cat": "impression", "title": "군대 간 손자 편지",
		"body": "‘밥 잘 먹는다, 걱정 마라.’ 지난주에 본 다른 편지도 똑같은 문장이었다."},
	"C40": {"cat": "clue", "title": "‘파업은 소문입니다’",
		"body": "파업 얘기는 이 글 보고 처음 알았다. 발전소에 뭐가 있긴 있었나 보다."},
	"C22": {"cat": "impression", "title": "요즘 애들은 모르는 영화",
		"body": "나도 그 영화 봤다. 제목이 기억나서 자료실에서 찾아봤는데 목록에 없다."},
	"C20": {"cat": "impression", "title": "‘폭동 진압 놀이’",
		"body": "리나도 놀이터에서 이거 하고 노나. 물어보니 자기는 맨날 진압당하는 쪽이라고 한다."},
	"C37": {"cat": "impression", "title": "창가의 참새",
		"body": "IP 때문에 기각했다. 빵 부스러기를 새한테 준다는 글이었다."},
	"C12": {"cat": "impression", "title": "작업반 개편",
		"body": "작업반 조직이 바뀐다는 공지인데 ‘조직’이 들어가서 걸렸다. 이거 쓴 사람은 뭐가 문제인지 모를 거다."},
}

## 태그 → 같은 종류의 글을 한 항목으로 모아 적는다 (게시물 제목이 아래에 이어 붙음)
const TAG_NOTES := {
	"unperson": {"cat": "clue", "title": "지워진 이름, Ezra Hale",
		"body": "기록에는 없는 사람인데 이웃들은 아직 이름을 쓴다. 외상값도 그대로 있다. 한빛 앞 가게면 나도 아는 데다."},
	"unperson2": {"cat": "clue", "title": "04-C, 레나 오스트로바",
		"body": "레나 자리가 비었다. 파란 보온병은 경비실에 있고, 아이는 사흘째 놀이터에 있다고 한다. 데리러 갈 사람이 없는 거다."},
	"rationComplaint": {"cat": "impression", "title": "배급 불만 모음",
		"body": "상한 빵, 물 탄 우유, 석 달째 안 나오는 설탕. 우리 집에 온 것도 똑같다. 이걸 내가 고발한다."},
	"war_south": {"cat": "clue", "title": "적국: 남부 연맹",
		"body": "규탄 대회, 전쟁 채권, 방공 훈련. 지금 적은 남부 연맹이다. 날짜도 같이 적어 둔다."},
	"war_east": {"cat": "clue", "title": "적국: 동부 연맹 (‘언제나’)",
		"body": "언제나 적이었다고 한다. 며칠 전에 적어 둔 메모에는 남부 연맹이라고 되어 있다. 내 글씨가 맞다."},
}

## 상황별 기록 (게임 흐름에서 키로 호출)
const EVENT_NOTES := {
	"ezra-reported": {"cat": "impression", "title": "Ezra를 고발했다",
		"body": "소식지에 고발을 눌렀다. 규정대로다. 점심은 안 넘어가서 남겼다."},
	"ezra-spared": {"cat": "impression", "title": "Ezra를 고발 안 했다",
		"body": "소식지를 그냥 넘겼다. 경고 한 장. 누가 물으면 잘못 눌렀다고 할 생각이다."},
	"resist-r1": {"cat": "clue", "title": "알 수 없는 번호의 문자",
		"body": "모르는 번호인데 내 단말기 번호를 안다. 인쇄소 다닌 것도 안다. 회사 사람인가?"},
	"resist-helped": {"cat": "impression", "title": "연락망 글, 승인함",
		"body": "‘조직’이 들어가서 기각할 글인데 승인했다. 손이 먼저 나갔다. 기록에는 남는다."},
	"resist-blocked": {"cat": "impression", "title": "연락망 글, 기각함",
		"body": "규정대로 기각했다. 그 번호에서 답이 오면 뭐라고 하지."},
	"inc-ink": {"cat": "clue", "title": "중간에 끼어든 글",
		"body": "보던 문서가 3초쯤 다른 글로 바뀌었다가 돌아왔다. 처리 기록에는 없다. 바깥에서 이 단말기를 건드릴 수 있다는 얘기다."},
	"inc-wrong": {"cat": "clue", "title": "이전 사용자에게 온 메시지",
		"body": "04-B를 쓰던 사람 집에서 메시지가 왔다. 회사에서는 그런 직원이 없다고 했단다. 의자 높이가 안 맞던 게 그래서였다."},
	"inc-arrest": {"cat": "clue", "title": "레나를 데려갔다",
		"body": "군화 신은 사람 둘이 04-C 앞에 섰다. 잠깐이면 된다고 했다. 보온병이 굴러와서 내 발에 닿았다. 줍지 않았다."},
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


## 불러온 저장의 자동 기록을 지금 문장으로 맞춤 (저장에는 적은 당시의 한국어 원문이 들어 있어, 문장을 고치면 번역이 안 붙음)
static func refresh(state: Dictionary) -> void:
	for n in state.get("notes", []):
		var key := str(n.get("key", ""))
		var id := key.substr(key.find(":") + 1)
		var src: Dictionary = {"p": POST_NOTES, "t": TAG_NOTES, "ev": EVENT_NOTES}.get(key.get_slice(":", 0), {})
		if src.has(id):
			n.title = src[id].title
			n.body = src[id].body
		elif key.begins_with("voss:"):
			n.title = "감사관 포스의 메모"
	for m in state.get("inbox", []):
		if str(m.get("id", "")).ends_with("-voss"):
			m.from = "감사관 포스"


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
