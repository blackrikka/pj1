class_name Norma
extends Control
## 옴니코프 제4지부를 총괄하는 AI 「노르마」: 수습 사흘 동안 화면에 나와 업무를 안내함.
## 말투: 말하지 않고 출력함. "항목: 값" 한 줄씩. 문장은 첫 환영과 마지막 인사, 두 번뿐.
## 무서움은 아무렇지 않게 찍히는 개인 정보(인사 기록 · 자택 상태)에서 나옴.
## 그림은 images/norma.png (tools/gen_norma.py): 평소 · 눈 감음 · 말함 · 지적

const SHEET := preload("res://images/norma.png")
const CELL := 48

# ---------------------------------------------------------------- 대사
const HELLO := [
	"식별: 심사원 [b]04-B[/b]\n출근: 08:56 확인\n관리: 제4지부 총괄 AI [b]노르마[/b]\n\n첫 근무를 환영합니다.",
	"인사 기록 조회 완료\n\n이전 직장: 인쇄소 ‘한빛’ (폐업)\n부양가족: 딸 1명 (7세)\n배정 단말기: 04-B\n근무 적합 여부: 적합",
	"업무 내용 출력\n\n대상: 게시되기 전의 시민 글\n작업: 규정과 대조\n위반이 없으면: [b]승인[/b]\n위반이 있으면: [b]기각[/b]",
	"근무 조건 출력\n\n할당량: 하루 %d건\n정답: 건당 $2\n일당: $%d\n[color=#dbb66d]수습 기간[/color]: 3일 (오답에 경고와 벌금 없음)",
	"실습 모드 시작\n안내 표시: 켜짐\n\n첫 번째 글 수신",
]
const DAY2 := "식별: 심사원 04-B\n출근: 08:57 확인\n\n1일차 처리: %d건\n1일차 정답: %d건\n"
const DAY2_GOOD := "신입 평균 대비: 높음"
const DAY2_BAD := "신입 평균 대비: 낮음\n권장: 규정집을 열어 두고 판정"
const DAY2_FILTER := "자택 상태 조회 완료\n\n필터: 정상\n딸의 야간 기침: 2회"
const DAY2_NO_FILTER := "자택 상태 조회 완료\n\n필터: 꺼짐\n딸의 야간 기침: 31회\n권장: 필터 구매"
const DAY3 := "식별: 심사원 04-B\n출근: 08:57 확인\n수습 기간: 오늘 종료\n\n누적 처리: %d건\n누적 정답: %d건\n추가 항목: 규정 1개, 고발 기능"
const DAY3_RESCUED := "2일차 기록 조회 완료\n\n대상: ‘해열제 구합니다’\n판정: 승인 (규정 위반)\n부과: 경고 1회, $8 (면제 불가)"
const DAY3_REFUSED := "2일차 기록 조회 완료\n\n대상: ‘해열제 구합니다’\n야간 재접수: 2회\n처리: 모두 기각"
const TO_BRIEF := "\n\n오늘의 지침 출력"
const GRADUATE := [
	"수습 기간 종료\n등록: 정식 심사원 04-B\n\n[color=#dbb66d]다음 근무부터 적용\n오답: 경고 누적\n기준 횟수를 넘으면: 벌금[/color]",
	"[b]판정 순서[/b]\n1. 배급품 불만: 고발\n2. 마지막 문장 불일치: 기각\n3. 주소와 구역 불일치: 기각\n4. 금지어 있음: 기각\n\n저장: Esc 메뉴",
	"실습 모드 종료\n안내 표시: 꺼짐\n다음 근무부터 판정 검토: 감사관 포스\n\n앞으로의 실적을 기대하겠습니다.",
]

# ---------------------------------------------------------------- 초상
var crop := Rect2(0, 0, CELL, CELL)
var talking := false     # 글이 찍히는 중
var strict := false      # 틀린 곳을 짚을 때의 눈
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


func _process(delta: float) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(2.8, 5.5)
	var f := 0
	if strict:   # 입은 움직이지 않음 (2번 그림은 쓰지 않음)
		f = 3
	elif _blink < 0.0:
		f = 1
	if f != _frame:
		_frame = f
		queue_redraw()


func _draw() -> void:
	draw_texture_rect_region(SHEET, Rect2(Vector2.ZERO, size), Rect2(crop.position + Vector2(_frame * CELL, 0), crop.size))
	draw_rect(Rect2(Vector2.ZERO, size), Color("47785a"), false, 1.0)
