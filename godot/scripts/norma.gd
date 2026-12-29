class_name Norma
extends Control
## 옴니코프 제4지부를 총괄하는 AI 「노르마」: 수습 사흘 동안 화면에 나와 업무를 안내함.
## 말투: 신입을 맡은 친절한 직원처럼 이어서 말함 (해요체 + 합니다체). 짧게 끊거나, 끝에 의미심장한 한마디를 붙이지 않음.
## 집안 사정까지 아는 것은 지나가는 말로만 드러냄 (따님 기침 · 필터).
## 그림은 images/norma.png (tools/gen_norma.py): 평소 · 눈 감음 · 말함 · 지적

const SHEET := preload("res://images/norma.png")
const CELL := 48

# ---------------------------------------------------------------- 대사
const HELLO := [
	"안녕하세요, [b]04-B[/b] 심사원님. 저는 제4지부 업무를 총괄하는 AI, [b]노르마[/b]라고 합니다.\n\n오늘 첫 출근이시죠? 제4지부에 오신 걸 환영합니다. 앞으로 잘 부탁드려요.",
	"전에 인쇄소에서 일하셨다고 들었어요. 글 보는 일은 익숙하실 테니까 금방 적응하실 거예요.\n\n의자가 좀 높으실 텐데, 그건 조절이 안 돼서요. 다들 처음에는 불편해하시다가 며칠 지나면 괜찮다고 하시더라고요.",
	"그럼 하시는 일부터 설명해 드릴게요.\n\n시민들이 쓴 글은 게시되기 전에 전부 이 화면으로 들어와요. 읽어 보시고 규정에 맞으면 [b]승인[/b], 안 맞으면 [b]기각[/b]을 누르시면 됩니다.",
	"하루에 %d건씩 보시게 되고, 맞게 처리하실 때마다 $2가 붙어요. 일당 $%d는 따로 나갑니다.\n\n처음 사흘은 [color=#dbb66d]수습 기간[/color]이라 틀리셔도 경고나 벌금이 없으니까, 편하게 해 보세요.",
	"하시다 보면 헷갈리는 게 있을 텐데, 그때그때 제가 옆에서 알려 드릴게요.\n\n아, 마침 첫 글이 들어왔네요. 바로 시작해 볼까요?",
]
const DAY2 := "안녕하세요, 04-B 심사원님. 잘 주무셨어요?\n\n어제는 %d건 중에 %d건을 맞게 처리하셨어요. "
const DAY2_GOOD := "첫날에 이 정도면 정말 잘하신 거예요. 옆자리 04-C 심사원님은 한참 걸리셨거든요."
const DAY2_BAD := "첫날에는 다들 많이 헷갈려 하시니까 너무 신경 쓰지 마세요."
const DAY2_FILTER := "어젯밤에는 따님 기침이 좀 덜하던데, 다행이에요."
const DAY2_NO_FILTER := "그런데 어젯밤에 댁 필터가 꺼져 있더라고요. 따님 기침이 심하던데, 오늘은 꼭 사 가세요."
const DAY3 := "벌써 사흘째네요. 수습은 오늘까지입니다.\n\n지금까지 %d건 중에 %d건을 맞게 처리하셨어요. 오늘은 새로 알려 드릴 게 하나 있는데, 어렵지는 않아요."
const DAY3_RESCUED := "참, 어제 해열제 글은 경고 한 장이랑 $8이 나갔어요. 그 건은 수습이어도 제가 빼 드릴 수가 없더라고요."
const DAY3_REFUSED := "참, 어제 해열제 구하시던 분이 밤에 글을 또 올리셨어요. 그건 야간조에서 기각했습니다."
const TO_BRIEF := "\n\n그럼 오늘 지침부터 보실까요?"
const GRADUATE := [
	"사흘 동안 고생 많으셨어요. 오늘부로 정식 심사원이 되셨습니다. 축하드려요.\n\n[color=#dbb66d]내일부터는 틀리시면 경고가 쌓이고, 정해진 횟수를 넘으면 벌금이 나갑니다.[/color] 그러니까 조금만 더 꼼꼼히 봐 주세요.",
	"[b]혹시 헷갈리시면 이 순서로 보세요[/b]\n1. 배급품 불만이면 고발\n2. 마지막 문장이 다르면 기각\n3. 주소와 구역이 다르면 기각\n4. 금지어가 있으면 기각\n\n저장은 Esc 메뉴에서 하실 수 있어요.",
	"제가 알려 드리는 건 여기까지예요. 내일부터는 포스 감사관님이 심사원님 판정을 직접 확인하실 거예요.\n\n그럼, 앞으로의 실적을 기대하겠습니다.",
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
