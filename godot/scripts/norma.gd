class_name Norma
extends Control
## 옴니코프 제4지부를 총괄하는 AI 「노르마」: 수습 사흘 동안 화면에 나와 업무를 안내함.
## 말투: 늘 정중하고 친절함. 다만 모르는 것이 없고, 규정 바깥의 일에는 관심이 없음.
## 그림은 images/norma.png (tools/gen_norma.py): 평소 · 눈 감음 · 말함 · 지적

const SHEET := preload("res://images/norma.png")
const CELL := 48

# ---------------------------------------------------------------- 대사
const HELLO := [
	"안녕하십니까, [b]04-B[/b] 심사원님.\n\n옴니코프 제4지부 총괄 AI, [b]노르마[/b]입니다. 이 건물의 출입문과 조명, 급여, 그리고 지금 보고 계신 단말기를 맡고 있습니다.",
	"첫 출근을 환영합니다. 4분 일찍 오셨더군요.\n\n인쇄소에서 활자를 다루셨다고 들었습니다. 눈이 빠른 분은 여기서 오래 일하십니다. 의자가 높은 것은 압니다. 규정 높이입니다.",
	"하실 일은 간단합니다.\n\n시민이 쓴 글은 게시되기 전에 모두 이 화면을 거칩니다. 규정에 맞으면 [b]승인[/b], 어긋나면 [b]기각[/b]입니다. 딱한 사정이 적힌 글도 있을 겁니다. 사정에 관한 규정은 없습니다.",
	"하루 %d건입니다. 맞힌 건마다 $2, 일당은 $%d입니다.\n\n처음 사흘은 [color=#dbb66d]수습 기간[/color]이라 틀려도 경고와 벌금이 없습니다. 나흘째부터는 있습니다.",
	"처음에는 제가 옆에서 알려 드리겠습니다. 질문은 받지 않습니다. 답은 대개 규정집에 있습니다.\n\n마침 첫 글이 들어왔습니다.",
]
const DAY2 := "좋은 아침입니다, 04-B.\n\n어제는 %d건 중 %d건을 맞히셨습니다. "
const DAY2_GOOD := "옆자리 04-C 심사원보다 높습니다."
const DAY2_BAD := "첫날은 대개 그렇습니다. 오늘은 규정이 하나 더 늘어납니다."
const DAY2_FILTER := "\n\n댁의 필터는 밤새 잘 돌았습니다. 리나 양은 기침을 두 번 했습니다."
const DAY2_NO_FILTER := "\n\n어젯밤 댁의 필터는 돌지 않았습니다. 리나 양은 기침을 서른한 번 했습니다."
const DAY3 := "사흘째입니다, 04-B. 수습은 오늘까지입니다.\n\n지금까지 %d건 중 %d건을 맞히셨습니다. 메모도 꼼꼼히 하시더군요. 읽지는 않았습니다."
const DAY3_RESCUED := "\n\n어제 해열제 글을 승인하셨더군요. 오타는 저도 봤습니다. 그 건의 경고와 $8은 수습 중에도 예외가 없습니다."
const DAY3_REFUSED := "\n\n어제 해열제 글은 내보내지 않으셨습니다. 규정대로입니다. 같은 글이 밤에 두 번 더 올라왔습니다."
const GRADUATE := [
	"사흘 동안 수고하셨습니다, 04-B. 오늘부로 정식 심사원입니다.\n\n[color=#dbb66d]이제 틀리면 경고가 쌓이고, 정해진 횟수를 넘으면 벌금이 붙습니다.[/color] 벌금은 알아서 빠져나가니 따로 내실 필요는 없습니다.",
	"[b]헷갈릴 때 보는 순서[/b]\n1. 배급품 불만이면 고발\n2. 마지막 문장이 다르면 기각\n3. 주소와 구역이 다르면 기각\n4. 금지어가 있으면 기각\n\n저장은 Esc 메뉴에 있습니다.",
	"제 안내는 여기까지입니다. 내일부터는 감사관 포스가 심사원님 판정을 직접 봅니다. 저는 하던 대로 보고 있겠습니다.\n\n앞으로의 실적을 기대하겠습니다.",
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
