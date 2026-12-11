class_name Achievements
extends RefCounted
## 업적: 모든 플레이에 걸쳐 user://achievements.cfg 에 기록. 문구는 한국어 원문(화면에서 UI.t 로 번역).

const PATH := "user://achievements.cfg"
const LIST := [
	{"id": "first_report", "title": "첫 고발", "desc": "정확한 고발을 처음으로 했다"},
	{"id": "reporter10", "title": "모범 고발자", "desc": "고발 10건을 누적했다"},
	{"id": "perfect_day", "title": "무결점 근무", "desc": "하루의 모든 판정을 정확히 맞혔다"},
	{"id": "streak10", "title": "숨 쉴 틈 없는 손", "desc": "정확한 판정을 연속 10건 이어 갔다"},
	{"id": "grade_a", "title": "모범 시민", "desc": "시민 등급 A에 도달했다"},
	{"id": "grade_d", "title": "감시 대상", "desc": "시민 등급 D로 떨어졌다"},
	{"id": "meals7", "title": "굶기지 않은 한 주", "desc": "일주일 연속 끼니를 거르지 않았다"},
	{"id": "all_wishes", "title": "작은 부탁들", "desc": "리나의 부탁을 한 번도 거절하지 않았다 (3회 이상)"},
	{"id": "lina5", "title": "집으로 가는 길", "desc": "리나와의 저녁 이야기 5편을 함께했다"},
	{"id": "ink_ally", "title": "작은 틈", "desc": "‘연락망 안내’를 승인해 잉크를 도왔다"},
	{"id": "friend", "title": "옆 단말의 친구", "desc": "민서와 가까워졌다"},
	{"id": "complete", "title": "근무 완료", "desc": "정해진 근무 기간을 끝까지 마쳤다"},
	{"id": "challenge", "title": "더 힘든 길", "desc": "도전 모드로 근무를 마쳤다"},
]

## 새로 달성한 업적 id (게임 화면이 비우면서 알림을 띄움)


static func seen() -> Dictionary:
	var cf := ConfigFile.new()
	var out := {}
	if cf.load(PATH) == OK and cf.has_section("done"):
		for k in cf.get_section_keys("done"):
			out[k] = str(cf.get_value("done", k))
	return out


static func info(id: String) -> Dictionary:
	for a in LIST:
		if a.id == id:
			return a
	return {}


## 처음 달성이면 true
static func unlock(id: String) -> bool:
	var cf := ConfigFile.new()
	cf.load(PATH)
	if cf.has_section_key("done", id):
		return false
	var now := Time.get_datetime_dict_from_system()
	cf.set_value("done", id, "%04d.%02d.%02d" % [now.year, now.month, now.day])
	cf.save(PATH)
	# 스팀 연동 시 여기서 Steam.setAchievement(id) 호출 (게임 안에는 업적 화면이 없음)
	return true


static func on_grade(g: int, _state: Dictionary) -> void:
	if g == 3:
		unlock("grade_a")
	elif g == 0:
		unlock("grade_d")
