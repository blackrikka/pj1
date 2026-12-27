extends Node
## 저장 슬롯 관리 (자동 로드). 자동 저장 1칸 + 수동 슬롯 3칸.

const SLOTS := ["auto", "1", "2", "3"]
const MANUAL_SLOTS := ["1", "2", "3"]
const VERSION := 3
const INT_KEYS := ["version", "day", "index", "cash", "warnings", "daughter_health", "earned_today",
	"reports_filed", "events_seen", "last_event_index", "judged", "accurate", "campaign_days", "cscore", "friend", "lina_count"]
const DIFF_LABEL := {"easy": "쉬움", "medium": "중간", "hard": "어려움"}

## 장면 전환 시 게임 장면이 읽어 갈 값
var pending_state = null   # 불러온 상태 Dictionary
var pending_new = null     # {difficulty, campaign_days, tutorial}


func _path(slot: String) -> String:
	return "user://save_%s.json" % slot


func slot_name(slot: String) -> String:
	return UI.t("자동 저장") if slot == "auto" else UI.t("슬롯 ") + slot


func write(slot: String, state: Dictionary) -> bool:
	# 옆 파일에 다 쓴 뒤 바꿔 끼움: 쓰는 도중에 꺼져도 앞 기록이 깨지지 않음
	var tmp := _path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	var now := Time.get_datetime_dict_from_system()
	var meta := {
		"day": state.day, "campaign_days": state.campaign_days, "difficulty": state.difficulty,
		"cash": state.cash, "health": state.daughter_health, "index": state.index,
		"tutorial": state.tutorial and state.day <= 3,
		"completed": state.completed, "failed": state.failed,
		"saved_at": "%04d.%02d.%02d %02d:%02d" % [now.year, now.month, now.day, now.hour, now.minute],
		"saved_unix": Time.get_unix_time_from_system(),
	}
	f.store_string(JSON.stringify({"version": VERSION, "meta": meta, "state": state}))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(_path(slot))) == OK


func _read_raw(slot: String):
	if not FileAccess.file_exists(_path(slot)):
		return null
	var f := FileAccess.open(_path(slot), FileAccess.READ)
	if f == null:
		return null
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or int(d.get("version", 0)) != VERSION:
		return null
	return d


func meta(slot: String) -> Dictionary:
	var d = _read_raw(slot)
	return d.meta if d != null else {}


func read(slot: String):
	var d = _read_raw(slot)
	if d == null:
		return null
	var s: Dictionary = d.state
	for k in INT_KEYS:
		if s.has(k):
			s[k] = int(s[k])
	for e in s.get("entries_today", []):
		e.index = int(e.index)
	# JSON 은 숫자를 실수로 돌려주므로 정수로 맞춤 (안 하면 `5 in [5.0]` 이 거짓이 됨)
	if s.has("lina_seen"):
		s.lina_seen = s.lina_seen.map(func(x): return int(x))
	return s


func delete(slot: String) -> void:
	if FileAccess.file_exists(_path(slot)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path(slot)))


## 이어하기 대상: 끝나지 않은 기록 중 가장 최근 것
func latest_continuable() -> String:
	var best := ""
	var best_t := -1.0
	for slot in SLOTS:
		var m := meta(slot)
		if m.is_empty() or m.get("completed", false) or m.get("failed", false):
			continue
		if float(m.get("saved_unix", 0)) > best_t:
			best_t = float(m.get("saved_unix", 0))
			best = slot
	return best


func describe(m: Dictionary) -> String:
	var s := UI.t("DAY %02d/%02d · %s · $%d · 가족 건강 %d%%") % [int(m.day), int(m.campaign_days), UI.t(DIFF_LABEL.get(m.difficulty, "?")), int(m.cash), int(m.health)]
	if m.get("tutorial", false):
		s += UI.t(" · 수습 기간")
	if m.get("completed", false):
		s += UI.t(" · 근무 완료")
	elif m.get("failed", false):
		s += UI.t(" · 계약 종료")
	return s


# ---------------------------------------------------------------- 엔딩 기록 (저장 슬롯과 별개 · 모든 플레이에 걸쳐 유지)
const ENDINGS_PATH := "user://endings.cfg"


## 엔딩을 기록함. 처음 본 엔딩이면 true
func unlock_ending(id: String) -> bool:
	var cf := ConfigFile.new()
	cf.load(ENDINGS_PATH)
	if cf.has_section_key("endings", id):
		return false
	var now := Time.get_datetime_dict_from_system()
	cf.set_value("endings", id, "%04d.%02d.%02d" % [now.year, now.month, now.day])
	cf.save(ENDINGS_PATH)
	return true


## {엔딩 id: 처음 본 날짜}
func endings_seen() -> Dictionary:
	var cf := ConfigFile.new()
	var out := {}
	if cf.load(ENDINGS_PATH) == OK and cf.has_section("endings"):
		for k in cf.get_section_keys("endings"):
			out[k] = str(cf.get_value("endings", k))
	return out


# ---------------------------------------------------------------- 사용자 서명 (모든 플레이에서 공통)
const SIGNATURE_PATH := "user://signature.json"


## 지금 하는 근무의 서명 (state.signature). 새 게임은 빈 채로 시작하고, 기록을 불러오면 그 기록의 서명이 돌아옴
var active_signature := {}


## 근무를 시작하거나 불러올 때 한 번 호출
func use_signature(state: Dictionary, loaded: bool) -> void:
	if loaded and not state.has("signature") and state.get("sig_seen", false):
		# 서명을 따로 저장하던 예전 기록: 그 서명을 기록 안으로 옮김
		state.signature = _signature_file()
	active_signature = _parse_signature(state.get("signature", {}))


## {aspect, strokes: [PackedVector2Array]} · 없으면 빈 Dictionary
func signature() -> Dictionary:
	return active_signature


func _signature_file() -> Dictionary:
	if not FileAccess.file_exists(SIGNATURE_PATH):
		return {}
	var f := FileAccess.open(SIGNATURE_PATH, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if not _parse_signature(d).is_empty() else {}


func _parse_signature(d) -> Dictionary:
	if typeof(d) != TYPE_DICTIONARY or not d.has("strokes") or not d.has("aspect"):
		return {}
	var strokes := []
	for st in d.strokes:
		var arr := PackedVector2Array()
		for p in st:
			arr.append(Vector2(float(p[0]), float(p[1])))
		if arr.size() > 0:
			strokes.append(arr)
	if strokes.is_empty():
		return {}
	return {"aspect": maxf(float(d.aspect), 0.2), "strokes": strokes}


## SignaturePad.export_signature() 결과를 이 근무의 서명으로 정함 (기록과 함께 저장됨)
func set_signature(state: Dictionary, sig: Dictionary) -> void:
	state.signature = sig
	active_signature = _parse_signature(sig)
