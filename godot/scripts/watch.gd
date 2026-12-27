class_name Watch
extends Control
## 근무 화면의 감시 연출: 상시 녹화 표시 · 마우스를 따라오는 조준틀 · 감시 렌즈(시선 추적) ·
## 판정 행동 기록(소요 시간 평가) · 감사관 접속 알림. 게임 규칙에는 영향을 주지 않는 순수 연출.
## 문구는 한국어 원문 → UI.t 로 번역.

const RED := Color("e0503f")
const GREEN := Color("a7cf82")

const IDLE_LOGS := [
	"▸ 입력 기록 중 · 시선 · 클릭 · 판독 시간",
	"▸ 열람 문서 %s건 · 판정 패턴 분석 중",
	"▸ 호흡 간격 정상 · 자리 이탈 없음",
	"▸ 단말기 04-B · 감시국 서버로 전송 중",
]

var clock_ref: Label                 # 단말기 시계 (타임코드에 사용)
var foot: Label                      # 하단 좌측 감시 로그
var rec_label: Label
var lens_pos := Vector2.ZERO         # 렌즈 중심 (화면 좌표, 매 프레임 갱신)
var t := 0.0
var track := Vector2.ZERO            # 부드럽게 따라오는 조준 위치
var flash := 0.0                     # 판정 직후 렌즈 번쩍임
var auditor_t := 0.0                 # 감사관 접속 남은 시간
var auditor_name := ""
var banner: Label
var case_start := 0.0
var times: Array = []                # 판독~판정 소요 시간 기록
var log_t := 0.0
var log_i := 0
var judged_n := 0
var next_audit := 7
var _blink := true


