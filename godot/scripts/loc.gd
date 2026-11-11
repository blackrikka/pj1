extends Node
## 언어 설정 (자동 로드). 한국어가 원본이며, 영어 · 일본어는 data/lang/<code>.json 에서 읽습니다.
## - 화면 문구: 한국어 원문을 키로 TranslationServer 에 등록 → UI.t("원문") 으로 번역
## - 게임 데이터: 판정은 언제나 한국어 원본으로 계산하고, 화면에는 번역본을 보여 줌

signal language_changed

const LANGS := [["ko", "한국어"], ["en", "English"], ["ja", "日本語"]]

var lang := "ko"
var pack := {}            # 현재 언어의 데이터 (한국어면 빈 사전)
var _packs := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for code in ["en", "ja"]:
		var f := FileAccess.open("res://data/lang/%s.json" % code, FileAccess.READ)
		if f == null:
			continue
		var d = JSON.parse_string(f.get_as_text())
		if typeof(d) != TYPE_DICTIONARY:
			continue
		_packs[code] = d
		var tr := Translation.new()
		tr.locale = code
		var ui: Dictionary = d.get("ui", {})
		for k in ui:
			if str(ui[k]) != "":
				tr.add_message(k, ui[k])
		TranslationServer.add_translation(tr)
	set_language(Settings.language, false)


func set_language(code: String, notify := true) -> void:
	if code != "ko" and not _packs.has(code):
		code = "ko"
	lang = code
	pack = _packs.get(code, {})
	TranslationServer.set_locale(code)
	UI.use_language_fonts(code)
	if notify:
		language_changed.emit()


func is_ko() -> bool:
	return pack.is_empty()


# ---------------------------------------------------------------- 게임 데이터 보기
func day_view(day: int, canon: Dictionary) -> Dictionary:
	if is_ko() or day < 1 or day > pack.days.size():
		return canon
	return pack.days[day - 1]


func post_view(p: Dictionary) -> Dictionary:
	if is_ko() or p.is_empty():
		return p
	var v = pack.posts.get(str(p.get("id", "")))
	if v == null:
		return p
	var out := p.duplicate()
	for k in ["title", "content", "category"]:
		if v.has(k):
			out[k] = v[k]
	return out


func event_view(i: int, canon: Dictionary) -> Dictionary:
	if is_ko() or i < 0 or i >= pack.events.size():
		return canon
	return pack.events[i]


func slogan(canon: Dictionary) -> String:
	return canon.slogan if is_ko() else pack.slogan


func slogan_lead() -> String:
	return "오늘의" if is_ko() else pack.slogan_lead


func forbidden(canon: Dictionary) -> Array:
	return canon.forbiddenWords if is_ko() else pack.forbiddenWords


func ration_words() -> Array:
	return ["배급"] if is_ko() else pack.ration_words


## 대소문자 무시 여부를 반영해 단어가 처음 나오는 위치
func find_word(text: String, w: String, from := 0) -> int:
	if not is_ko() and pack.get("case_insensitive", false):
		return text.to_lower().find(w.to_lower(), from)
	return text.find(w, from)


## 본문 속 단어를 bbcode 로 감쌈 (원래 글자 그대로 유지)
func mark(text: String, w: String, open: String, close: String) -> String:
	var out := ""
	var pos := 0
	while true:
		var i := find_word(text, w, pos)
		if i == -1:
			break
		out += text.substr(pos, i - pos) + open + text.substr(i, w.length()) + close
		pos = i + w.length()
	return out + text.substr(pos)
