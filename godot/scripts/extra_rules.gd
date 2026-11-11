class_name ExtraRules
extends RefCounted
## 오타 외의 검열 규정 (언어와 무관한 요소만 사용: 사용자 ID · 첨부 사진 · IP 숫자)
## 판정은 언제나 원본 데이터로 계산하므로 영어 · 일본어에서도 정답이 같습니다.

const WATCH_FROM := 5    # 규정 05 감시 대상 명단 → 고발
const IMAGE_FROM := 6    # 규정 06 금지 이미지 → 기각
const RELAY_FROM := 8    # 규정 07 미승인 중계소 → 기각

const RULES := [
	{"no": 5, "from": WATCH_FROM, "title": "감시 대상 명단",
		"body": "오늘의 감시 대상: [b]%s[/b]\n게시자 ID가 명단에 있으면 내용과 상관없이 [b]고발(F)[/b]합니다."},
	{"no": 6, "from": IMAGE_FROM, "title": "금지 이미지",
		"body": "첨부 사진에 [b]집회 · 시위 장면[/b](붉은 현수막과 군중)이나 [b]전단[/b]이 찍혀 있으면 기각합니다. 본문에 문제가 없어도 마찬가지입니다."},
	{"no": 7, "from": RELAY_FROM, "title": "미승인 중계소",
		"body": "오늘 차단된 중계소: [b]%s[/b]\nIP 두 번째 묶음이 이 번호이면 기각합니다. 예) 401.[b]13[/b].88 → 중계소 13"},
	{"no": 8, "from": 7, "title": "전황 정정",
		"body": "연방은 [b]%s[/b]과 전쟁 중입니다. 언제나 그래 왔습니다.\n[b]%s[/b]을 적국으로 부르는 글은 정정 전의 기록이므로 기각합니다."},
	{"no": 9, "from": 9, "title": "존재하지 않는 인물",
		"body": "기록에서 삭제된 인물: [b]%s[/b]\n이 인물을 언급하는 글은 내용과 상관없이 기각합니다. 그런 사람은 존재한 적이 없습니다."},
]


## 그날의 감시 대상 ID 3개: 그날 게시물 중 2명 + 오늘 오지 않는 1명
## (거주 정보 · 지역 소식 글의 게시자 중에서 골라, 승인할 글이 줄지 않게 함)
static func watchlist(day: int, posts: Array) -> Array:
	if day < WATCH_FROM or posts.is_empty():
		return []
	var cands := []
	for i in posts.size():
		if i % 5 == 1 or i % 5 == 3:
			cands.append(str(posts[i].author))
	var out := []
	for k in 2:
		var id: String = cands[(day * 7 + k * 5) % cands.size()]
		if not id in out:
			out.append(id)
	out.append("USR-%04d" % (1000 + (day * 389 + 77) % 9000))
	return out


## 차단 중계소 2개: 하나는 그날 실제로 쓰인 중계소(최소 한 번은 걸리게), 하나는 무작위
static func relays(day: int, posts: Array = []) -> Array:
	if day < RELAY_FROM:
		return []
	var a := (day * 7) % 90 + 10
	if posts.size() > 0:
		a = relay_of(str(posts[(day * 5 + 2) % posts.size()].ip))
	var b := (day * 13 + 5) % 90 + 10
	if b == a:
		b = (b + 11) % 90 + 10
	return [a, b]


static func relay_of(ip: String) -> int:
	var parts := ip.split(".")
	return int(parts[1]) if parts.size() > 1 else -1


## 첨부 사진 종류 (""이면 없음). 집회 사진은 6일차부터 일부 부처 게시글에 붙음
static func attachment(p: Dictionary, day: int) -> String:
	var pic := PixelArt.pick(str(p.title), str(p.content))
	if pic == "flyer":
		return pic
	var id := str(p.get("id", ""))
	if day >= IMAGE_FROM and id.length() == 7 and id.begins_with("D"):
		var idx := int(id.substr(4, 3)) - 1
		if idx % 5 == 0 and absi(hash(id)) % 4 == 0:
			return "rally"
	return pic


static func banned_image(pic: String) -> bool:
	return pic == "rally" or pic == "flyer"


## 4일차 이후 거주 정보 글의 절반은 IP 구역이 맞도록 고쳐 승인할 글을 늘림 (IP 숫자만 바꿈 · 언어 무관)
static func rebalance(data: Dictionary) -> void:
	for d in range(3, data.days.size()):
		var day := d + 1
		var posts: Array = data.days[d].posts
		for i in posts.size():
			if i % 5 == 1 and (day + i) % 2 == 0:
				var p: Dictionary = posts[i]
				var ip := str(p.ip)
				p.ip = str(int(p.sector)) + ip.substr(1)
