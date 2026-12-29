class_name Norma
extends Control
## 옴니코프 제4지부를 총괄하는 AI 「노르마」: 수습 사흘 동안 화면에 나와 업무를 안내함.
## 말투: 사람이 아니라 시스템. 조회 결과 · 수치 · 지시만 합니다체로 말함. 위로 · 잡담 · 농담 · 감상은 넣지 않음.
## 무서움은 아무렇지 않게 읽어 주는 개인 정보(인사 기록 · 자택 상태)에서 나옴.
## 그림은 images/norma.png (tools/gen_norma.py): 평소 · 눈 감음 · 말함 · 지적

const SHEET := preload("res://images/norma.png")
const CELL := 48

# ---------------------------------------------------------------- 대사
const HELLO := [
	"심사원 [b]04-B[/b], 출근을 확인했습니다.\n\n저는 옴니코프 제4지부 총괄 AI [b]노르마[/b]입니다.\n첫 근무를 환영합니다.",
	"인사 기록을 조회했습니다.\n\n이전 직장: 인쇄소 ‘한빛’ (폐업)\n부양가족: 딸 1명\n배정 단말기: 04-B\n\n업무 수행이 가능한 것으로 확인되었습니다.",
	"업무를 설명합니다.\n\n시민이 작성한 글은 게시되기 전에 이 단말기로 전송됩니다. 글을 규정과 대조하십시오. 위반이 없으면 [b]승인[/b], 위반이 있으면 [b]기각[/b]을 선택하십시오.",
	"1일 할당량: %d건\n정답 수당: 건당 $2\n일당: $%d\n\n1일차부터 3일차까지는 [color=#dbb66d]수습 기간[/color]입니다. 이 기간의 오답에는 경고와 벌금이 적용되지 않습니다.",
	"지금부터 실습을 진행합니다. 필요한 안내는 화면에 표시됩니다.\n\n첫 번째 글이 접수되었습니다.",
]
const DAY2 := "심사원 04-B, 출근을 확인했습니다.\n\n1일차 처리: %d건\n1일차 정답: %d건\n\n"
const DAY2_GOOD := "제4지부 신입 평균보다 높습니다."
const DAY2_BAD := "제4지부 신입 평균보다 낮습니다. 규정집을 열어 둔 상태로 판정하십시오."
const DAY2_FILTER := "자택 상태를 조회했습니다.\n\n필터: 정상 작동\n딸의 야간 기침: 2회"
const DAY2_NO_FILTER := "자택 상태를 조회했습니다.\n\n필터: 꺼짐 (구매 필요)\n딸의 야간 기침: 31회"
const DAY3 := "심사원 04-B, 출근을 확인했습니다. 수습 기간은 오늘 종료됩니다.\n\n누적 처리: %d건\n누적 정답: %d건\n\n오늘부터 규정 1개와 고발 기능이 추가됩니다."
const DAY3_RESCUED := "2일차 ‘해열제 구합니다’ 승인 건에 경고 1회와 $8이 부과되었습니다. 이 항목은 수습 기간에도 면제되지 않습니다."
const DAY3_REFUSED := "2일차 ‘해열제 구합니다’와 동일한 글이 야간에 2회 접수되었습니다. 모두 기각 처리되었습니다."
const TO_BRIEF := "\n\n오늘의 지침을 표시합니다."
const GRADUATE := [
	"수습 기간이 종료되었습니다.\n심사원 04-B를 정식 심사원으로 등록했습니다.\n\n[color=#dbb66d]다음 근무부터 오답마다 경고가 누적됩니다. 기준 횟수를 넘으면 벌금이 부과됩니다.[/color]",
	"[b]판정 순서[/b]\n1. 배급품 불만: 고발\n2. 마지막 문장 불일치: 기각\n3. 주소와 구역 불일치: 기각\n4. 금지어 포함: 기각\n\n저장은 Esc 메뉴에서 할 수 있습니다.",
	"안내를 종료합니다.\n다음 근무부터 감사관 포스가 판정 기록을 확인합니다.\n\n앞으로의 실적을 기대하겠습니다.",
]

# ---------------------------------------------------------------- 초상
var crop := Rect2(0, 0, CELL, CELL)
var talking := false
var strict := false      # 틀린 곳을 짚을 때의 눈
var _talk_left := 0.0
var _t := 0.0
var _blink := 2.5
var _frame := 0


## zoom 배로 또렷하게. head: 얼굴만
func setup(zoom: int, head := false) -> Norma:
	if head:
		crop = Rect2(10, 8, 28, 28)
	custom_minimum_size = crop.size * zoom
	size = custom_minimum_size
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


## 잠깐 말하는 입 모양
func speak(seconds: float) -> void:
	_talk_left = seconds


func _process(delta: float) -> void:
	_t += delta
	_talk_left = maxf(0.0, _talk_left - delta)
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(2.8, 5.5)
	var f := 0
	if (talking or _talk_left > 0.0) and fmod(_t, 0.24) < 0.12:
		f = 2
	elif strict:
		f = 3
	elif _blink < 0.0:
		f = 1
	if f != _frame:
		_frame = f
		queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(SHEET, Rect2(Vector2.ZERO, size), Rect2(crop.position + Vector2(_frame * CELL, 0), crop.size))
	draw_rect(Rect2(Vector2.ZERO, size), Color("47785a"), false, 1.0)