func _ready() -> void:
	rec_label = UI.label(self, "", 14, Color("2d2a22"), 0.74, 0.945, 0.885, 1.0, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	rec_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	foot = UI.label(self, "", 14, Color("4a463a"), 0.415, 0.945, 0.735, 1.0, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	foot.autowrap_mode = TextServer.AUTOWRAP_OFF
	foot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.text = "●  TERMINAL 04-B · INTERNAL NETWORK"
	foot.add_theme_color_override("font_color", Color("4a463a"))
	banner = UI.label(self, "", 13, Color("ffe3dc"), 0.0, 0.0, 1.0, 0.03, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	banner.add_theme_stylebox_override("normal", UI.box(Color(0.55, 0.14, 0.1, 0.82)))
	banner.visible = false


var level := 0   # 감시 강도 0~3 (시민 등급이 낮을수록 높음)


func _timecode() -> String:
	var s := int(t)
	var f := int(fmod(t, 1.0) * 24.0)
	return "%02d:%02d:%02d:%02d" % [9 + s / 3600, (s / 60) % 60, s % 60, f]


## 새 문서가 열릴 때: 판독 시간 측정 시작
func begin_case() -> void:
	case_start = t


## 판정이 내려질 때: 소요 시간을 기록 · 평가해 로그에 띄움. 감사관 접속 시점을 정함.
func judged(action_label: String, correct: bool, day: int) -> void:
	var sec := t - case_start
	times.append(sec)
	judged_n += 1
	flash = 1.0
	var avg := 0.0
	for x in times:
		avg += x
	avg /= times.size()
	var verdict: String
	if sec < 2.5:
		verdict = UI.t("판독 시간 부족 · 점검 대상")
	elif sec > 30.0:
		verdict = UI.t("지연 · 처리 속도 하위 구간")
	elif not correct:
		verdict = UI.t("판정 오류 · 감사 기록에 첨부")
	else:
		verdict = UI.t("정상 범위")
	_say("▸ #%02d · %s · %.1fs · %s" % [judged_n, action_label, sec, verdict], not correct)
	if day >= 2 and (judged_n >= next_audit or (not correct and judged_n > 2 and randf() < 0.25 + 0.1 * level)):
		next_audit = judged_n + maxi(3, randi_range(7, 11) - level * 2)
		call_deferred("audit", day)


func audit(day: int) -> void:
	var names := ["K. 하웰", "J. 세로", "3팀", "GUARDIAN"]
	auditor_name = names[randi() % names.size()]
	auditor_t = 5.5
	banner.visible = true
	banner.text = UI.t("감사관 %s 접속 · 실시간 확인 중") % auditor_name
	Sfx.play("static", -10.0)
	Crt.glitch_burst(0.25, 0.2, false)
	_say("▸ " + UI.t("감사관 %s 접속 · 열람 화면 공유 시작") % auditor_name, true)


func _say(text: String, alert := false) -> void:
	foot.text = text
	foot.add_theme_color_override("font_color", Color("a22f1f") if alert else Color("3d5a3a"))
	log_t = 0.0


func _process(delta: float) -> void:
	t += delta
	log_t += delta
	flash = maxf(0.0, flash - delta * 2.5)
	if auditor_t > 0.0:
		auditor_t -= delta
		if auditor_t <= 0.0:
			banner.visible = false
			_say("▸ " + UI.t("감사관 접속 종료 · 열람 기록 저장됨"))
	elif log_t > 9.0:
		log_t = 0.0
		log_i = (log_i + 1) % IDLE_LOGS.size()
		var s: String = UI.t(IDLE_LOGS[log_i])
		if s.contains("%s"):
			s = s % str(maxi(judged_n, 1))
		foot.text = s
		foot.add_theme_color_override("font_color", Color("4a463a"))
	_blink = fmod(t, 1.2) < 0.7
	var tc := "      REC  " + _timecode()
	if tc != rec_label.text:
		rec_label.text = tc
	var mp := get_local_mouse_position()
	track = track.lerp(mp, clampf(delta * 9.0, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	var sz := size
	var s := sz.y / 720.0
	var alert := auditor_t > 0.0
	var pulse := 0.5 + 0.5 * sin(t * 6.0)
	# 화면 모서리 카메라 프레임
	var col := Color(RED, 0.55 + 0.35 * pulse) if alert else Color(GREEN, 0.28)
	var m := 12.0 * s
	var L := 34.0 * s
	var w := 2.0 if alert else 1.5
	for c in [[Vector2(m, m), 1, 1], [Vector2(sz.x - m, m), -1, 1], [Vector2(m, sz.y - m), 1, -1], [Vector2(sz.x - m, sz.y - m), -1, -1]]:
		var p: Vector2 = c[0]
		draw_line(p, p + Vector2(L * c[1], 0), col, w)
		draw_line(p, p + Vector2(0, L * c[2]), col, w)
	if alert:
		var a := 0.07 + 0.05 * pulse
		draw_rect(Rect2(0, 0, sz.x, 5), Color(RED, a * 6.0))
		draw_rect(Rect2(0, sz.y - 5, sz.x, 5), Color(RED, a * 6.0))
		draw_rect(Rect2(0, 0, 5, sz.y), Color(RED, a * 6.0))
		draw_rect(Rect2(sz.x - 5, 0, 5, sz.y), Color(RED, a * 6.0))
	# 녹화 점
	var bar_h := sz.y * 0.085
	var rec_x := sz.x * 0.74 + 9.0
	draw_circle(Vector2(rec_x, sz.y * 0.9725), 5.0 * s, Color(RED, 1.0 if _blink else 0.18))
	# 감시 렌즈: 마우스 쪽을 바라보는 붉은 눈
	lens_pos = Vector2(sz.x * 0.91, sz.y * 0.9725)
	var R := 11.0 * s
	var open := 1.0 - (0.85 * flash if flash > 0.0 else 0.0)
	draw_circle(lens_pos, R + 3.0, Color(RED, 0.10 + (0.25 if alert else 0.0) + flash * 0.3))
	draw_arc(lens_pos, R, 0, TAU, 32, Color(0.55, 0.57, 0.52), 2.0)
	draw_circle(lens_pos, R - 2.0, Color(0.14, 0.04, 0.035))
	var dir := (get_local_mouse_position() - lens_pos)
	var off := dir.normalized() * minf(dir.length() / 120.0, 1.0) * (R * 0.45)
	draw_circle(lens_pos + off, (R * 0.55) * open + 1.0, Color(RED, 0.9 if not alert else 1.0))
	draw_circle(lens_pos + off, R * 0.2, Color(0.1, 0.0, 0.0))
	draw_circle(lens_pos + off + Vector2(-2, -2), 1.6, Color(1, 1, 1, 0.65))
	# 마우스를 따라오는 조준틀 (밝은 종이 · 어두운 창 어디서나 보이게 검은 윤곽을 먼저 그림)
	var tp := track
	if tp.y < sz.y * 0.94 and tp.x > 0 and tp.x < sz.x:
		var r := 17.0 + 2.0 * sin(t * 3.0)
		var tc := Color(RED, 0.95) if alert else Color(GREEN.lightened(0.25), 0.9)
		for pass_i in 2:
			var c_line := Color(0.03, 0.05, 0.04, 0.75) if pass_i == 0 else tc
			var c_w := 4.0 if pass_i == 0 else 2.0
			var ext := 1.0 if pass_i == 0 else 0.0
			for c in [[1, 1], [-1, 1], [1, -1], [-1, -1]]:
				var q := tp + Vector2(r * c[0], r * c[1])
				draw_line(q + Vector2(ext * c[0], 0), q + Vector2(-(7 + ext) * c[0], 0), c_line, c_w)
				draw_line(q + Vector2(0, ext * c[1]), q + Vector2(0, -(7 + ext) * c[1]), c_line, c_w)
