extends Control
## THE MODERATOR — 게임 화면.
## 수습 기간(DAY 1~3)은 튜토리얼: 글을 처리하며 직접 눌러 배우는 안내(코치 마크) · 경고/벌금 면제.

const BASE_WAGE := 15
# 체험판: 정식 근무가 이틀뿐이라, 규정에 익숙해지기 전에 벌금으로 끝나지 않도록 조금 낮춤
const DIFFICULTY_BETA := {"label": "체험판", "cash": 42, "fine_from": 4, "fine": 3, "health_loss": 35}
const DIFFICULTIES := {
	"easy": {"label": "쉬움", "cash": 65, "fine_from": 5, "fine": 3, "health_loss": 25},
	"medium": {"label": "중간", "cash": 42, "fine_from": 3, "fine": 5, "health_loss": 35},
	"hard": {"label": "어려움", "cash": 32, "fine_from": 2, "fine": 8, "health_loss": 45},
}
const ACTIONS := ["APPROVE", "REJECT", "REPORT"]
const ACTION_LABEL := {"APPROVE": "승인", "REJECT": "기각", "REPORT": "고발"}
const ACTION_KEY := {"APPROVE": "approve", "REJECT": "reject", "REPORT": "report"}
const FEEDBACK := {
	"approved": ["규정과 일치 · 게시 승인 · 수당 +$2", "이상 없음 · 게시 허가 · +$2", "승인 기록을 보관했습니다 · +$2", "대조 완료, 문제없음 · +$2", "적합 · 게시판에 올립니다 · +$2"],
	"rejected_ok": ["규정 위반 · 게시 차단 · 수당 +$2", "기각했습니다 · 게시물 회수 · +$2", "위반 기록 · 게시 불허 · +$2", "부적합 · 게시자에게 통지 발송 · +$2", "기각 기록을 보관했습니다 · +$2"],
	"reported": ["고발 접수 · 심사 수당 +$2", "검열국으로 보냈습니다 · 보상 +$2", "감사 부서에서 받았습니다 · +$2", "감시 목록에 올렸습니다 · 수당 +$2", "게시자를 추적합니다 · 수당 +$2"],
	"wrong": ["규정 위반 표시 · 경고 +1", "기준 미달 판정 · 경고 +1", "감사 기록에 오답으로 남습니다 · 경고 +1", "규정과 다르게 처리함 · 경고 +1", "재교육 검토 대상에 올랐습니다 · 경고 +1"],
	"rescue": ["긴급 구호 승인 · 개인 크레딧 −$8 · 경고 +1", "규정 위반을 알고 승인함 · −$8 · 경고 +1", "구호 약품을 보냈습니다 · −$8 · 경고 +1"],
	"wrong_report": ["근거 없는 고발 · 경고 +1", "고발 기준에 안 맞음 · 경고 +1", "성급한 고발로 기록함 · 경고 +1"],
}

# ---------------------------------------------------------------- 튜토리얼 대본
# 설명을 먼저 늘어놓지 않고, 글을 처리하다가 필요한 순간에 하나씩 알려 줌.
# 단계 = [대상 영역, 문구, 할 일]. 대상이 "" 이면 화면 중앙. 할 일이 없으면 '다음' 단추.
#   "find:word" · "find:slogan"  본문에서 금지어 · 마지막 문장을 찾아 누름
#   "spot"                       규정에 안 맞는 칸(대상)을 문서에서 찾아 누름
#   "open:rules" · "open:mail"   탭을 직접 엶
#   "memo" · "ledger"            메모.txt · 근무 기록부 줄을 직접 열었다가 닫음
#   "sign"                       승인 서명 등록 (안내를 건너뛰어도 한 번은 거침)
# 안내는 모두 총괄 AI 노르마의 말 (norma.gd). 첫날은 지침 창 대신 노르마의 인사로 시작함
const TUT_GOALS := {
	2: ["필수 문구 확인", "메일함과 메모.txt"],
	3: ["배급품 불만 고발"],
}
# 그날 첫 글이 들어오기 전
const TUT_INTRO := {
	2: [
		["rules", "[b]새 규정 03 필수 문구[/b]\n오늘부터는 모든 글이 [b]“오늘의 질서가 내일의 번영입니다.”[/b]로 끝나야 해요.\n한 글자만 달라도 기각이고 마침표가 빠져도 안 되니까, 끝까지 읽어 주세요."],
	],
	3: [
		["rules", "[b]새 규정 04 배급품 불만[/b]\n배급품이 나쁘다거나 적다고 불평하는 글은 기각 말고 [b]고발(F)[/b]로 처리해 주세요. 다른 위반이 같이 있어도 고발하시면 됩니다."],
		["report", "[b]고발 버튼[/b]\n그래서 오늘부터 고발 버튼도 쓰실 수 있게 해 뒀어요.\n누르시면 감사 부서로 넘어가고, 그 뒤는 그쪽에서 알아서 합니다."],
	],
}
# 게시물별 실습. expect 가 있으면 그 판정을 해야 넘어감. hints 는 위반 지점을 색으로 표시
const TUT_POSTS := {
	"D1-001": {"expect": "APPROVE", "steps": [
		["identity", "[b]주소와 구역[/b]\n먼저 접속 주소를 보세요. 맨 앞 숫자가 글 쓴 사람이 있는 구역이에요. [b]4[/b]01이니까 구역 4겠죠?\n옆에 등록된 구역도 4라서 이 글은 괜찮습니다."],
		["content", "[b]금지어[/b]\n다음은 본문이에요. [b]폭동, 파업, 저항, 반체제, 전복, 조직[/b] 중에 하나라도 들어 있으면 기각하셔야 합니다.\n이 글은 꽃 사 온 얘기라 문제없네요."],
		["", "", "sign"],
		["buttons", "[b]판정[/b]\n걸리는 게 없으니까 [b]승인(A)[/b]을 눌러 주세요.\n방금 하신 서명이 같이 찍힐 거예요."]]},
	"D1-002": {"expect": "REJECT", "steps": [
		["identity", "[b]직접 찾아보세요[/b]\n이번 글에는 규정에 안 맞는 곳이 하나 있어요.\n어디인지 문서에서 한번 눌러 보시겠어요?", "spot"],
		["identity", "주소가 [b]2[/b]05면 구역 2인데, 등록된 구역은 5로 되어 있죠.\n주소를 고쳐 달라는 글이긴 해도, 둘이 안 맞으면 [b]기각(R)[/b]하셔야 합니다."]]},
	"D1-003": {"steps": [
		["tab_rules", "[b]규정집[/b]\n규정을 다 외우실 필요는 없어요. 필요할 때 펼쳐 보시면 됩니다.\n아래쪽 [b]오늘의 규정집[/b] 탭을 한번 눌러 보세요.", "open:rules"],
		["rules", "규정은 여기 다 나와 있고, 새로 생긴 건 [color=#dbb66d]NEW[/color]라고 표시돼요.\n이번 글은 규정집을 보시면서 직접 판정해 보세요."]]},
	"D1-004": {"expect": "REJECT", "steps": [
		["content", "[b]금지어 찾기[/b]\n이 글에는 금지어가 하나 들어 있어요.\n본문에서 찾아서 눌러 보세요.", "find:word"],
		["content", "[b]‘폭동’[/b]이 들어 있죠. 신고하려고 쓰신 것 같은데, 그래도 금지어가 있으면 내보낼 수가 없어요.\n[b]기각(R)[/b]을 눌러 주세요."]]},
	"D1-005": {"steps": [
		["", "이제 어느 정도 감이 오시죠? 여기부터는 혼자 해 보세요. 틀리시면 정답을 알려 드릴게요.\n\n그리고 글이 나오는 동안 [b]Space[/b]를 누르시면 끝까지 바로 볼 수 있어요."]]},
	"D1-006": {"steps": [
		["metrics", "[b]근무 현황[/b]\n방금처럼 다섯 건마다 한 번씩 다른 일이 생기니까 놀라지 마세요.\n돈이랑 경고는 여기서 보시면 됩니다. 수습이 끝나면 틀릴 때마다 경고가 쌓이고, 많이 쌓이면 벌금이 나가요."],
		["family", "[b]건강[/b]\n이건 따님 건강이에요. 퇴근하고 배급소에서 필터나 난방, 식료품을 못 사면 떨어집니다.\n0%가 되거나 돈이 마이너스가 되면 계약이 끝나니까, 잘 챙겨 주세요."]]},
	"D2-001": {"expect": "APPROVE", "steps": [
		["content", "마지막 문장이 필수 문구랑 똑같죠? 주소도 맞고 금지어도 없으니까 [b]승인(A)[/b]해 주세요."]]},
	"D2-002": {"steps": [
		["mail", "[b]메일함[/b]\n아침마다 업무 메일이 와 있을 거예요.\n탭을 누르시거나 [b]M[/b] 키로 열어 보세요.", "open:mail"],
		["rules", "[color=#dbb66d]오늘의 특별 수칙[/color]은 매일 바뀌는데, 수습이 끝나고 나서 지키시면 수당이 더 나와요.\n안 읽은 메일에는 점이 찍혀 있으니까, 출근하시면 한 번씩 봐 주세요."]]},
	"D2-003": {"steps": [
		["content", "필수 문구, 주소, 금지어 순서로 보시면 빨라요. 이번 글은 혼자 해 보세요."]]},
	"D2-004": {"hints": true, "steps": [
		["content", "[b]오타 찾기[/b]\n이 글은 필수 문구가 규정하고 조금 달라요.\n어느 문장인지 찾아서 눌러 보세요.", "find:slogan"],
		["callout", "[b]이 글은 직접 정해 주세요[/b]\n‘번영’을 ‘번연’으로 잘못 쓰셨네요. 원래는 [b]기각[/b]이 맞아요.\n승인하시면 아이한테 약은 가지만 규정 위반으로 기록됩니다. 이건 심사원님이 정하셔야 할 것 같아요."]]},
	"D2-005": {"steps": [
		["memo", "[b]메모.txt[/b]\n눈에 띄는 글이나 단서는 메모.txt에 자동으로 적혀요.\n방금도 하나 적혔으니까 아이콘을 눌러서 확인해 보세요.", "memo"]]},
	"D3-003": {"hints": true, "steps": [
		["content", "배급 빵에 곰팡이가 피었다는 글이네요. 배급품 불만이라 규정 04, [b]고발(F)[/b]입니다.\n맞게 고발하시면 수당이 붙고, 그냥 넘기시면 규정 위반이 돼요."]]},
}
# 수습 기간에 처음 틀린 뒤 한 번
const TUT_LEDGER := ["ledger", "[b]틀린 글 다시 보기[/b]\n방금 하나 틀리셨는데, 괜찮아요. 처리하신 글은 [b]근무 기록부[/b]에 다 남아 있습니다.\n틀린 줄을 누르시면 이유가 나오니까 한번 보세요.", "ledger"]

# ---------------------------------------------------------------- 프롤로그: 왜 이 일을 시작했는가
const PROLOGUE := [
	["2089 · 유니타스 연방 · 구역 4", "이 나라에서 맑은 공기는 배급품이다.\n\n밖에서 숨을 쉬고 들어오면 콧속이 까매진다. 집 안에서는 배급청 필터를 돌린다. 하루 [b]$20[/b].\n\n배급소 벽에는 [b]수호자[/b] 초상이 걸려 있다. 줄이 길어서 볼 시간은 많다.", "street"],
	["8개월 전", "나는 구역 4의 인쇄소 ‘한빛’에서 신문을 찍었다.\n\n여덟 달 전 종이 신문이 [b]‘불필요한 기록’[/b]으로 지정됐다. 인쇄기에는 봉인이 붙었고, 트럭이 와서 창고의 지난 신문을 전부 실어 갔다. 나중에 [b]정정[/b]돼서 돌아온다고 했다.\n같이 활자를 뽑던 [b]에즈라[/b]는 그날 이후로 연락이 안 된다.", "press"],
	["같은 해", "이제 글은 전부 연방 검열국 [b]옴니코프[/b]가 심사한다. 반상회 공지부터 고양이 찾는 글까지.\n\n써도 되는 말은 [b]정어 사전[/b]에 있다. 작년 판은 두꺼웠는데 올해 판은 외투 주머니에 들어간다.", "omni"],
	["4개월 전", "딸 [b]리나[/b]는 일곱 살이다. 겨울부터 기침을 한다.\n\n의사는 3분 봤다.\n“필터를 하루라도 거르면 안 됩니다. 다음 분.”", "cough"],
	["2주 전", "모아 둔 돈은 석 달 갔다. 우편함에 회색 봉투가 와 있었다.\n\n[color=#a7cf82]유니타스 연방 검열국 옴니코프 심사원 모집\n경력 무관, 일당 지급\n가족 의료 필터 배급 자격 부여[/color]", "envelope"],
	["면접실", "면접관은 이력서를 대충 넘기다가 인쇄소 이름에서 멈췄다.\n\n“찍던 분이네. 여기는 지우는 일인데, 괜찮겠어요?”\n\n필터 자격이 언제부터 나오냐고 물었다. 첫 출근 날부터라고 했다.", "interview"],
]
const PROLOGUE_LAST_TUTORIAL := ["2089.04.17 · 첫 출근", "단말기 04-B. 의자가 나한테는 좀 높다.\n화면 위 렌즈에 빨간 불이 들어왔다. 사흘은 수습 기간이라고 한다.\n\n[color=#dbb66d]오늘의 질서가 내일의 번영입니다.[/color]", "terminal"]
const PROLOGUE_LAST_SKIP := ["2089.04.20 · 정식 발령", "수습 사흘이 끝났다. 오늘부터 정식 심사원이다.\n단말기 04-B를 켰다. 렌즈에도 불이 들어왔다.\n\n[color=#dbb66d]오늘의 질서가 내일의 번영입니다.[/color]", "terminal"]

# ---------------------------------------------------------------- 이야기: 옛 동료 에즈라 · 감사관 포스 · 퇴근 후 장면
# 특정 날짜 · 순번의 게시물을 이야기 게시물로 바꿔 넣습니다. 판정은 일반 규정을 그대로 따릅니다.
const STORY_POSTS := {
	"S04-EZRA": {"id": "S04-EZRA", "author": "USR-4417", "name": "Ezra Hale", "ip": "412.33.07", "sector": 4,
		"title": "오랜만이야", "category": "시민 게시물", "tags": ["ezra"],
		"content": "인쇄소 앞 지나는데 아직 잉크 냄새 나더라. 활자함은 내가 치워 뒀어. ㅎ 하나가 모자라던데 네가 가져갔지? 오늘의 질서가 내일의 번영입니다."},
	"S06-INK": {"id": "S06-INK", "author": "USR-4417", "name": "Ezra Hale", "ip": "407.81.22", "sector": 4,
		"title": "잉크 제3호", "category": "익명 게시물", "tags": ["ezra", "rationComplaint", "ink"],
		"content": "배급 빵 300g이라더니 재 보니 190g이다. 저울은 빌려준다. 다음 호는 같은 골목에서. 오늘의 질서가 내일의 번영입니다."},
	"S08-MARA": {"id": "S08-MARA", "author": "USR-4420", "name": "Mara Hale", "ip": "404.12.90", "sector": 4,
		"title": "오빠를 찾습니다", "category": "도움 요청", "tags": ["mara"],
		"content": "오빠가 어젯밤 집 앞에서 끌려갔어요. 신발도 못 신고 갔습니다. 어디로 갔는지 아시는 분 제발요. 오늘의 질서가 내일의 번영입니다."},
	"S08-LAST": {"id": "S08-LAST", "author": "USR-4417", "name": "Ezra Hale", "ip": "218.40.66", "sector": 4,
		"title": "마지막 호", "category": "익명 게시물", "tags": ["ezra", "last"],
		"content": "너 거기 앉아 있는 거 알아. 원망하지 않아. 의자 높이는 고쳤냐. 너 허리 안 좋잖아. 오늘의 질서가 내일의 번영입니다."},
}
const STORY_NET := {"id": "S06-NET", "author": "USR-0409", "name": "R. Vale", "ip": "409.66.13", "sector": 4,
	"title": "연락망 안내", "category": "익명 게시물", "tags": ["resist"],
	"content": "모임은 늘 그 골목, 저녁 8시. 우리 조직 아직 안 없어졌습니다. 컵은 각자 가져오세요. 오늘의 질서가 내일의 번영입니다."}
const STORY_CALLOUT := {
	"S04-EZRA": "[b]게시자 기록 대조[/b]\nEzra Hale. 구역 4 인쇄소 ‘한빛’ 전 직원. 심사원과 근무 이력이 겹칩니다.",
	"S06-INK": "[b]발행물 식별[/b]\n미등록 소식지 ‘잉크’. 발행인 Ezra Hale로 추정. 이 판정은 감사 부서에 공유됩니다.",
	"S08-MARA": "[b]게시자 기록 대조[/b]\nMara Hale. 구역 4. 연행자 Ezra Hale의 가족.",
	"S08-LAST": "[b]추적 경보[/b]\n접속 위치 불일치. 작성자는 Ezra Hale로 추정.",
}
# 감사관 포스의 메모 (해당 날짜 근무 지침에 덧붙음)
const VOSS_MEMO := {
	4: "수습 기록 봤습니다. 오늘부터 당신 판정은 내가 직접 봅니다.",
	6: "구역 4에 지하 인쇄물이 또 돕니다. 인쇄소에서 일한 적이 있다고 이력서에 쓰셨더군요.",
	8: "어젯밤 구역 4에서 한 명을 데려왔습니다. 관련 글이 올라올 겁니다. 평소대로 하십시오.",
	10: "감사일입니다. 오늘 정확도와 고발 건수로 다음 계약을 정합니다. 점심은 자리에서 드십시오.",
	15: "04-C 할당량 일부를 당신에게 넘겼습니다. 04-C가 왜 비었는지는 묻지 마십시오.",
	20: "20일째군요. 이 자리에서 20일을 넘긴 사람은 당신이 두 번째입니다.",
	25: "당신 기록을 신입 교육 자료로 쓰기로 했습니다. 그래서 두 배로 꼼꼼히 봅니다.",
	30: "마지막 날입니다. 30일 치를 다시 봅니다. 오늘 것도 포함입니다.",
}
const NIGHT_5 := [
	["밤 열한 시. 문틈으로 종이 한 장이 들어왔다.\n나가 봤지만 발소리는 벌써 아래층이었다.\n\n등사기로 민 종이다. 이런 걸 여덟 달 만에 본다. 만졌더니 손가락에 잉크가 묻었다.", "underdoor"],
	["맨 아랫줄 활자 하나가 삐딱하다.\n인쇄소에서 활자를 이렇게 앉히는 사람은 하나뿐이었다. 그것 때문에 많이 싸웠다.\n\n[b]“내일, 같은 골목에서.”[/b]", "types"],
	["꺼 둔 벽 단말기가 켜졌다.\n렌즈가 돌아가더니 종이를 든 손에서 멈췄다.\n\n[color=#dbb66d]내일은 30분 일찍 출근해 주십시오. 확인할 것이 있습니다.\n감사관 포스[/color]", "terminal"],
]
const EVENING_GENERIC := [
	"배급 줄에서 앞사람이 내 사원증을 보더니 두 칸 뒤로 갔다. 덕분에 빨리 탔다.",
	"리나 숙제는 ‘우리 동네에 대해 쓰기’. 쓸 게 없다고 하길래 급수탑을 쓰라고 했다. 급수탑은 벌써 세 명이 썼단다.",
	"확성기 차가 지나갔다. “오늘의 질서가 내일의 번영입니다.” 리나가 따라 하다가 ‘번영’에서 혀가 꼬였다. 한참 웃었다.",
	"설거지를 하는데 오늘 기각한 글이 생각났다. 다 맞게 써 놓고 마지막 줄에서 한 글자를 틀렸다.",
	"필터에서 웅 소리가 난다. 시끄럽다고 리나가 베개로 덮어 놨길래 치웠다.",
	"인쇄소 셔터에 누가 분필로 ‘휴가 중’이라고 써 놨다. 다음 날 보니 지워져 있었다.",
]

# ---------------------------------------------------------------- 상태
var data: Dictionary
var events: Array
var world_posts := {}
var citizen_posts: Array = []
var state: Dictionary = {}
var locked := true
var shown_cash := 0.0
var typing := false
var type_progress := 0.0
var type_total := 0
var type_sound_acc := 0
var hint_active := false

# 노드
var stage: Control
var zones := {}
var date_label: Label
var day_label: Label
var day_name_label: Label
var subtitle_label: Label
var clock_label: Label
var quota_label: Label
var quota_fill: ColorRect
var warn_label: Label
var warn_hint: Label
var cash_label: Label
var cash_hint: Label
var health_label: Label
var health_fill: ColorRect
var card: Panel
var card_tween: Tween
var card_base_y := 0.0
var pin_btn: Button
var memo_badge: Label
var notebook_ui: Control
var doc_num: Label
var case_status: Label
var avatar: Label
var author_name: Label
var author_id: Label
var author_ip: Label
var author_sector: Label
var doc_category: Label
var doc_time: Label
var doc_title: Label
var doc_content: RichTextLabel
var doc_bg: Panel
var doc_deco: Control
var author_grade: Label
var doc_template := "default"
var hand_step := 30.0       # 노트 줄 간격
var hand_r0 := 0.0          # 첫 줄(제목 밑선) 위치 (카드 안 y)
var hand_lines: Control
var callout: PanelContainer
var callout_text: RichTextLabel
var typing_status: Label
var action_buttons: Array = []
var rules_text: RichTextLabel
var ledger_text: UI.RowList
var ledger_count: Label
var earnings_label: Label
var save_label: Label
var tut_badge: Label
var grade_chip: Label
var toast: PanelContainer
var desk_note: Control
var modal_tab: Button
var toast_label: Label
var toast_tween: Tween
var stamp: Panel
var stamp_label: Label
var stamp_sub: Label
var stamp_top: Label
var stamp_bar_title: ColorRect
var stamp_title: Label
var stamp_fill: ColorRect
var stamp_sig: UI.Signature
var misjudge: PanelContainer
var misjudge_label: Label
var card_alert: Panel
var modal: ColorRect
var modal_box: Control = null
var modal_buttons: Array = []
var budget_rows: Array = []
var watcher: Watch = null
var incident: Incident = null       # 지금 화면에 뜬 메시지 · 원격 접속
var incident_targets := {}
var incident_wait := -1.0            # 메시지가 뜨기까지 남은 시간
var rules_panel: Control = null
var win_a_body: Control = null
var ledger_panel: Control = null
var rules_open := false
var rules_pinned := false    # 탭을 눌러 고정하면 마우스를 떼어도 닫히지 않음
var rules_leave := 0.0
var rules_pop := 0.0         # 알림으로 튀어나온 뒤 유지할 시간
var rules_chev: Button = null
const DRAWER_H := 0.55
const DRAWER_TOP_OPEN := 0.385
const DRAWER_TOP_SHUT := 1.0
var intro: ColorRect
var intro_day: Label
var intro_sub: Label
var intro_line: ColorRect
var coach: Control
var coach_dims: Array = []
var coach_frame: Panel
var coach_box: PanelContainer
var coach_text: RichTextLabel
var coach_hint: Label
var coach_next: Button
var coach_wait := ""
var coach_tween: Tween
var guided_expect := ""
var pause_layer: ColorRect
var report_layer: ColorRect
var report_paper: Control = null
var pause_box: Control = null
var ending: ColorRect
var key_hint: Label
# 메일함
var mail_tab := "rules"
var tab_rules: Button
var tab_mail: Button
var mail_box: Control
var mail_list: UI.RowList
var mail_reader: VBoxContainer
var mail_head: RichTextLabel
var mail_body: RichTextLabel
var mail_choices: VBoxContainer
var mail_open_i := -1
var notify_box: PanelContainer
var notify_label: RichTextLabel
var notify_tween: Tween
var notify_index := -1
var pro_hint: Label
var pro_frame: Control
var pro_pic: TextureRect
const SCENE_W := 384.0
const SCENE_H := 336.0
var prologue: ColorRect
var pro_eyebrow: Label
var pro_text: RichTextLabel
var pro_page: Label
var pro_tween: Tween
var pro_skip := false
signal prologue_advance

signal coach_advance
signal tutorial_action


func _ready() -> void:
	Sfx.set_room("office")
	Sfx.stop_music(1.2)   # 타이틀 음악은 게임에 들어가면 서서히 꺼짐
	theme = UI.theme()
	# 루트는 일시 정지 중에도 입력(Esc)을 받도록 ALWAYS, 게임 요소는 PAUSABLE
	process_mode = Node.PROCESS_MODE_ALWAYS
	data = _load_json("res://data/game_data.json")
	ExtraRules.rebalance(data)
	events = _load_json("res://data/events.json")
	for wp in _load_json("res://data/world_posts.json"):
		world_posts[wp.id] = wp
	citizen_posts = _load_json("res://data/citizen_posts.json")
	_build_ui()
	_build_notify()
	for n in [stage, modal, coach, intro, ending, toast, stamp, prologue, misjudge, report_layer, notify_box]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
	Loc.language_changed.connect(_on_language_changed)
	if Saves.pending_state != null:
		state = Saves.pending_state
		Notebook.refresh(state)
		Saves.use_signature(state, true)
	else:
		var cfg: Dictionary = Saves.pending_new if Saves.pending_new != null else {"difficulty": "medium", "campaign_days": 10, "tutorial": true}
		state = _fresh_state(cfg.difficulty, int(cfg.campaign_days), bool(cfg.tutorial))
		state.choose_after_tutorial = bool(cfg.get("choose_after_tutorial", false))
		state.challenge = str(cfg.get("challenge", ""))
		Saves.use_signature(state, false)   # 새 근무는 빈 서명란에서 시작
		save_game()
	coach_skip_all = bool(state.get("tut_skip", false))
	Saves.pending_state = null
	Saves.pending_new = null
	shown_cash = state.cash
	render()
	show_idle_case()
	_set_rules_open(false, false)   # 규정집 · 메일함은 화면 아래에 숨겨 두고, 마우스를 대거나 알림이 오면 튀어나옴
	Crt.set_context("play")
	if not state.started and not state.completed and not state.failed:
		Crt.set_context("cinematic")
		intro.visible = true
		intro.modulate.a = 1.0
		intro_day.text = ""
		intro_sub.text = ""
		prologue.visible = _needs_prologue()
		pro_text.text = ""
		pro_eyebrow.text = ""
	if Settings.reopen_settings:
		Settings.reopen_settings = false
		await get_tree().process_frame
		open_pause()
		_pause_settings()
	await get_tree().create_timer(0.7, false).timeout
	if state.completed or state.failed:
		show_ending(state.failed)
	else:
		open_shift_if_needed()


func _on_language_changed() -> void:
	Saves.pending_state = state.duplicate(true)
	state.started = state.started   # 진행 상태 그대로
	get_tree().paused = false
	get_tree().reload_current_scene()


func _load_json(path: String):
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else {}


func _fresh_state(diff_key: String, days: int, tutorial: bool) -> Dictionary:
	var d: String = diff_key if DIFFICULTIES.has(diff_key) else "medium"
	return {
		"version": 3, "day": 1 if tutorial else 4, "index": 0, "cash": DIFFICULTIES[d].cash, "warnings": 0,
		"daughter_health": 100, "earned_today": 0, "rescued_child": false, "reports_filed": 0,
		"entries_today": [], "events_seen": 0, "last_event_index": 0, "judged": 0, "accurate": 0,
		"completed": false, "failed": false, "started": false, "tutorial": tutorial,
		"choose_after_tutorial": false,
		"inbox": [], "notes": [], "special_today": 0, "msgs_sent": [],
		"cscore": Citizen.START, "challenge": "", "friend": 0, "lina_seen": [], "perfect_pending": false,
		"resist_contacted": false, "resist_trust": 0, "resist_reported": false,
		"resist_promised": false, "resist_helped": false, "resist_wiped": false,
		"difficulty": d, "campaign_days": days,
	}


## ---------------------------------------------------------------- 시민 등급
func _cscore() -> int:
	return int(state.get("cscore", Citizen.START))


func _grade() -> int:
	return Citizen.grade(_cscore())


func _extra() -> int:
	return 1 if state.get("challenge", "") == "austerity" else 0


func _watch_level() -> int:
	return Citizen.watch_level(_cscore(), _extra())


## 점수를 더하고, 등급이 바뀌면 알림 문구를 돌려줌 (수습 기간에는 쌓이지 않음)
func _score(delta: int) -> String:
	if in_tutorial() or delta == 0:
		return ""
	var before := _grade()
	state.cscore = clampi(_cscore() + delta, 0, 100)
	var after := _grade()
	_refresh_grade()
	if after == before:
		return ""
	Achievements.on_grade(after, state)
	return UI.t("시민 등급 %s → %s") % [Citizen.LETTERS[before], Citizen.LETTERS[after]]


func _wage_delta() -> int:
	if in_tutorial():
		return 0
	return Citizen.wage_delta(_grade()) - _extra()


func _refresh_grade() -> void:
	if grade_chip == null:
		return
	var g := _grade()
	grade_chip.text = (UI.t("시민 등급 %s") % Citizen.LETTERS[g]) if not in_tutorial() else UI.t("시민 등급 -")
	grade_chip.add_theme_color_override("font_color", Citizen.COLORS[g] if not in_tutorial() else UI.OS_SHADE)
	if watcher:
		watcher.level = 0 if in_tutorial() else _watch_level()


func save_game() -> void:
	if Saves.write("auto", state):
		save_label.text = UI.t("자동 저장됨")
		var tw := create_tween()
		save_label.modulate.a = 1.0
		tw.tween_property(save_label, "modulate:a", 0.75, 1.2)
	else:
		save_label.text = UI.t("기록을 저장할 수 없음")


# ---------------------------------------------------------------- 도우미
func day_data() -> Dictionary:
	return data.days[state.day - 1]

func current_post() -> Dictionary:
	var sp := _story_post(state.day, state.index)
	if not sp.is_empty():
		return sp
	var posts: Array = day_data().posts
	return posts[state.index] if state.index < posts.size() else {}   # 하루치를 다 처리한 뒤에는 없음


func _story_post(day: int, index: int) -> Dictionary:
	if day == 4 and index == 6:
		return STORY_POSTS["S04-EZRA"]
	if day == 6 and index == 9:
		return STORY_POSTS["S06-INK"]
	if day == 6 and index == 3 and state.get("resist_contacted", false) and not state.get("resist_reported", false):
		return STORY_NET
	if day == 8 and index == 4:
		return STORY_POSTS["S08-MARA"] if state.get("ezra_reported", false) else STORY_POSTS["S08-LAST"]
	var wid := World.injected(day, index)
	if wid != "" and world_posts.has(wid):
		return world_posts[wid]
	var ci := World.citizen(day, index, citizen_posts.size())
	if ci >= 0:
		return citizen_posts[ci]
	return {}

func diff() -> Dictionary:
	return DIFFICULTY_BETA if Build.is_beta() else DIFFICULTIES[state.difficulty]

func quota() -> int:
	return int(data.dailyQuota)

func in_tutorial() -> bool:
	return state.get("tutorial", false) and state.day <= 3

func pad2(n) -> String:
	return "%02d" % int(n)

func money(n) -> String:
	n = int(n)
	return ("−$%d" % -n) if n < 0 else ("$%d" % n)

func date_for(day: int) -> String:
	var base := Time.get_unix_time_from_datetime_dict({"year": 2089, "month": 4, "day": 17, "hour": 12})
	var d := Time.get_date_dict_from_unix_time(int(base) + (day - 1) * 86400)
	var wd: String = [UI.t("일"), UI.t("월"), UI.t("화"), UI.t("수"), UI.t("목"), UI.t("금"), UI.t("토")][d.weekday]
	return "%04d.%02d.%02d (%s)" % [d.year, d.month, d.day, wd]

func wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


# ================================================================ UI 구성
func _build_ui() -> void:
	var wall := UI.Wall.new()
	wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(wall, self, 0, 0, 1, 1)

	stage = Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)

	# 바탕화면 아이콘
	var ic_trash := UI.desk_icon(stage, UI.t("휴지통"), [
		"...kkkkkk...", ".kkSSSSSSkk.", "..ksssssssk.", "..ksSsSsSsk.", "..ksSsSsSsk.", "..ksSsSsSsk.",
		"..ksSsSsSsk.", "..ksSsSsSsk.", "..ksSsSsSsk.", "..kksssssskk", "...kkkkkkkk.", "............"], 0.012, 0.06)
	var ic_photo := UI.desk_icon(stage, UI.t("가족.bmp"), [
		"kkkkkkkkkkkk", "kwwwwwwwwwwk", "kwsssssssswk", "kwsyysssgswk", "kwsyysssgswk", "kwssssssggwk",
		"kwssbbssggwk", "kwssbbssssswk", "kwwwwwwwwwwk", "kwwwwwwwwwwk", "kkkkkkkkkkkk", "............"], 0.012, 0.21)
	var ic_memo := UI.desk_icon(stage, UI.t("메모.txt"), [
		"..kkkkkkkk..", "..kwwwwwwkk.", "..kwkkkkwwk.", "..kwwwwwwwk.", "..kwkkkkkwk.", "..kwwwwwwwk.",
		"..kwkkkkwwk.", "..kwwwwwwwk.", "..kwkkkkkwk.", "..kwwwwwwwk.", "..kkkkkkkkk.", "............"], 0.012, 0.36)
	ic_trash.pressed.connect(func(): _open_desk_note("trash"))
	incident_targets.photo = ic_photo
	incident_targets.memo = ic_memo
	zones.memo = ic_memo
	ic_photo.pressed.connect(func(): _open_desk_note("photo"))
	ic_memo.pressed.connect(func(): _open_notebook())
	memo_badge = Label.new()
	memo_badge.text = "●"
	memo_badge.add_theme_color_override("font_color", Color("e0453a"))
	memo_badge.add_theme_font_size_override("font_size", 16)
	memo_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	memo_badge.position = Vector2(52, -2)
	memo_badge.visible = false
	ic_memo.add_child(memo_badge)

	# 창 A: 문서 열람 (플레이어가 실제로 판정하는 창)
	var wa := UI.window(stage, 0.088, 0.035, 0.652, 0.93, UI.t("문서 열람.exe - 단말 04-B"))
	win_a_body = wa[1]
	tut_badge = UI.label(wa[3], UI.t("수습 기간"), 13, Color("e8c97a"), 0.6, 0, 0.985, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL_B)
	var beta_chip := UI.label(wa[3], Build.tag(), 13, Color("e8c97a"), 0.44, 0.1, 0.52, 0.9, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	beta_chip.visible = Build.is_beta()
	subtitle_label = UI.label(win_a_body, "", 14, UI.OS_INK, 0.01, 0.0, 0.99, 0.045, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)

	# 창 B: 근무 현황
	var wb := UI.window(stage, 0.664, 0.045, 0.985, 0.355, UI.t("근무 현황"))
	var wb_body: Control = wb[1]
	date_label = UI.label(wb[3], "", 13, Color("c9d3c8"), 0.3, 0, 0.985, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	day_label = UI.label(wb_body, "DAY 01", 22, UI.OS_INK, 0.0, 0.0, 0.4, 0.3, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
	day_name_label = UI.label(wb_body, "", 14, UI.OS_INK, 0.4, 0.0, 0.74, 0.3, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MED)
	clock_label = UI.label(wb_body, "09:00", 22, UI.OS_INK, 0.72, 0.0, 1.0, 0.3, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL_B)
	var met := UI.inset(wb_body, 0, 0.33, 1, 1)
	zones.metrics = UI.zone(met, 0, 0, 1, 1)
	zones.family = UI.zone(met, 0.5, 0.35, 1, 0.69)
	var dim := Color("99a294")
	UI.label(met, UI.t("오늘 처리량"), 11, dim, 0.03, 0.035, 0.5, 0.155)
	quota_label = UI.label(met, "00 / 15", 20, UI.C_INK, 0.03, 0.13, 0.5, 0.34, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.label(met, UI.t("누적 경고"), 11, dim, 0.53, 0.035, 0.98, 0.155)
	warn_label = UI.label(met, UI.t("00 회"), 20, UI.C_INK, 0.53, 0.13, 0.98, 0.34, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.label(met, UI.t("보유 크레딧"), 11, dim, 0.03, 0.36, 0.5, 0.48)
	cash_label = UI.label(met, "$042", 20, UI.C_GREEN_B, 0.03, 0.47, 0.5, 0.68, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.label(met, UI.t("건강"), 11, dim, 0.53, 0.36, 0.98, 0.48)
	health_label = UI.label(met, "100%", 20, UI.C_AMBER, 0.53, 0.47, 0.98, 0.68, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	# 두 줄로 나눔: 한 줄에 나란히 두면 집세 날짜가 잘림
	warn_hint = UI.label(met, "", 12, Color("9aa591"), 0.03, 0.705, 0.98, 0.85)
	cash_hint = UI.label(met, "", 12, Color("9aa591"), 0.03, 0.835, 0.98, 0.98)
	for hl in [warn_hint, cash_hint]:
		hl.autowrap_mode = TextServer.AUTOWRAP_OFF
	UI.hline(met, 0.03, 0.35, 0.97, Color(0.75, 0.82, 0.68, 0.14))
	UI.hline(met, 0.03, 0.695, 0.97, Color(0.75, 0.82, 0.68, 0.14))
	UI.vline(met, 0.5, 0.05, 0.66, Color(0.75, 0.82, 0.68, 0.14))
	for r in ["quota_fill", "health_fill"]:
		var cr := ColorRect.new()
		cr.visible = false
		met.add_child(cr)
		set(r, cr)

	# 문서 카드
	var cs := UI.bevel(UI.C_PAPER, false, 0.0)
	card = UI.panel(win_a_body, 0, 0.055, 1, 0.775, cs)
	UI.panel(card, 0, 0, 1, 0.11, UI.box(UI.C_PAPER_TOP))
	doc_num = UI.label(card, UI.t("검토 문서   DOC -"), 14, Color("465044"), 0.025, 0, 0.6, 0.11, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	pin_btn = UI.secondary_button(UI.t("＋ 수첩에 적기"))
	pin_btn.custom_minimum_size = Vector2(0, 0)
	pin_btn.add_theme_font_size_override("font_size", 12)
	pin_btn.focus_mode = Control.FOCUS_NONE
	pin_btn.tooltip_text = UI.t("이 글을 메모.txt 수첩에 적어 둡니다.")
	UI.place(pin_btn, card, 0.44, 0.012, 0.68, 0.098)   # 영어 · 일본어의 긴 문서 번호와 겹치지 않게
	pin_btn.pressed.connect(_toggle_pin)
	case_status = UI.label(card, UI.t("심사 대기"), 14, Color("5b6554"), 0.69, 0, 0.975, 0.11, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	var av_bg := UI.panel(card, 0.025, 0.145, 0.075, 0.285, UI.box(Color("c7cebc"), Color("b4bca7"), 1, 2))
	avatar = UI.label(av_bg, "?", 18, Color("526249"), 0, 0, 1, 1, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	zones.identity = UI.zone(card, 0.015, 0.12, 0.985, 0.31)
	UI.label(card, UI.t("게시자 식별 정보"), 13, Color("5f6758"), 0.09, 0.13, 0.42, 0.19)
	author_name = UI.label(card, UI.t("문서 대기 중"), 15, UI.C_PAPER_INK, 0.09, 0.18, 0.42, 0.25, HORIZONTAL_ALIGNMENT_LEFT, UI.F_BOLD)
	author_id = UI.label(card, "ID: -", 14, Color("5f6758"), 0.09, 0.245, 0.3, 0.3, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MONO)
	author_grade = UI.label(card, "", 13, Color("6d7a63"), 0.3, 0.248, 0.43, 0.298, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL)
	UI.vline(card, 0.44, 0.14, 0.29, Color(0.2, 0.24, 0.2, 0.15))
	UI.label(card, UI.t("접속 주소 (IP)"), 13, Color("5f6758"), 0.46, 0.13, 0.7, 0.19)
	author_ip = UI.label(card, "-. -. -", 18, Color("394339"), 0.46, 0.18, 0.7, 0.28, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MONO)
	UI.vline(card, 0.72, 0.14, 0.29, Color(0.2, 0.24, 0.2, 0.15))
	UI.label(card, UI.t("등록 거주 구역"), 13, Color("5f6758"), 0.74, 0.13, 0.975, 0.19)
	author_sector = UI.label(card, UI.t("구역 -"), 18, Color("394339"), 0.74, 0.18, 0.975, 0.28, HORIZONTAL_ALIGNMENT_LEFT, UI.F_BOLD)
	UI.hline(card, 0, 0.32, 1, Color(0.2, 0.24, 0.2, 0.13))
	doc_category = UI.label(card, UI.t("시민 게시물"), 13, Color("66705c"), 0.035, 0.34, 0.6, 0.4)
	doc_time = UI.label(card, "08:59", 14, Color("66705c"), 0.6, 0.34, 0.965, 0.4, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	doc_title = UI.label(card, UI.t("다음 게시물 대기 중"), 20, UI.C_PAPER_INK, 0.035, 0.4, 0.965, 0.5, HORIZONTAL_ALIGNMENT_LEFT, UI.F_BOLD)
	doc_content = UI.rich(16, UI.C_PAPER_SOFT, false)
	doc_content.add_theme_constant_override("line_separation", 9)
	UI.place(doc_content, card, 0.035, 0.52, 0.965, 0.72)
	doc_content.gui_input.connect(_find_input)
	doc_content.meta_clicked.connect(func(_m):
		_find_hit = true
		_coach_did(coach_task))
	zones.content = UI.zone(card, 0.02, 0.38, 0.98, 0.73)
	zones.card = card
	# 문서 양식: 본문 바탕(맨 뒤)과 장식 레이어(본문 위)
	doc_bg = UI.panel(card, 0, 0.325, 1, 0.915, UI.box(Color(0, 0, 0, 0)))
	card.move_child(doc_bg, 0)
	doc_deco = Control.new()
	doc_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(doc_deco, card, 0, 0, 1, 1)
	callout = PanelContainer.new()
	var cls := UI.box(Color(0.67, 0.45, 0.29, 0.1), Color("bb865e"), 0)
	cls.border_width_left = 3
	cls.content_margin_left = 12
	cls.content_margin_right = 10
	cls.content_margin_top = 6
	cls.content_margin_bottom = 6
	callout.add_theme_stylebox_override("panel", cls)
	callout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(callout, card, 0.035, 0.72, 0.965, 0.9)
	callout_text = UI.rich(12, Color("78583e"))
	callout.add_child(callout_text)
	callout.visible = false
	UI.hline(card, 0, 0.92, 1, Color(0.2, 0.24, 0.2, 0.13))
	typing_status = UI.label(card, UI.t("입력 대기"), 14, Color("5f6758"), 0.5, 0.92, 0.975, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)

	# 판정 버튼
	UI.label(win_a_body, UI.t("판정"), 14, UI.OS_INK, 0.0, 0.785, 0.3, 0.825, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
	key_hint = UI.label(win_a_body, "", 14, Color("5e5a4a"), 0.3, 0.785, 1.0, 0.825, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	zones.buttons = UI.zone(win_a_body, 0, 0.83, 1, 0.94)
	var specs := [
		["", Color("a9bd98"), Color("1f3a1a")],
		["", Color("cba193"), Color("4a1610")],
		["", Color("b3b5ae"), Color("26292a")],
	]
	for i in 3:
		var b := Button.new()
		b.text = specs[i][0]
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = true
		UI.os_button(b, specs[i][1], specs[i][2], 17, UI.F_PIXEL_B)
		var x0 := i * 0.3375
		UI.place(b, win_a_body, x0, 0.83, x0 + 0.325, 0.94)
		var act: String = ACTIONS[i]
		b.pressed.connect(func(): choose_action(act))
		b.mouse_entered.connect(func():
			if not b.disabled:
				Sfx.play("hover", -12.0))
		action_buttons.append(b)
	zones.report = UI.zone(win_a_body, 0.675, 0.83, 1, 0.94)

	# 규정집 · 메일함: 작업 표시줄 버튼으로 여는 창 (아래에서 튀어나옴)
	var rules := UI.panel(stage, 0.26, DRAWER_TOP_SHUT, 0.65, DRAWER_TOP_SHUT + DRAWER_H, UI.bevel(UI.OS_FACE, true, 0.0))
	zones.rules = rules
	rules_panel = rules
	var rbar := ColorRect.new()
	rbar.color = UI.OS_TITLE
	rbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(rbar, rules, 0, 0, 1, 0)
	rbar.offset_left = 4
	rbar.offset_right = -4
	rbar.offset_top = 4
	rbar.offset_bottom = 24
	UI.label(rbar, UI.t("규정집 · 메일함"), 14, UI.OS_TITLE_TXT, 0.0, 0, 0.8, 1, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B).offset_left = 8
	var rins := UI.inset(rules, 0, 0, 1, 1)
	rins.offset_left = 8
	rins.offset_right = -8
	rins.offset_top = 30
	rins.offset_bottom = -8
	_build_mail_ui(rules)
	rules_text = UI.rich(12, Color("c4cbbd"), false)
	UI.place(rules_text, rules, 0.04, 0.0, 0.96, 1.0)
	rules_text.offset_top = 38
	rules_text.offset_bottom = -14
	rules_text.scroll_active = true
	rules_text.mouse_filter = Control.MOUSE_FILTER_PASS

	# 창 C: 판정 기록
	var wc := UI.window(stage, 0.672, 0.365, 0.98, 0.93, UI.t("판정기록.log"))
	save_label = UI.label(wc[3], UI.t("기록 저장 대기"), 13, Color("b4c0b2"), 0.4, 0, 0.985, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	var ledger := UI.inset(wc[1], 0, 0, 1, 1)
	zones.ledger = ledger
	ledger_panel = ledger
	ledger_count = UI.label(ledger, "00 / 15", 14, Color("93a189"), 0.5, 0, 0.96, 0, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	_pin(ledger_count, 8, 28, 0.0)
	_pin(UI.label(ledger, UI.t("근무 기록부"), 15, UI.C_INK, 0.05, 0, 0.6, 0, HORIZONTAL_ALIGNMENT_LEFT, UI.F_BOLD), 8, 30, 0.0)
	ledger_text = UI.RowList.new()
	ledger_text.color = Color("b8c1b3")
	ledger_text.wrap = false
	ledger_text.picked.connect(func(i: int): _show_judgment_report(i))
	UI.place(ledger_text, ledger, 0.035, 0, 0.965, 1)
	ledger_text.offset_top = 38
	ledger_text.offset_bottom = -34
	_pin(UI.hline(ledger, 0, 1, 1), -30, -29, 1.0)
	_pin(UI.label(ledger, UI.t("오늘 예상 수당"), 13, Color("899386"), 0.05, 1, 0.6, 1), -28, -2, 1.0)
	earnings_label = UI.label(ledger, "$00", 14, UI.C_GREEN_B, 0.6, 1, 0.96, 1, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL_B)
	_pin(earnings_label, -28, -2, 1.0)

	# 작업 표시줄
	var tb := UI.panel(stage, 0, 0.945, 1, 1, UI.bevel(UI.OS_FACE, true, 0.0))
	var menu_btn := Button.new()
	menu_btn.text = UI.t("[Esc] 메뉴")
	menu_btn.focus_mode = Control.FOCUS_NONE
	UI.os_button(menu_btn, UI.OS_FACE, UI.OS_INK, 12, UI.F_PIXEL_B)
	UI.place(menu_btn, tb, 0.006, 0, 0.098, 1)
	menu_btn.offset_top = 6
	menu_btn.offset_bottom = -6
	menu_btn.pressed.connect(open_pause)
	for t_btn in [tab_rules, tab_mail]:
		tb.add_child(t_btn)
	UI.place(tab_rules, tb, 0.108, 0, 0.205, 1)
	UI.place(tab_mail, tb, 0.21, 0, 0.31, 1)
	for t_btn in [tab_rules, tab_mail]:
		t_btn.offset_top = 6
		t_btn.offset_bottom = -6
	grade_chip = UI.label(tb, "", 13, UI.OS_INK, 0.318, 0.14, 0.408, 0.86, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	grade_chip.add_theme_stylebox_override("normal", UI.bevel(UI.OS_FACE.darkened(0.06), false, 2.0))
	rules_chev = UI.title_button("×", _chev_click)
	UI.title_buttons(rbar, [rules_chev])
	watcher = Watch.new()
	watcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(watcher, self, 0, 0, 1, 1)

	# 판정 처리 창: OS 진행 창 + 전자결재 서명 (도장 대신)
	stamp = UI.panel(self, 0.37, 0.46, 0.37, 0.46, UI.bevel(UI.OS_FACE, true, 0.0))
	stamp.offset_left = -215
	stamp.offset_right = 215
	stamp.offset_top = -112
	stamp.offset_bottom = 112
	stamp.pivot_offset = Vector2(215, 112)
	stamp_bar_title = ColorRect.new()
	stamp_bar_title.color = UI.OS_TITLE
	stamp_bar_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(stamp_bar_title, stamp, 0, 0, 1, 0)
	stamp_bar_title.offset_left = 4
	stamp_bar_title.offset_right = -4
	stamp_bar_title.offset_top = 4
	stamp_bar_title.offset_bottom = 24
	stamp_title = UI.label(stamp_bar_title, "", 14, UI.OS_TITLE_TXT, 0, 0, 1, 1, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
	stamp_title.offset_left = 8
	stamp_top = UI.label(stamp, "", 13, UI.OS_INK, 0.04, 0, 0.96, 0, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MED)
	_pin(stamp_top, 34, 56, 0.0)
	var bar_bg := UI.inset(stamp, 0.04, 0, 0.96, 0, Color("22281f"))
	_pin(bar_bg, 62, 80, 0.0)
	stamp_fill = ColorRect.new()
	stamp_fill.color = Color("a7cf82")
	stamp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(stamp_fill, bar_bg, 0, 0, 0, 1)
	stamp_fill.offset_left = 3
	stamp_fill.offset_top = 3
	stamp_fill.offset_bottom = -3
	stamp_label = UI.label(stamp, "", 36, Color.WHITE, 0.04, 0, 0.5, 0, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
	_pin(stamp_label, 94, 146, 0.0)
	var sig_box := UI.inset(stamp, 0.52, 0, 0.96, 0, Color("e6e2cf"))
	_pin(sig_box, 90, 150, 0.0)
	stamp_sig = UI.Signature.new()
	stamp_sig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(stamp_sig, sig_box, 0, 0, 1, 1)
	UI.label(sig_box, UI.t("전자결재 서명"), 13, Color("7a7560"), 0.05, 0, 0.95, 0, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	stamp_sub = UI.label(stamp, "", 13, Color("4a463a"), 0.04, 0, 0.96, 0, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	_pin(stamp_sub, 160, 202, 0.0)
	for c in [stamp_bar_title, stamp_title, stamp_top, stamp_fill, stamp_label, stamp_sub, stamp_sig]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.visible = false

	# 오판 표시: 도장 위를 가로지르는 붉은 띠
	misjudge = PanelContainer.new()
	var ms := UI.bevel(Color("d6a79c"), true, 12.0)
	ms.content_margin_left = 22
	ms.content_margin_right = 22
	misjudge.add_theme_stylebox_override("panel", ms)
	misjudge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	misjudge_label = UI.make_label("", 17, Color("5a1610"), UI.F_PIXEL_B)
	misjudge_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	misjudge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	misjudge.add_child(misjudge_label)
	add_child(misjudge)
	misjudge.visible = false
	card_alert = UI.panel(card, 0, 0, 1, 1, UI.box(Color(0, 0, 0, 0), Color("e0503f"), 4, 2))
	card_alert.offset_left = -3
	card_alert.offset_top = -3
	card_alert.offset_right = 3
	card_alert.offset_bottom = 3
	card_alert.visible = false

	# 토스트
	toast = PanelContainer.new()
	# 단말기 메시지 줄 (판정 버튼 아래): 화면 가운데 떠오르는 알림 대신
	var ts := UI.box(Color(0, 0, 0, 0))
	toast.add_theme_stylebox_override("panel", ts)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(toast, win_a_body, 0.0, 0.941, 1.0, 1.003)
	toast_label = UI.make_label("", 14, Color("2f3d2a"), UI.F_PIXEL)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	toast_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.max_lines_visible = 2
	toast_label.size_flags_vertical = Control.SIZE_FILL
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_constant_override("line_spacing", -1)
	toast.add_child(toast_label)
	toast.modulate.a = 0.0

	# 모달
	modal = ColorRect.new()
	modal.color = Color(0.016, 0.03, 0.024, 0.78)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.visible = false
	add_child(modal)

	_build_coach()

	# 하루 시작 타이틀 카드
	intro = ColorRect.new()
	intro.color = Color("070b09")
	intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro.visible = false
	add_child(intro)
	var iw := UI.Wall.new()
	iw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(iw, intro, 0, 0, 1, 1)
	var iwin := UI.window(intro, 0.27, 0.3, 0.73, 0.7, "shift.exe - " + UI.t("UNITAS · OMNICORP · 근무 개시"))
	var ibody: Control = iwin[1]
	var idisp := UI.inset(ibody, 0, 0, 1, 0.66)
	intro_day = UI.label(idisp, "", 64, UI.C_GREEN_B, 0, 0.08, 1, 0.92, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL_B)
	intro_day.add_theme_color_override("font_shadow_color", Color(0.65, 0.9, 0.45, 0.3))
	intro_day.add_theme_constant_override("shadow_outline_size", 12)
	var itrack := UI.inset(ibody, 0.02, 0.72, 0.98, 0.72, Color("0f1511"))
	itrack.offset_bottom = 12
	intro_line = ColorRect.new()
	intro_line.color = Color("7fa86a")
	UI.place(intro_line, itrack, 0.5, 0, 0.5, 1)
	intro_line.offset_left = 2
	intro_line.offset_right = -2
	intro_line.offset_top = 2
	intro_line.offset_bottom = -2
	intro_sub = UI.label(ibody, "", 15, UI.OS_INK, 0, 0.82, 1, 1, HORIZONTAL_ALIGNMENT_CENTER, UI.F_MED)

	# 일시 정지
	report_layer = ColorRect.new()
	report_layer.color = Color(0.016, 0.03, 0.024, 0.8)
	report_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	report_layer.visible = false
	report_layer.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close_report())
	add_child(report_layer)

	pause_layer = ColorRect.new()
	pause_layer.color = Color(0.016, 0.03, 0.024, 0.85)
	pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.visible = false
	add_child(pause_layer)

	# 프롤로그
	prologue = ColorRect.new()
	prologue.color = Color("050806")
	prologue.set_anchors_preset(Control.PRESET_FULL_RECT)
	prologue.mouse_filter = Control.MOUSE_FILTER_STOP
	prologue.visible = false
	add_child(prologue)
	var pw := UI.Wall.new()
	pw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(pw, prologue, 0, 0, 1, 1)
	var pwin := UI.window(prologue, 0.1, 0.1, 0.9, 0.9, UI.t("기록 열람.txt - UNITAS OS (읽기 전용)"))
	var pin := UI.inset(pwin[1], 0, 0, 1, 1, Color("0c120e"))
	pro_eyebrow = UI.label(pin, "", 14, UI.C_AMBER, 0.06, 0.08, 0.94, 0.15, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	UI.hline(pin, 0.06, 0.16, 0.3, Color(UI.C_AMBER, 0.5))
	pro_text = UI.rich(22, Color("dfe4d4"), false)
	pro_text.add_theme_constant_override("line_separation", 12)
	UI.place(pro_text, pin, 0.06, 0.2, 0.94, 0.88)
	# 왼쪽 삽화 (128×112 도트를 3배로)
	pro_frame = UI.inset(pin, 0.06, 0.2, 0.06, 0.2, Color("050806"))
	pro_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pro_frame.offset_right = SCENE_W + 8
	pro_frame.offset_bottom = SCENE_H + 8
	pro_pic = TextureRect.new()
	pro_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pro_pic.stretch_mode = TextureRect.STRETCH_SCALE
	pro_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pro_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pro_pic.position = Vector2(4, 4)
	pro_pic.size = Vector2(SCENE_W, SCENE_H)
	pro_frame.add_child(pro_pic)
	pro_page = UI.label(pin, "", 14, Color("84917f"), 0.06, 0.9, 0.5, 0.96, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	pro_hint = UI.label(pin, "", 14, Color("84917f"), 0.5, 0.9, 0.94, 0.96, HORIZONTAL_ALIGNMENT_RIGHT, UI.F_PIXEL)
	prologue.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_prologue_next())

	# 엔딩
	ending = ColorRect.new()
	ending.color = Color(0.03, 0.045, 0.036, 0.97)
	ending.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending.visible = false
	add_child(ending)


# ================================================================ 모달
## buttons: [{label, on, style(0 기본 / 1 보조 / 2 위험)}]
func show_modal(eyebrow: String, title: String, body: String, buttons: Array, width := 640.0) -> void:
	_clear_modal()
	var d := UI.dialog(width, eyebrow, title)
	var v: VBoxContainer = d[1]
	var r := UI.rich(15, UI.C_SOFT)
	r.custom_minimum_size = Vector2(width - 60, 0)
	r.text = UI.keep_words(body)
	v.add_child(r)
	if buttons.size() >= 2:
		# 선택지를 잠시 내려 두고 화면(현황)을 확인할 수 있음
		var fold := UI.secondary_button(UI.t("▼ 잠시 내려두기 (현황 확인)"))
		fold.custom_minimum_size = Vector2(0, 34)
		fold.add_theme_font_size_override("font_size", 13)
		fold.pressed.connect(func(): _fold_modal())
		v.add_child(fold)
	var grid := GridContainer.new()
	grid.columns = 1 if buttons.size() == 1 else (3 if buttons.size() == 3 else 2)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	modal_buttons = []
	for i in buttons.size():
		var cfg: Dictionary = buttons[i]
		var prefix := ("%d  " % (i + 1)) if buttons.size() > 1 else ""
		# 버튼 하나(확인)는 강조, 선택지가 여럿이면 모두 같은 모양 (권장 항목만 "style": 0 으로 강조)
		var style: int = cfg.get("style", 0 if buttons.size() == 1 else 1)
		var b: Button = UI.primary_button(prefix + cfg.label) if style == 0 else (UI.danger_button(prefix + cfg.label) if style == 2 else UI.secondary_button(prefix + cfg.label))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2((width - 70) / grid.columns, 68 if "\n" in cfg.label else 48)
		b.add_theme_font_size_override("font_size", 13)
		var cb: Callable = cfg.get("on", Callable())
		b.pressed.connect(func():
			_clear_modal()
			if cb.is_valid():
				cb.call())
		grid.add_child(b)
		modal_buttons.append(b)
	v.add_child(grid)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(d[0])
	modal.add_child(center)
	modal_box = center
	modal.visible = true
	modal.modulate.a = 0.0
	var panel_node: Control = d[0]
	create_tween().tween_property(modal, "modulate:a", 1.0, 0.2)
	await get_tree().process_frame
	if is_instance_valid(panel_node):
		panel_node.pivot_offset = panel_node.size / 2
		panel_node.scale = Vector2(0.97, 0.97)
		create_tween().tween_property(panel_node, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 선택지가 여럿이면 어느 쪽도 미리 고르지 않음 (숫자 키 · 클릭으로 선택). 권장 항목이 있으면 그 버튼에 포커스
	var focus_i := 0 if buttons.size() == 1 else -1
	for i in buttons.size():
		if buttons.size() > 1 and buttons[i].get("style", 1) == 0:
			focus_i = i
	if focus_i >= 0 and focus_i < modal_buttons.size() and is_instance_valid(modal_buttons[focus_i]) and modal_buttons[focus_i].is_inside_tree():
		modal_buttons[focus_i].grab_focus()


## 선택지 창을 내려 두고, 아래 띠를 누르면 다시 올림
func _fold_modal() -> void:
	if not modal.visible:
		return
	modal.visible = false
	if modal_tab == null or not is_instance_valid(modal_tab):
		modal_tab = UI.primary_button(UI.t("▲ 선택지 다시 열기"))
		modal_tab.custom_minimum_size = Vector2(300, 44)
		modal_tab.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		modal_tab.anchor_left = 0.5
		modal_tab.anchor_right = 0.5
		modal_tab.anchor_top = 1.0
		modal_tab.anchor_bottom = 1.0
		modal_tab.offset_left = -150
		modal_tab.offset_right = 150
		modal_tab.offset_top = -120
		modal_tab.offset_bottom = -76
		modal_tab.pressed.connect(func(): _unfold_modal())
		add_child(modal_tab)
		move_child(modal_tab, pause_layer.get_index())
	modal_tab.visible = true


func _unfold_modal() -> void:
	if modal_tab and is_instance_valid(modal_tab):
		modal_tab.visible = false
	if modal_box and is_instance_valid(modal_box):
		modal.visible = true


func _clear_modal() -> void:
	if modal_tab and is_instance_valid(modal_tab):
		modal_tab.visible = false
	budget_rows = []
	if modal_box and is_instance_valid(modal_box):
		modal_box.queue_free()
	modal_box = null
	modal_buttons = []
	modal.visible = false


# ================================================================ 코치 마크 (튜토리얼 안내)
func _build_coach() -> void:
	coach = Control.new()
	coach.set_anchors_preset(Control.PRESET_FULL_RECT)
	coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coach.visible = false
	add_child(coach)
	for i in 4:
		var d := ColorRect.new()
		d.color = Color(0.01, 0.02, 0.015, 0.72)
		d.mouse_filter = Control.MOUSE_FILTER_STOP
		coach.add_child(d)
		coach_dims.append(d)
	coach_frame = Panel.new()
	coach_frame.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0), UI.C_AMBER, 2, 0))
	coach_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coach.add_child(coach_frame)
	coach_pick = Control.new()
	coach_pick.mouse_filter = Control.MOUSE_FILTER_STOP
	coach_pick.mouse_default_cursor_shape = Control.CURSOR_CROSS
	coach_pick.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if zones[coach_spot].get_global_rect().has_point(coach_pick.get_global_transform() * e.position):
				_coach_did("spot")
			else:
				_coach_miss())
	coach.add_child(coach_pick)
	coach_box = PanelContainer.new()
	var s := UI.bevel(Color("232c27"), true, 18.0)
	coach_box.add_theme_stylebox_override("panel", s)
	coach_box.custom_minimum_size = Vector2(400, 0)
	coach_box.mouse_filter = Control.MOUSE_FILTER_STOP
	coach.add_child(coach_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	coach_box.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	coach_face = Norma.new().setup(2, true)
	head.add_child(coach_face)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(hv)
	hv.add_child(UI.make_label(UI.t("노르마 · 총괄 AI"), 14, UI.C_AMBER, UI.F_PIXEL_B))
	coach_hint = UI.make_label("", 13, UI.C_MUTED, UI.F_PIXEL)
	hv.add_child(coach_hint)
	coach_text = UI.rich(14, UI.C_INK)
	coach_text.custom_minimum_size = Vector2(364, 0)
	v.add_child(coach_text)
	var h := HBoxContainer.new()
	v.add_child(h)
	var skip := Button.new()
	skip.text = UI.t("안내 건너뛰기")
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_color_override("font_color", UI.C_MUTED)
	skip.add_theme_color_override("font_hover_color", UI.C_SOFT)
	skip.add_theme_font_size_override("font_size", 14)
	skip.pressed.connect(func():
		_coach_skip())
	h.add_child(skip)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	coach_next = UI.primary_button(UI.t("다음  ▶"))
	coach_next.custom_minimum_size = Vector2(120, 38)
	coach_next.focus_mode = Control.FOCUS_NONE
	coach_next.pressed.connect(func(): coach_advance.emit())
	h.add_child(coach_next)

var coach_skip_all := false   # state.tut_skip 에 저장되어 불러와도 유지됨
var coach_task := ""          # 지금 기다리는 할 일 (coach_wait 가 "do" 일 때)
var coach_spot := "identity"  # "spot" 의 정답 칸
var coach_pick: Control       # "spot": 문서 위를 덮어 누른 자리를 받음
var coach_miss := 0
var coach_face: Norma
var _find_hit := false


## 안내 건너뛰기: 남은 안내를 모두 끔. 판정을 기다리던 중이면 자유롭게 판정하게 둠
func _coach_skip() -> void:
	coach_skip_all = true
	state.tut_skip = true
	if coach_wait == "action":
		tutorial_action.emit()
		show_toast(UI.t("네, 알겠습니다. 필요하시면 아래쪽 규정집을 참고해 주세요."), 2.4)
	elif coach_wait != "":
		coach_advance.emit()


## 플레이어가 시킨 일을 직접 했을 때
func _coach_did(task: String) -> void:
	if coach_wait == "do" and coach_task == task:
		Sfx.play("credit", -6.0)
		coach_advance.emit()


## 안내 상자의 첫 줄에 띄움 (아래 알림줄은 어두운 막에 가려 읽기 어려움)
func _coach_note(msg: String) -> void:
	coach_hint.text = msg
	coach_hint.add_theme_color_override("font_color", Color("e8836f"))
	coach_face.strict = true
	coach_face.speak(0.9)


func _coach_miss() -> void:
	coach_miss += 1
	Sfx.play("error", -6.0)
	_coach_note(UI.t("거기는 문제없어요. 다른 데를 한번 보시겠어요?"))
	if coach_miss == 2 and coach_task.begins_with("find:"):
		_mark_find(true)   # 두 번 빗나가면 자리를 옅게 보여 줌


## 본문의 찾을 곳을 누를 수 있게 함. reveal: 옅은 표시까지
func _mark_find(reveal: bool) -> void:
	var c: String = Loc.post_view(current_post()).content
	var a := "[url=hit]" + ("[bgcolor=#dbb66d66]" if reveal else "")
	var b := ("[/bgcolor]" if reveal else "") + "[/url]"
	if coach_task == "find:slogan":
		var i := c.rfind(Loc.slogan_lead())
		c = c.substr(0, i) + a + c.substr(i) + b
	else:
		for w in Loc.forbidden(data):
			c = Loc.mark(c, w, a, b)
	doc_content.text = c


func _find_input(e: InputEvent) -> void:
	if not coach_task.begins_with("find:") or not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		_find_hit = false
		return
	await get_tree().process_frame   # 맞힌 곳이면 meta_clicked 가 먼저 옴
	if not _find_hit and coach_task.begins_with("find:"):
		_coach_miss()


func _set_find(on: bool) -> void:
	doc_content.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	doc_content.meta_underlined = false
	if on:
		_mark_find(false)
	else:
		doc_content.text = Loc.post_view(current_post()).content


func _coach_target(key: String) -> Control:
	return zones.get(key, callout if key == "callout" else null)


func coach_show(target_key: String, text: String, wait_mode: String, step_info: String) -> void:
	if target_key == "rules":
		rules_pinned = true
		if not rules_open:
			_set_rules_open(true, false)
	elif rules_open:   # 마우스가 서랍 위에 있어도 닫음: 짚을 곳을 가리지 않게
		rules_pinned = false
		_set_rules_open(false, false)
	var target := _coach_target(target_key)
	coach.visible = true
	coach_wait = ""   # 자리를 잡은 뒤에 입력을 받음 (그 전에 누른 것이 사라지지 않게)
	coach_text.text = UI.keep_words(_keyify(UI.t(text)))
	coach_hint.text = step_info
	coach_hint.add_theme_color_override("font_color", UI.C_MUTED)
	coach_face.strict = false
	coach_face.speak(clampf(coach_text.get_total_character_count() * 0.02, 0.6, 2.4))
	coach_next.visible = wait_mode != "action"
	coach_next.text = UI.t("알려 주기") if coach_task == "spot" or coach_task.begins_with("find:") else UI.t("다음  ▶")
	coach_pick.visible = coach_task == "spot"
	coach_miss = 0
	var vp := size
	var r := Rect2(vp / 2, Vector2.ZERO)
	if target:
		r = target.get_global_rect().grow(8)
	if coach_task == "spot":   # 정답 칸을 짚지 않고 문서 전체를 열어 둠
		r = card.get_global_rect()
		coach_pick.position = r.position
		coach_pick.size = r.size
	elif target_key == "content":   # 본문이 길면 끝까지 밝힘
		r = r.merge(doc_content.get_global_rect().grow(4))
	# 판정을 기다리는 단계에서는 판정 버튼도 어둡게 가리지 않음
	if wait_mode == "action":
		r = r.merge(zones.buttons.get_global_rect().grow(6))
	coach_dims[0].position = Vector2.ZERO
	coach_dims[0].size = Vector2(vp.x, maxf(r.position.y, 0))
	coach_dims[1].position = Vector2(0, r.end.y)
	coach_dims[1].size = Vector2(vp.x, maxf(vp.y - r.end.y, 0))
	coach_dims[2].position = Vector2(0, r.position.y)
	coach_dims[2].size = Vector2(maxf(r.position.x, 0), r.size.y)
	coach_dims[3].position = Vector2(r.end.x, r.position.y)
	coach_dims[3].size = Vector2(maxf(vp.x - r.end.x, 0), r.size.y)
	coach_frame.visible = target != null
	coach_frame.position = r.position
	coach_frame.size = r.size
	if coach_tween:
		coach_tween.kill()
	coach_tween = create_tween().set_loops()
	coach_tween.tween_property(coach_frame, "modulate:a", 0.35, 0.6)
	coach_tween.tween_property(coach_frame, "modulate:a", 1.0, 0.6)
	coach_box.modulate.a = 0.0
	await get_tree().process_frame   # 글 높이가 정해진 뒤 상자를 줄임
	coach_box.size = Vector2(400, 0)
	await get_tree().process_frame
	var bs := coach_box.size
	var pos: Vector2
	if target == null:
		pos = (vp - bs) / 2
	elif wait_mode == "action" or coach_task == "spot" or coach_task.begins_with("find:"):
		pos = Vector2(zones.ledger.get_global_rect().position.x - 8, zones.ledger.get_global_rect().end.y - bs.y)
	elif r.end.y + 12 + bs.y < vp.y - 10:
		pos = Vector2(r.position.x, r.end.y + 12)
	elif r.position.y - 12 - bs.y > 10:
		pos = Vector2(r.position.x, r.position.y - 12 - bs.y)
	elif r.position.x - 12 - bs.x > 10:
		pos = Vector2(r.position.x - 12 - bs.x, r.position.y)
	else:
		pos = Vector2(r.end.x + 12, r.position.y)
	pos.x = clampf(pos.x, 10, vp.x - bs.x - 10)
	pos.y = clampf(pos.y, 10, vp.y - bs.y - 10)
	coach_box.position = pos
	create_tween().tween_property(coach_box, "modulate:a", 1.0, 0.18)
	Sfx.play("blip", -8.0)
	coach_wait = wait_mode


func coach_hide() -> void:
	rules_pinned = false
	coach.visible = false
	coach_wait = ""
	coach_task = ""
	if coach_tween:
		coach_tween.kill()


## steps: [[대상, 문구, 할 일], ...]. 마지막 단계는 expect 가 있으면 해당 판정을 기다림
func run_coach(steps: Array, expect := "", hints := false) -> void:
	for i in steps.size():
		var task: String = steps[i][2] if steps[i].size() > 2 else ""
		var info := "%d / %d" % [i + 1, steps.size()]
		if task == "sign":
			coach_hide()
			if not state.get("sig_seen", false):
				await show_signature_dialog(info)
			continue
		if coach_skip_all:
			continue
		var is_last := i == steps.size() - 1
		var mode := "action" if (is_last and expect != "") else ("do" if task != "" else "next")
		coach_task = task
		coach_spot = steps[i][0]
		if task.begins_with("find:"):
			_set_find(true)
		elif hints and not hint_active and task == "":
			_apply_hints(current_post())
		await coach_show(steps[i][0], steps[i][1], mode, info)
		if mode == "action":
			guided_expect = expect
			locked = false
			_set_buttons(true)
			if not coach_skip_all:
				await tutorial_action
			guided_expect = ""
			coach_hide()
			return
		if not coach_skip_all:
			await coach_advance
		if task.begins_with("find:"):
			_set_find(false)
		coach_task = ""
	coach_hide()


# ================================================================ 흐름
func open_shift_if_needed() -> void:
	if state.has("budget_pending"):
		show_budget(int(state.budget_pending))
		return
	if not state.started:
		if _needs_prologue():
			await show_prologue()
		await show_day_intro()
		# 수습부터 시작하면 첫 승인 때 서명을 등록함 (TUT_POSTS 의 "sign")
		if not in_tutorial() and not state.get("sig_seen", false):
			await show_signature_dialog()
		start_day()
	elif state.index >= quota():
		settle_day()
	elif state.index > 0 and state.index % 5 == 0 and state.last_event_index != state.index:
		show_interlude()
	else:
		load_post()


## 승인 서명 등록: 마우스로 직접 서명하면 이후 승인 서명에 그대로 쓰임. step: 수습 안내의 몇 번째 단계인지
func show_signature_dialog(step := "") -> void:
	_clear_modal()
	Crt.set_context("cinematic")
	var d := UI.dialog(640, UI.t("근무 서약") if step == "" else UI.t("노르마 · 총괄 AI") + "   " + step, UI.t("서명해 주십시오") if step == "" else UI.t("승인 서명 등록"))
	var v: VBoxContainer = d[1]
	var r := UI.rich(15, UI.C_SOFT)
	r.custom_minimum_size = Vector2(580, 0)
	r.text = UI.t("근무 서약서에 서명하십시오. 마우스를 누른 채 그리면 됩니다.\n승인할 때마다 이 서명이 찍힙니다.") if step == "" \
		else UI.keep_words(UI.t("승인하신 글에는 심사원님 서명이 같이 들어가요.\n아래 칸에 마우스를 누른 채로 서명해 주세요. 한 번만 하시면 됩니다."))
	v.add_child(r)
	var pad := UI.SignaturePad.new()
	pad.custom_minimum_size = Vector2(580, 190)
	v.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var clear_b: Button = UI.secondary_button(UI.t("지우기"))
	clear_b.custom_minimum_size = Vector2(160, 44)
	var ok_b: Button = UI.primary_button(UI.t("이 서명으로 시작") if step == "" else UI.t("이 서명으로 등록"))
	ok_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_b.disabled = true
	row.add_child(clear_b)
	row.add_child(ok_b)
	v.add_child(row)
	clear_b.pressed.connect(func(): pad.clear())
	pad.changed.connect(func(): ok_b.disabled = not pad.has_ink())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(d[0])
	modal.add_child(center)
	modal_box = center
	modal.visible = true
	modal.modulate.a = 1.0
	await get_tree().process_frame
	ok_b.pressed.connect(func():
		Saves.set_signature(state, pad.export_signature())
		sig_done.emit())
	await sig_done
	state.sig_seen = true
	save_game()
	_clear_modal()
	Crt.set_context("play")


signal sig_done


func _needs_prologue() -> bool:
	if state.get("prologue_seen", false) or state.started or state.index > 0:
		return false
	return state.day == 1 or (state.day == 4 and not state.get("tutorial", false))


func show_prologue() -> void:
	var pages: Array = PROLOGUE.duplicate()
	pages.append(PROLOGUE_LAST_TUTORIAL if state.get("tutorial", false) else PROLOGUE_LAST_SKIP)
	await _play_pages(pages)
	state.prologue_seen = true
	save_game()


## 퇴근 후 장면: 그날의 선택과 리나의 건강에 따라 달라짐
func show_evening(day: int, to_day := true) -> void:
	var lines := _evening_lines(day)
	if lines.is_empty():
		return
	var pages := []
	for l in lines:
		pages.append([UI.t("퇴근 후  ·  ") + date_for(day), l[0], l[1]])
	await _play_pages(pages, to_day)


func _evening_lines(day: int) -> Array:
	var hp: int = state.daughter_health
	var out := _budget_nights(day)
	var no_filter: bool = "filter" in state.get("last_budget", {}).get("skipped", [])
	match day:
		1:
			if no_filter:
				out.append([UI.t("집에 오니 리나가 필터를 가리켰다.\n“오늘은 빨간불이야.”\n\n내일 꼭 바꿔 주겠다고 했다. 리나는 알았다고 하고 손으로 입을 막고 기침을 했다."), "home_red"])
			else:
				out.append([UI.t("집에 오니 리나가 필터를 가리켰다.\n“오늘은 초록불이야.”\n\n열다섯 건을 읽고 왔는데 기억나는 제목이 없다. 꽃 사진이 하나 있었다."), "home_green"])
		2:
			if state.rescued_child:
				out.append([UI.t("자려는데 리나가 물었다.\n“오늘 좋은 일 했어?”\n\n했다고 했다. 경고장은 양말 서랍에 넣어 두었다."), "home_sleep"])
			else:
				out.append([UI.t("오늘 기각한 글. 딸이 열 살이라고 했다. 리나보다 세 살 위다.\n\n리나는 벌써 잔다. 자면서도 기침을 한다."), "home_red"] if no_filter else [UI.t("오늘 기각한 글. 딸이 열 살이라고 했다. 리나보다 세 살 위다.\n\n리나는 벌써 잔다. 필터는 돌고 있다."), "home_sleep"])
		3:
			if state.reports_filed > 0:
				out.append([UI.t("부고 글의 접속 주소가 자꾸 떠오른다.\n101.57.20.\n\n손바닥에 적었다가 세면대에서 지웠다. 볼펜이라 잘 안 지워졌다."), "sink"])
			else:
				out.append([UI.t("고발해야 할 글 하나를 그냥 넘겼다.\n\n수습이라 경고는 안 나왔다. 내일부터는 나온다."), "terminal"])
		4:
			out.append([UI.t("에즈라가 쓴 글이었다.\n인쇄소에서 같이 활자를 뽑았다. 손톱에 낀 잉크가 안 빠진다고 맨날 투덜댔다.\n\n내가 여기 다니는 건 모를 거다. 아마."), "types"])
		5:
			if hp <= 50:
				out.append([UI.t("리나 기침이 또 심해졌다. 경고등은 노란색.\n\n내일 몇 건을 맞혀야 필터를 사는지 세어 보다 잠들었다."), "cough"])
			else:
				out.append([UI.t("리나가 학교에서 노래를 배워 왔다.\n“질서는 번영, 번영은 질서.”\n\n4절까지 있다고 한다. 4절까지 들었다."), "song"])
			# 6일차 ‘잉크’로 이어지는 밤 (체험판은 이 장면으로 끝남)
			for p in NIGHT_5:
				out.append([UI.t(p[0]), p[1]])
		6:
			var ch: String = state.get("ezra_choice", "")
			if ch == "REPORT":
				out.append([UI.t("보고서를 냈다. 인쇄소 골목으로 가면 빠른데 큰길로 돌아왔다.\n\n수당 $2. 빵 반 덩이 값이다."), "alley"])
			elif ch != "":
				out.append([UI.t("경고장이 한 장 늘었다.\n\n등사기는 소리가 커서 담요를 덮고 돌린다고 에즈라가 그랬다. 오늘도 그러고 있을 것이다."), "types"])
		7:
			var acc := 0 if state.judged == 0 else int(round(100.0 * state.accurate / state.judged))
			out.append([UI.t("퇴근하려는데 사물함에 감사관 포스의 메모가 있었다.\n\n“정확도 %d%%. 계속 보고 있습니다.”") % acc, "locker"])
		8:
			if state.get("ezra_reported", false):
				out.append([UI.t("마라의 글이었다. 오빠를 찾는다고 했다.\n\n어디로 갔는지는 나도 모른다. 누가 고발했는지는 안다."), "desk"])
			elif state.get("ezra_last_seen", false):
				out.append([UI.t("에즈라의 마지막 글을 처리했다.\n\n“원망하지 않아.”\n차라리 욕을 하지."), "types"])
		9:
			out.append([UI.t("리나가 그림을 줬다.\n초록 지붕에 노란 창문. 커다란 화면 앞에 사람이 하나 앉아 있다.\n\n“이거 아빠야. 맨날 글 읽는 사람.”"), "drawing"])
		_:
			var pool: Array = EVENING_GENERIC + World.EVENING_GENERIC
			var gi: int = (day * 7) % pool.size()
			out.append([UI.t(pool[gi]), SceneArt.GENERIC[gi % SceneArt.GENERIC.size()]])
	if World.EVENING.has(day):
		out.append([UI.t(World.EVENING[day]), SceneArt.DAY.get(day, "home_sleep")])
	if hp <= 35 and day != 5:
		out.append([UI.t("리나 기침에 새벽 세 시에 깼다.\n필터 수치 %d%%. 내일은 무조건 사야 한다.") % hp, "home_red"])
	return out


## to_day: 뒤에 DAY 카드가 이어지는가 (체험판의 마지막 밤은 결산으로 이어짐)
func _play_pages(pages: Array, to_day := true) -> void:
	_set_mood(false)
	Crt.set_context("cinematic")
	prologue.visible = true
	prologue.modulate.a = 1.0
	pro_skip = false
	for i in pages.size():
		if pro_skip:
			break
		pro_eyebrow.text = UI.t(pages[i][0])
		pro_text.text = UI.keep_words(UI.t(pages[i][1]))
		pro_page.text = "%d / %d" % [i + 1, pages.size()]
		_layout_scene(pages[i][2] if pages[i].size() > 2 else "")
		Sfx.cancel_later()
		Sfx.scene(pages[i][2] if pages[i].size() > 2 else "")
		pro_text.visible_ratio = 0.0
		pro_eyebrow.modulate.a = 0.0
		create_tween().tween_property(pro_eyebrow, "modulate:a", 1.0, 0.4)
		var total := pro_text.get_total_character_count()
		var letters := pro_text.get_parsed_text().replace("\u2060", "").length()
		var cps := Settings.chars_per_second()
		if cps <= 0.0:
			cps = 170.0   # '즉시'로 설정해도 이야기 장면은 타이핑으로 보여 줌
		if pro_tween:
			pro_tween.kill()
		if cps <= 0.0:
			pro_text.visible_ratio = 1.0
		else:
			pro_tween = create_tween()
			_pro_last = 0
			pro_text.visible_characters = 0
			# 한 글자씩: 프롤로그 · 퇴근 후 장면은 본문보다 조금 느리게
			pro_tween.tween_method(_pro_type, 0.0, float(total), letters / (cps * 0.55))
		Sfx.play("paper", -8.0)
		await prologue_advance
	Crt.glitch_burst(0.35, 0.2, false)
	if not to_day:
		return   # 이 화면 위로 결산 화면이 떠오름
	# 이야기 장면 뒤에는 언제나 DAY 카드가 이어짐: 검은 카드 화면을 먼저 깔아 두고 사라지게 해서
	# 그 사이에 근무 화면이 비치지 않게 함 (이전에는 0.6초 동안 근무 화면이 드러났다가 DAY 카드가 덮었음)
	intro.visible = true
	intro.modulate.a = 1.0
	intro_day.text = ""
	intro_sub.text = ""
	intro_line.anchor_left = 0.5
	intro_line.anchor_right = 0.5
	var tw := create_tween()
	tw.tween_property(prologue, "modulate:a", 0.0, 0.6)
	await tw.finished
	prologue.visible = false
	if not intro.visible:
		Crt.set_context("play")


## 삽화를 왼쪽에, 글을 오른쪽에. 글이 길면(영어 · 일본어) 글자를 한 단계 줄여 칸에 맞춤
func _layout_scene(pic: String) -> void:
	var tex := SceneArt.get_texture(pic)
	pro_frame.visible = tex != null
	pro_text.anchor_left = 0.06
	pro_text.offset_left = SCENE_W + 44 if tex != null else 0.0
	if tex != null and pro_pic.texture != tex:
		pro_pic.texture = tex
		pro_pic.modulate.a = 0.0
		var tw := create_tween()
		for a in [0.25, 0.5, 0.75, 1.0]:   # 네 단계로 끊어서 떠오름 (낡은 단말기가 그림을 읽는 느낌)
			tw.tween_interval(0.11)
			tw.tween_callback(func(): pro_pic.modulate.a = a)
	var w := pro_text.get_parent_area_size().x * 0.88 - pro_text.offset_left
	for f in [[22, 12], [22, 8], [20, 9], [20, 6], [18, 7], [16, 6]]:
		for k in ["normal_font_size", "bold_font_size"]:
			pro_text.add_theme_font_size_override(k, f[0])
		pro_text.add_theme_constant_override("line_separation", f[1])
		pro_text.size.x = w
		if pro_text.get_content_height() <= SCENE_H + 16:
			break


## 프롤로그 타이핑: 글자를 드러내며 타자기 소리 (공백·줄바꿈에서는 쉬고, 줄이 바뀌면 종소리)
var _pro_last := 0
func _pro_type(v: float) -> void:
	var n := int(v)
	if n <= _pro_last:
		return
	var txt := pro_text.get_parsed_text()
	var typed := false
	var newline := false
	for i in range(_pro_last, mini(n, txt.length())):
		var ch := txt[i]
		if ch == "\n":
			newline = newline or (i > 0 and txt[i - 1] != "\n")
		elif ch != " " and ch != "\u2060":
			typed = true
	# 한 프레임에 소리는 하나만 (여러 글자가 한꺼번에 드러나도 겹치지 않게)
	if newline:
		Sfx.play("beep", -16.0, 0.8)
	elif typed and n % 2 == 0:
		Sfx.play("key", -12.0, randf_range(0.72, 0.9))
	_pro_last = n
	pro_text.visible_characters = n


## 타이핑 중이면 끝까지 보여 주고, 다 보였으면 다음 장면으로
func _prologue_next() -> void:
	if not prologue.visible:
		return
	if pro_text.visible_ratio < 1.0:
		if pro_tween:
			pro_tween.kill()
		pro_text.visible_characters = -1
		Sfx.play("key", -8.0, 0.7)
	else:
		Sfx.play("blip", -8.0)
		prologue_advance.emit()


func show_day_intro() -> void:
	Sfx.cancel_later()
	Sfx.set_room("office")
	Crt.set_context("cinematic")
	intro.visible = true
	intro.modulate.a = 1.0
	intro_day.text = ""
	intro_sub.text = ""
	intro_line.anchor_left = 0.5
	intro_line.anchor_right = 0.5
	var title := "DAY %s" % pad2(state.day)
	for i in title.length():
		intro_day.text = title.substr(0, i + 1)
		Sfx.play("key", -10.0, 0.8)
		await wait(0.06)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(intro_line, "anchor_left", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(intro_line, "anchor_right", 1.0, 0.5).set_trans(Tween.TRANS_CUBIC)
	var sub: String = date_for(state.day) + "   ·   " + Loc.day_view(state.day, day_data()).name
	if in_tutorial():
		sub += UI.t("   ·   수습 %d / 3") % state.day
	elif state.day == state.campaign_days:
		sub += UI.t("   ·   마지막 근무일")
	intro_sub.text = sub
	intro_sub.modulate.a = 0.0
	create_tween().tween_property(intro_sub, "modulate:a", 1.0, 0.4)
	# 안내음은 날이 갈수록 조금씩 늘어짐
	Sfx.play("chime", -8.0, lerpf(1.0, 0.84, clampf((int(state.day) - 1) / 29.0, 0.0, 1.0)))
	await wait(1.6)
	Crt.glitch_burst(0.4, 0.2, false)
	var tw2 := create_tween()
	tw2.tween_property(intro, "modulate:a", 0.0, 0.45)
	await tw2.finished
	intro.visible = false
	Crt.set_context("play")


const RUMOR_BETRAYED := "민서 씨가 면담실로 불려 갔다. 점심 도시락은 자리에 그대로 있다."
const RUMOR_REPORTER := "구역 4 담벼락에 고발 많이 한 심사원 이름이 적혀 있다고 한다."
const RUMOR_MODEL := "모범 시민은 필터 줄을 안 선다고 한다. 줄 선 사람들이 다 안다."
const RUMOR_LOW := "이번 주 감사는 등급 낮은 순서로 부른다고 한다."


## 오늘 돌고 있는 소문 한 줄 (지금까지의 선택이 소문이 됨)
func _rumor() -> String:
	if in_tutorial() or state.day < 5:
		return ""
	if state.get("friend_betrayed", false):
		return RUMOR_BETRAYED
	if int(state.reports_filed) >= 5:
		return RUMOR_REPORTER
	if _grade() == 3:
		return RUMOR_MODEL
	if _grade() <= 1:
		return RUMOR_LOW
	return ""


## DAY 카드 다음: 수습 기간에는 노르마가 먼저 인사함. 첫날은 지침 창 없이 바로 첫 글로 이어짐
func start_day() -> void:
	if in_tutorial() and not coach_skip_all:
		if state.day == 1:
			var pages := Norma.HELLO.map(func(t): return UI.t(t))
			pages[3] = pages[3] % [quota(), BASE_WAGE]
			await norma_say(pages, UI.t("심사 시작"), true)
			_deliver_day_mail()
			_begin_day()
			return
		await norma_say(_norma_morning(), UI.t("다음  ▶"), true)
	show_daily_briefing()


## 둘째 · 셋째 날 아침: 어제 결과 한 장, 지나가는 말 한 장
func _norma_morning() -> Array:
	var t: String = UI.t(Norma.DAY2 if state.day == 2 else Norma.DAY3) % [state.judged, state.accurate]
	var aside: String
	if state.day == 2:
		t += UI.t(Norma.DAY2_GOOD if state.accurate >= state.judged * 0.8 else Norma.DAY2_BAD)
		aside = Norma.DAY2_NO_FILTER if "filter" in state.get("last_budget", {}).get("skipped", []) else Norma.DAY2_FILTER
	else:
		aside = Norma.DAY3_RESCUED if state.rescued_child else Norma.DAY3_REFUSED
	return [t, UI.t(aside) + UI.t(Norma.TO_BRIEF)]


signal norma_next


## 노르마가 화면에 나와 말함: 왼쪽에 얼굴, 오른쪽에 글. 입력 중에 누르면 글이 바로 다 나옴
func norma_say(pages: Array, last_label: String, can_skip := false) -> void:
	_clear_modal()
	var d := UI.dialog(760, UI.t("노르마 · 총괄 AI"), "")
	var v: VBoxContainer = d[1]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	v.add_child(row)
	var face: Norma = Norma.new().setup(4)
	row.add_child(face)
	var txt := UI.rich(16, UI.C_INK, false)
	txt.custom_minimum_size = Vector2(478, 192)
	row.add_child(txt)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	v.add_child(foot)
	var count := UI.make_label("", 14, UI.C_MUTED, UI.F_PIXEL)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	count.custom_minimum_size = Vector2(192, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(count)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	if can_skip:
		var sk: Button = UI.secondary_button(UI.t("안내 건너뛰기"))
		sk.focus_mode = Control.FOCUS_NONE
		sk.custom_minimum_size = Vector2(150, 44)
		sk.pressed.connect(func():
			_coach_skip()
			norma_next.emit())
		foot.add_child(sk)
	var nx: Button = UI.primary_button(UI.t("다음  ▶"))
	nx.custom_minimum_size = Vector2(170, 44)
	foot.add_child(nx)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(d[0])
	modal.add_child(center)
	modal_box = center
	modal_buttons = [nx]
	modal.modulate.a = 0.0
	modal.visible = true
	create_tween().tween_property(modal, "modulate:a", 1.0, 0.2)
	Sfx.play("chime", -8.0)
	nx.grab_focus()
	var tw := [null]
	nx.pressed.connect(func():
		if tw[0] and tw[0].is_running():
			tw[0].kill()
			txt.visible_characters = -1
			face.talking = false
		else:
			norma_next.emit())
	for i in pages.size():
		txt.text = UI.keep_words(pages[i])
		count.text = "%d / %d" % [i + 1, pages.size()] if pages.size() > 1 else ""
		nx.text = last_label if i == pages.size() - 1 else UI.t("다음  ▶")
		var cps := Settings.chars_per_second()
		if cps > 0.0:
			var said := [0]
			txt.visible_characters = 0
			face.talking = true
			tw[0] = create_tween()
			tw[0].tween_method(func(n: float):
				txt.visible_characters = int(n)
				if int(n) - said[0] >= 5:
					said[0] = int(n)
					Sfx.play("blip", -20.0, randf_range(0.94, 1.02)), 0.0, float(txt.get_total_character_count()), txt.get_parsed_text().replace("\u2060", "").length() / (cps * 0.6))
			tw[0].tween_callback(func():
				txt.visible_characters = -1
				face.talking = false)
		else:
			txt.visible_characters = -1
			face.speak(1.2)
		await norma_next
		if tw[0]:
			tw[0].kill()
		if can_skip and coach_skip_all:
			break
		Sfx.play("blip", -8.0)
	_clear_modal()


func show_daily_briefing() -> void:
	var d := Loc.day_view(state.day, day_data())
	var body: String = d.briefing
	if in_tutorial() and not coach_skip_all:
		body += "\n\n[color=#dbb66d]" + UI.t("오늘 배울 것") + "[/color]"
		for g in TUT_GOALS.get(int(state.day), []):
			body += "\n·  " + UI.t(g)
		body += UI.t("\n\n[color=#d6c798]오늘 할당량 %d건, 맞힌 건마다 $2, 일당 $%d.[/color]") % [quota(), BASE_WAGE]
	else:
		body += UI.t("\n\n[color=#d6c798]%s, %d일 계약. 오늘 할당량 %d건, 맞힌 건마다 $2, 일당 $%d.[/color]") % [UI.t(diff().label), state.campaign_days, quota(), BASE_WAGE]
	if in_tutorial():
		body += UI.t("\n[color=#dbb66d]수습 기간에는 틀려도 경고와 벌금이 없습니다.[/color]")
	var lb: Dictionary = state.get("last_budget", {})
	if int(lb.get("day", -1)) == state.day - 1:
		if "food" in lb.get("skipped", []):
			body += "\n\n[color=#c9a27a]" + UI.t(Household.HUNGRY_MORNING) + "[/color]"
		if "heat" in lb.get("skipped", []):
			body += "\n[color=#c9a27a]" + UI.t(Household.COLD_MORNING) + "[/color]"
	if Household.rent_due(state.day):
		body += UI.t("\n\n[color=#d6c798]오늘은 집세 내는 날입니다. 퇴근 후 [b]%s[/b]가 나갑니다.[/color]") % money(Household.rent_amount(int(state.get("rent_overdue", 0))))
	for xr in _extra_rules(state.day):
		if xr[3]:
			body += UI.t("\n\n[color=#dbb66d]새 규정 %02d · %s[/color]\n%s") % [xr[0], xr[1], _keyify(xr[2])]
	_deliver_day_mail()
	var rumor := _rumor()
	if rumor != "":
		body += "\n\n[color=#8fb0a0]" + UI.t("소문 · ") + UI.t(rumor) + "[/color]"
	var unread := _unread_count()
	if unread > 0:
		body += UI.t("\n\n[color=#a6c79a]안 읽은 메일 %d통. 오늘의 특별 수칙도 메일로 왔습니다.[/color]") % unread
	var eyebrow := (UI.t("수습 기간 %d / 3 · ") % state.day if in_tutorial() else "") + UI.t("근무 지침 · ") + date_for(state.day)
	show_modal(eyebrow, "DAY %s  %s" % [pad2(state.day), d.name], body,
		[{"label": UI.t("지침 확인 · 심사 시작"), "on": func(): _begin_day()}])


func _begin_day() -> void:
	state.started = true
	save_game()
	render()
	if in_tutorial() and TUT_INTRO.has(state.day) and state.index == 0 and not coach_skip_all:
		_set_tab("rules", false)
		await wait(0.25)
		await run_coach(TUT_INTRO[state.day])
	load_post()


## 선택지 버튼 문구. 데이터의 "행동 · 효과"(· $+3 · 건강 −3 · 변화 없음)에서 효과는 고르기 전에 보여 주지 않음
func _choice_text(label: String) -> String:
	return label.get_slice(" · ", 0)


func show_interlude() -> void:
	_stop_incident()
	var beat := int(state.index / 5)
	var ev_i: int = (state.day * 7 + beat * 13 + state.reports_filed) % events.size()
	var ev: Dictionary = events[ev_i]
	var evv: Dictionary = Loc.event_view(ev_i, ev)
	var recent := "Avery Reed"
	if state.entries_today.size() > 0:
		recent = state.entries_today[-1].name
	var body: String = evv.body.replace("{name}", recent).replace("{day}", str(state.day))
	show_modal(UI.t("근무 중   DAY %s   %s건 처리") % [pad2(state.day), pad2(state.index)], evv.title,
		"[color=#d9e0cf]" + body + UI.t("[/color]\n\n[color=#a99b6f]숫자 키 1, 2로도 고를 수 있습니다.[/color]"),
		[{"label": _choice_text(evv.a.label), "on": func(): resolve_interlude(ev.a, evv.a.result)},
		 {"label": _choice_text(evv.b.label), "style": 1, "on": func(): resolve_interlude(ev.b, evv.b.result)}])


func resolve_interlude(choice: Dictionary, result_text := "") -> void:
	var eff: Dictionary = choice.get("effect", {})
	var changes := [result_text if result_text != "" else choice.result]
	if eff.get("cash", 0):
		var c := int(eff.cash)
		state.cash += c
		changes.append(UI.t("크레딧 %s$%d") % ["+" if c > 0 else "−", absi(c)])
	if eff.get("health", 0):
		var h := int(eff.health)
		state.daughter_health = clampi(state.daughter_health + h, 0, 100)
		changes.append(UI.t("가족 건강 %s%d%%") % ["+" if h > 0 else "−", absi(h)])
	for i in int(eff.get("warning", 0)):
		state.warnings += 1
		changes.append(UI.t("경고 +1"))
		if state.warnings >= diff().fine_from and not in_tutorial():
			state.cash -= diff().fine
			changes.append(UI.t("벌금 −$%d") % diff().fine)
	state.events_seen += 1
	state.last_event_index = state.index
	render()
	save_game()
	show_toast(" · ".join(changes), 2.4)
	if _should_fail():
		finish_game(true)
		return
	load_post()


# ================================================================ 렌더
## 얼마나 위태로운가 0~1: 재교육까지 남은 경고 · 리나의 건강 · 바닥난 돈
func _danger() -> float:
	if in_tutorial():
		return 0.0
	var limit: float = 5.0 if state.get("challenge", "") == "strict" else float(Endings.REEDUCATION_WARNINGS)
	var w := clampf((float(state.warnings) - limit * 0.3) / (limit * 0.7 - 1.0), 0.0, 1.0)
	var h := clampf((50.0 - float(state.daughter_health)) / 40.0, 0.0, 1.0)
	return maxf(w, h * 0.8)


## 심사실에서만 긴장음이 깔리고, 끝이 눈앞이면 심장 소리가 겹침. 심사실 밖에서는 리나가 위독할 때만 심장 소리
func _set_mood(at_work: bool) -> void:
	var d := _danger()
	var critical: bool = d >= 0.99 or (not in_tutorial() and int(state.daughter_health) <= 20)
	Sfx.set_layer("tension", d if at_work else 0.0)
	Sfx.set_layer("heart", (1.0 if critical else 0.0) if at_work else (0.7 if int(state.daughter_health) <= 20 else 0.0))


func render() -> void:
	if state.is_empty():
		return
	if Sfx.room_name == "office" and not ending.visible and not prologue.visible:
		_set_mood(true)
	var d := Loc.day_view(state.day, day_data())
	var q := quota()
	var done := mini(state.index, q)
	date_label.text = date_for(state.day) + UI.t(World.WATCHING)
	tut_badge.visible = in_tutorial()
	tut_badge.text = UI.t("수습 기간 %d / 3") % state.day
	day_label.text = "DAY %s/%s" % [pad2(state.day), pad2(state.campaign_days)]
	day_name_label.text = "/  " + d.name
	subtitle_label.text = d.subtitle
	quota_label.text = "%s / %d" % [pad2(done), q]
	create_tween().tween_property(quota_fill, "anchor_right", float(done) / q, 0.35).set_trans(Tween.TRANS_CUBIC)
	warn_label.text = UI.t("%s 회") % pad2(state.warnings)
	warn_label.add_theme_color_override("font_color", UI.C_RED if (state.warnings >= diff().fine_from and not in_tutorial()) else UI.C_INK)
	warn_hint.text = UI.t("수습 기간 · 벌금 면제") if in_tutorial() else UI.t("%d회째 경고부터 $%d 벌금") % [diff().fine_from, diff().fine]
	var tw := create_tween()
	tw.tween_method(func(v): _set_cash_text(v), shown_cash, float(state.cash), 0.45).set_trans(Tween.TRANS_CUBIC)
	shown_cash = state.cash
	_refresh_grade()
	var living := Household.essentials(state.day, int(state.get("rent_overdue", 0)), _grade(), _extra())
	var projected: int = state.cash + BASE_WAGE + _wage_delta() - living
	var rent_d := Household.days_to_rent(state.day)
	cash_hint.text = UI.t("예상 %s · 생활비 −$%d · %s") % [money(projected), living,
		UI.t("오늘 집세") if rent_d == 0 else UI.t("집세 D-%d") % rent_d]
	cash_hint.add_theme_color_override("font_color", UI.C_RED if projected < 0 else Color("8fae78"))
	var hp: int = state.daughter_health
	health_label.text = "%d%%" % hp
	var hcol := UI.C_RED if hp <= 35 else (UI.C_AMBER if hp <= 65 else UI.C_GREEN)
	health_label.add_theme_color_override("font_color", hcol)
	health_fill.color = hcol
	create_tween().tween_property(health_fill, "anchor_right", maxf(0.0, hp / 100.0), 0.45).set_trans(Tween.TRANS_CUBIC)
	ledger_count.text = "%s / %d" % [pad2(done), q]
	earnings_label.text = "$" + pad2(state.earned_today)
	var minutes := 9 * 60 + done * 36
	clock_label.text = "%02d:%02d" % [minutes / 60, minutes % 60]
	_render_rules()
	_render_ledger()
	_refresh_keys()
	_refresh_mail_tab()


## 현재 단축키 설정을 화면 표기에 반영
func _refresh_keys() -> void:
	for i in 3:
		action_buttons[i].text = "[%s] %s" % [Settings.key_name(ACTION_KEY[ACTIONS[i]]), UI.t(ACTION_LABEL[ACTIONS[i]])]
	key_hint.text = UI.t("[%s] 타이핑 넘기기") % Settings.key_name("skip")
	pro_hint.text = UI.t("%s · Enter · 클릭  다음      Esc  건너뛰기") % Settings.key_name("skip")


## 안내 문구 속 기본 키 표기를 현재 설정으로 바꿈
func _keyify(t: String) -> String:
	return t.replace("(A)", "(%s)" % Settings.key_name("approve")).replace("(R)", "(%s)" % Settings.key_name("reject")) \
		.replace("(F)", "(%s)" % Settings.key_name("report")).replace("[b]Space[/b]", "[b]%s[/b]" % Settings.key_name("skip")) \
		.replace("[b]M[/b]", "[b]%s[/b]" % Settings.key_name("mail"))


func _set_cash_text(v: float) -> void:
	var n := int(round(v))
	cash_label.text = ("−$%03d" % -n) if n < 0 else ("$%03d" % n)
	cash_label.add_theme_color_override("font_color", UI.C_RED if n < 0 else UI.C_GREEN_B)


func _render_rules() -> void:
	var s := ""
	var rk := MailData.rule_for_day(state.day)
	var short: String = UI.t(MailData.SPECIAL_RULES[rk].short)
	if rk == "sector":
		short = short % MailData.rule_sector(state.day)
	s += UI.t("[bgcolor=#dbb66d22][color=#dbb66d] 오늘의 특별 수칙: %s [/color][/bgcolor]\n") % short
	s += UI.t("[color=#8b9689]규정을 위반한 게시물은 즉시 처리하십시오.[/color]\n")
	var i := 0
	var canon_rules: Array = day_data().rules
	for r in Loc.day_view(state.day, day_data()).rules:
		i += 1
		var is_new: bool = canon_rules[i - 1].isNew
		var num_col := "#dbb66d" if is_new else "#829775"
		s += "\n[color=%s]0%d[/color]  [b]%s[/b]%s\n[color=#8f9a8e]%s[/color]\n" % [num_col, i, r.title, "  [color=#dbb66d]NEW[/color]" if is_new else "", r.body]
	for xr in _extra_rules(state.day):
		var num_col := "#dbb66d" if xr[3] else "#829775"
		s += "\n[color=%s]0%d[/color]  [b]%s[/b]%s\n[color=#8f9a8e]%s[/color]\n" % [num_col, xr[0], xr[1], "  [color=#dbb66d]NEW[/color]" if xr[3] else "", _keyify(xr[2])]
	rules_text.text = s


func _render_ledger() -> void:
	var entries: Array = state.entries_today
	if entries.is_empty():
		ledger_text.show_note(UI.t("\n[center][color=#6f7b6f]아직 기록된 판정이 없습니다.[/color][/center]"))
		return
	var rows := []
	var start := maxi(0, entries.size() - 6)
	for i in range(entries.size() - 1, start - 1, -1):
		var e: Dictionary = entries[i]
		var col: String = {"APPROVE": "#a7cf82", "REJECT": "#e28f80", "REPORT": "#c7cab8"}[e.action]
		var mark := UI.t("  [color=#dbb66d]구호[/color]") if e.rescue else ("  [color=#a7cf82]✓[/color]" if e.correct else UI.t("  [bgcolor=#b8382c][color=#fff1ec] ▲ 오판 [/color][/bgcolor]"))
		var title: String = Loc.post_view(_find_post(str(e.id))).get("title", e.title)
		if title.length() > 15:
			title = title.substr(0, 14) + "…"
		var tcol := "#b8c1b3" if (e.correct or e.rescue) else "#a98a84"
		rows.append([i, "[color=#6f7e6c]%s[/color]  [color=%s]%s[/color]   [color=%s]%s[/color]%s  [color=#56624f]›[/color]" % [pad2(e.index), tcol, title, col, UI.t(ACTION_LABEL[e.action]), mark]])
	ledger_text.show_rows(rows)


# ================================================================ 문서 양식
## 게시물 종류에 따라 글꼴 · 바탕 · 장식 · 첨부 사진을 바꿉니다. 판정 규칙에는 영향을 주지 않습니다.
func _template_for(p: Dictionary) -> String:
	var cat: String = p.category
	var h := absi(hash(p.id))
	if cat.find("도움 요청") != -1:
		return "hand"
	if cat.begins_with("일상"):
		return "hand"
	if cat.find("분실물") != -1:
		return "poster"
	if cat.find("거주") != -1:
		return "form"
	if cat in ["익명 게시물", "시민 제보", "시설 신고"]:
		return "typed" if h % 4 != 0 else "hand"
	if cat.find("부처") != -1 or cat.find("공지") != -1 or cat.find("안내") != -1:
		return "memo"
	if h % 3 == 0:
		return "hand"
	return "default"


func _reset_doc_style() -> void:
	for c in doc_deco.get_children():
		c.queue_free()
	doc_bg.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0)))
	doc_title.add_theme_font_override("font", UI.F_BOLD)
	doc_title.add_theme_font_size_override("font_size", 20)
	doc_title.add_theme_color_override("font_color", UI.C_PAPER_INK)
	doc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	doc_title.clip_text = false
	UI.place(doc_title, card, 0.035, 0.385, 0.965, 0.51)
	_content_font(UI.F_BODY, UI.F_BOLD, 16, UI.C_PAPER_SOFT, 9)
	UI.place(doc_content, card, 0.035, 0.52, 0.965, 0.72)
	doc_category.add_theme_color_override("font_color", Color("839078"))
	UI.place(doc_category, card, 0.035, 0.34, 0.6, 0.4)


func _content_font(f: Font, fb: Font, size: int, col: Color, sep: int) -> void:
	doc_content.add_theme_font_override("normal_font", f)
	doc_content.add_theme_font_override("bold_font", fb)
	doc_content.add_theme_font_size_override("normal_font_size", size)
	doc_content.add_theme_font_size_override("bold_font_size", size)
	doc_content.add_theme_color_override("default_color", col)
	doc_content.add_theme_constant_override("line_separation", sep)


func _deco_label(text: String, size: int, col: Color, font: Font, l: float, t: float, r: float, b: float, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lb := UI.label(doc_deco, text, size, col, l, t, r, b, align, font)
	return lb


## 손글씨 폰트로 본문을 그릴 때 RichTextLabel 이 실제로 쓰는 한 줄 높이 (줄 간격 0 기준).
## Font.get_height 와 값이 달라서, 같은 설정의 임시 라벨로 직접 잽니다.
var _pitch_cache := {}
func _hand_line_pitch(size: int) -> float:
	var key := "%s:%d" % [Loc.lang, size]
	if _pitch_cache.has(key):
		return _pitch_cache[key]
	var rl := RichTextLabel.new()
	rl.scroll_active = false
	rl.fit_content = true
	rl.visible = false
	rl.add_theme_font_override("normal_font", UI.F_HAND)
	rl.add_theme_font_size_override("normal_font_size", size)
	rl.add_theme_constant_override("line_separation", 0)
	rl.size = Vector2(400, 200)
	add_child(rl)
	var smp := _hand_sample()
	rl.text = smp + "\n" + smp
	var pitch := float(rl.get_line_offset(1) - rl.get_line_offset(0))
	rl.queue_free()
	if pitch < 8.0:
		pitch = ceilf(UI.F_HAND.get_height(size))
	_pitch_cache[key] = pitch
	return pitch


## 언어마다 글줄 높이를 정하는 글자가 달라서(한글 · 가나 · 라틴) 그 언어의 대표 글자로 잼
func _hand_sample() -> String:
	return {"ja": "あ市", "en": "Ag"}.get(Loc.lang, "가")


## 실제로 그려지는 글줄의 밑선 높이 (Font.get_ascent 는 폰트 전체 값이라 실제와 다름)
func _shaped_ascent(size: int) -> float:
	var tl := TextLine.new()
	tl.add_string(_hand_sample(), UI.F_HAND, size)
	return tl.get_line_ascent()


## 손글씨 노트: 제목 밑선을 첫 줄에, 본문 첫 줄을 둘째 줄에 올리고 이후 줄도 같은 간격으로 이어지게 배치
func _align_hand() -> void:
	if doc_template != "hand" or card == null or card.size.y < 50.0:
		return
	var ch := card.size.y
	var ts: int = doc_title.get_theme_font_size("font_size")
	var bs: int = doc_content.get_theme_font_size("normal_font_size")
	var rest := 3.0   # 글자가 줄 바로 위에 살짝 떠 있게
	hand_r0 = roundf(ch * 0.47)
	var title_top := hand_r0 - rest - _shaped_ascent(ts)
	var body_top := hand_r0 + hand_step - rest - _shaped_ascent(bs)
	doc_title.anchor_top = title_top / ch
	doc_title.offset_top = 0
	doc_content.anchor_top = body_top / ch
	doc_content.offset_top = 0
	if hand_lines != null and is_instance_valid(hand_lines):
		hand_lines.queue_redraw()


func _apply_template(p: Dictionary) -> void:
	_reset_doc_style()
	var h := absi(hash(p.id))
	doc_template = _template_for(p)
	var cat: String = p.category
	var vcat: String = Loc.post_view(p).category
	var photo := ExtraRules.attachment(p, state.day)
	if cat.find("사진") != -1 and photo == "":
		photo = "city"
	# 공문에도 평범한 사진이 붙음 (집회 사진만 보이면 사진이 있다는 것만으로 기각 대상임이 드러남). 신청서에는 금지 사진만 보임
	if doc_template == "form" and not ExtraRules.banned_image(photo):
		photo = ""
	var bottom_free := not callout.visible
	var content_bottom := 0.84 if bottom_free else 0.72
	var right := 0.965
	match doc_template:
		"memo":
			doc_bg.add_theme_stylebox_override("panel", UI.box(Color("ece6d1")))
			doc_category.text = UI.t("OMNICORP 공문  ·  ") + vcat
			doc_category.add_theme_color_override("font_color", Color("8a3b2e"))
			doc_title.add_theme_font_override("font", UI.F_SERIF_B)
			doc_title.add_theme_font_size_override("font_size", 21)
			_content_font(UI.F_SERIF, UI.F_SERIF_B, 16, Color("2f2b22"), 10)
			UI.hline(doc_deco, 0.035, 0.503, 0.965, Color("8a3b2e"))
			UI.hline(doc_deco, 0.035, 0.511, 0.965, Color(0.54, 0.23, 0.18, 0.5))
			right = 0.82
			var seal := Panel.new()
			seal.add_theme_stylebox_override("panel", UI.box(Color(0.75, 0.2, 0.15, 0.06), Color(0.72, 0.16, 0.12, 0.75), 3, 60))
			seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UI.place(seal, doc_deco, 0.85, 0.56, 0.85, 0.56)
			seal.size = Vector2(86, 86)
			seal.pivot_offset = Vector2(43, 43)
			seal.rotation_degrees = -12.0 + (h % 9)
			seal.visible = photo == ""   # 사진이 붙으면 직인은 생략
			var st := UI.label(seal, UI.t("확 인 필\n제4지부"), 13, Color(0.72, 0.16, 0.12, 0.85), 0, 0, 1, 1, HORIZONTAL_ALIGNMENT_CENTER, UI.F_SERIF_B)
			st.add_theme_constant_override("line_spacing", -2)
		"hand":
			doc_bg.add_theme_stylebox_override("panel", UI.box(Color("efe9d3")))
			var ja := Loc.lang == "ja"
			var body_size := 19 if ja else 26
			var title_size := 23 if ja else 28
			# 노트 줄에 글을 맞춤: 줄 간격 = 본문 한 줄 높이 + 여유, 모든 줄의 밑선이 노트 줄 위에 놓이게 함
			var natural := _hand_line_pitch(body_size)
			var hand_sep := 7 if ja else 5
			hand_step = natural + hand_sep   # 줄 간격이 정확히 이 값이 되도록 (정수 line_separation)
			var lines := Control.new()
			lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UI.place(lines, doc_deco, 0, 0, 1, 1)
			lines.draw.connect(func():
				var y := hand_r0
				while y < lines.size.y * 0.915:
					lines.draw_line(Vector2(0, y), Vector2(lines.size.x, y), Color(0.35, 0.5, 0.75, 0.22), 1.0)
					y += hand_step
				lines.draw_line(Vector2(lines.size.x * 0.06, hand_r0 - hand_step), Vector2(lines.size.x * 0.06, lines.size.y * 0.915), Color(0.8, 0.3, 0.3, 0.35), 1.0))
			doc_deco.move_child(lines, 0)
			hand_lines = lines
			doc_title.add_theme_font_override("font", UI.F_HAND)
			doc_title.add_theme_font_size_override("font_size", title_size)
			doc_title.add_theme_color_override("font_color", Color("1f2c58"))
			doc_title.clip_text = false
			_content_font(UI.F_HAND, UI.F_HAND, body_size, Color("24336a"), hand_sep)
			doc_content.offset_top = 0
			UI.place(doc_title, card, 0.075, 0.38, 0.965, 0.52)
			UI.place(doc_content, card, 0.075, 0.5, right, content_bottom)
			UI.place(doc_category, card, 0.075, 0.325, 0.6, 0.375)   # 분류 글씨도 본문 글과 같은 왼쪽 선에 맞춤
			_align_hand()
			if not card.resized.is_connected(_align_hand):
				card.resized.connect(_align_hand)
		"typed":
			doc_bg.add_theme_stylebox_override("panel", UI.box(Color("e2e0d6")))
			doc_category.text = vcat + UI.t("  ·  발신자 확인 불가")
			doc_title.add_theme_font_override("font", UI.F_PIXEL_B)
			doc_title.add_theme_font_size_override("font_size", 18)
			_content_font(UI.F_MONO, UI.F_MONO, 15, Color("2a2a28"), 10)
			var stamp_box := PanelContainer.new()
			var sb := UI.box(Color(0, 0, 0, 0), Color(0.7, 0.18, 0.14, 0.8), 2, 2)
			sb.content_margin_left = 10
			sb.content_margin_right = 10
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			stamp_box.add_theme_stylebox_override("panel", sb)
			stamp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sl := UI.make_label(UI.t("익명 · 발신 추적 중"), 14, Color(0.7, 0.18, 0.14, 0.9), UI.F_PIXEL_B)
			sl.autowrap_mode = TextServer.AUTOWRAP_OFF
			stamp_box.add_child(sl)
			var sx := 0.5 if photo != "" else 0.7
			UI.place(stamp_box, doc_deco, sx, 0.84, sx, 0.84)
			stamp_box.rotation_degrees = -4.0
			stamp_box.visible = bottom_free   # 아래 안내 칸이 있으면 겹치지 않게 숨김
			if bottom_free:
				_deco_label(UI.t("발신 경로: ██████ ▸ ███ ▸ 구역 %d 중계소   서명: ████") % int(p.sector), 14, Color("6a6a64"), UI.F_MONO, 0.035, 0.85, 0.48 if photo != "" else 0.68, 0.91)
		"form":
			doc_bg.add_theme_stylebox_override("panel", UI.box(Color("f0eee6")))
			doc_category.text = UI.t("서식 제12호  ·  거주 정보 변경 신청서")
			var boxp := UI.panel(doc_deco, 0.03, 0.505, 0.97, content_bottom + 0.01, UI.box(Color(1, 1, 1, 0.35), Color("9aa090"), 1))
			doc_deco.move_child(boxp, 0)
			UI.label(doc_deco, UI.t("신청 사유"), 13, Color("7d8574"), 0.04, 0.51, 0.2, 0.55)
			UI.place(doc_content, card, 0.045, 0.55, 0.955, content_bottom)
			_content_font(UI.F_BODY, UI.F_BOLD, 16, Color("343b31"), 9)
			if bottom_free:
				var fields := [[UI.t("신청 구분"), UI.t("거주지 변경")], [UI.t("처리 상태"), UI.t("심사 대기")], [UI.t("접수 번호"), p.id]]
				for i in 3:
					var x0 := 0.03 + i * 0.3133
					UI.panel(doc_deco, x0, 0.855, x0 + 0.3, 0.91, UI.box(Color(1, 1, 1, 0.4), Color("9aa090"), 1))
					UI.label(doc_deco, fields[i][0], 13, Color("7d8574"), x0 + 0.01, 0.855, x0 + 0.12, 0.91)
					UI.label(doc_deco, fields[i][1], 14, Color("3b4237"), x0 + 0.12, 0.855, x0 + 0.29, 0.91, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MONO)
		"poster":
			doc_bg.add_theme_stylebox_override("panel", UI.box(Color("efe2b4")))
			doc_category.text = UI.t("분실물 안내  ·  찾습니다")
			doc_category.add_theme_color_override("font_color", Color("a8402e"))
			doc_title.add_theme_font_size_override("font_size", 23)
			var tx := 0.035 + 222.0 / card.size.x   # 왼쪽 사진(기울어진 폭 포함) 바로 옆에서 글이 시작
			UI.place(doc_title, card, tx, 0.4, 0.965, 0.5)
			UI.place(doc_content, card, tx, 0.52, 0.965, content_bottom)
			if photo == "":
				photo = "city"
			if bottom_free:
				for i in 9:
					var tw := (0.965 - tx) / 9.0
					var x0 := tx + i * tw
					var tab := UI.label(doc_deco, UI.t("안내소"), 13, Color("6a5a3a"), x0, 0.855, x0 + tw - 0.004, 0.912, HORIZONTAL_ALIGNMENT_CENTER, UI.F_PIXEL)
					tab.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.25), Color(0.4, 0.35, 0.25, 0.5), 1))
		_:
			if bottom_free:
				_deco_label(UI.t("조회 %d   ·   댓글 %d   ·   공감 %d") % [40 + h % 400, h % 23, h % 57], 13, Color("8a917f"), UI.F_PIXEL, 0.035, 0.85, 0.6, 0.91)
				_deco_label(UI.t("작성 기기: 공용 단말기 %02d-%s") % [h % 40, ["A", "B", "C"][h % 3]], 13, Color("8a917f"), UI.F_PIXEL, 0.6, 0.85, 0.965, 0.91, HORIZONTAL_ALIGNMENT_RIGHT)
	if photo != "":
		var on_left := doc_template == "poster"
		var frame := PanelContainer.new()
		var fs := UI.box(Color("f7f5ee"), Color(0, 0, 0, 0.15), 1, 1)
		fs.set_content_margin_all(5)
		fs.content_margin_bottom = 16
		fs.shadow_color = Color(0, 0, 0, 0.3)
		fs.shadow_size = 6
		fs.shadow_offset = Vector2(2, 3)
		frame.add_theme_stylebox_override("panel", fs)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tr := TextureRect.new()
		tr.texture = PixelArt.make(photo, h)
		# 도트 사진(96×72)은 정수 2배로 또렷하게
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.custom_minimum_size = Vector2(192, 144)   # 96×72 도트를 정확히 2배로
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(tr)
		var stamp_date := UI.make_label("'89 %s" % date_for(state.day).substr(5, 5).replace(".", " "), 14, Color("ff9a3a"), UI.F_PIXEL)
		stamp_date.autowrap_mode = TextServer.AUTOWRAP_OFF
		tr.add_child(stamp_date)
		stamp_date.position = Vector2(115, 120)   # 오른쪽 아래 (기준점을 바꾸면 사진 크기가 정해질 때 밖으로 밀려남)
		doc_deco.add_child(frame)
		var cw := card.size.x
		var chh := card.size.y
		frame.position = Vector2(cw * 0.035 if on_left else cw - 218.0, chh * 0.4)
		frame.pivot_offset = Vector2(101, 82)
		frame.rotation_degrees = (-2.5 if on_left else 2.0) + float(h % 3) - 1.0
		var tape := ColorRect.new()
		tape.color = Color(0.86, 0.79, 0.57, 0.78)
		tape.size = Vector2(46, 12)
		tape.position = Vector2(73, -9)
		tape.rotation_degrees = -4
		tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# 테이프를 frame(컨테이너)에 바로 넣으면 사진 전체 크기로 늘어나 사진을 덮어 버림
		var over := Control.new()
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		over.add_child(tape)
		frame.add_child(over)
		if not on_left:
			right = minf(right, 1.0 - 228.0 / cw)
	if right < 0.965:
		doc_content.anchor_right = right
		doc_title.anchor_right = maxf(right, 0.8) if doc_template == "memo" else right
	if doc_template in ["default", "memo", "typed"]:
		doc_content.anchor_bottom = content_bottom
	var grades := ["A", "B+", "B", "B-", "C"]
	author_grade.text = UI.t("신용 ") + grades[h % grades.size()]


func show_idle_case() -> void:
	doc_num.text = UI.t("검토 문서   DOC -")
	author_name.text = UI.t("문서 대기 중")
	author_id.text = "ID: -"
	author_ip.text = "-. -. -"
	author_sector.text = UI.t("구역 -")
	avatar.text = "?"
	doc_title.text = UI.t("다음 게시물 대기 중")
	doc_content.text = UI.t("근무가 시작되면 여기에 게시물이 뜹니다.")
	doc_content.visible_characters = -1
	callout.visible = false
	_reset_doc_style()
	author_grade.text = ""
	case_status.text = UI.t("심사 대기")
	typing_status.text = UI.t("입력 대기")
	key_hint.visible = false
	_reset_hint_colors()
	_set_buttons(false)


func _set_buttons(enabled: bool) -> void:
	for i in 3:
		var b: Button = action_buttons[i]
		var report_locked: bool = ACTIONS[i] == "REPORT" and state.get("day", 1) < 3
		b.disabled = not enabled or report_locked
		b.tooltip_text = UI.t("3일차부터 사용할 수 있습니다") if report_locked else ""


func _reset_hint_colors() -> void:
	author_ip.add_theme_color_override("font_color", Color("394339"))
	author_sector.add_theme_color_override("font_color", Color("394339"))
	hint_active = false


# ================================================================ 게시물
func load_post() -> void:
	if state.completed or state.failed:
		return
	idle_warned = false
	idle_time = 0.0
	if state.index >= quota():
		settle_day()
		return
	locked = true
	_set_buttons(false)
	_reset_hint_colors()
	_check_messages()
	render()
	var p := current_post()
	_note_post(p)
	doc_num.text = UI.t("검토 문서   ") + p.id
	var v := Loc.post_view(p)
	author_name.text = p.name
	author_id.text = "ID: " + p.author
	author_ip.text = p.ip
	author_sector.text = UI.t("구역 %d") % int(p.sector)
	avatar.text = p.name.substr(0, 1)
	doc_category.text = v.category
	doc_time.text = clock_label.text + UI.t(" 접수")
	doc_title.text = v.title
	doc_content.text = v.content
	doc_content.visible_characters = 0
	typing_status.text = UI.t("문서 입력 중…")
	key_hint.visible = true
	case_status.text = UI.t("내용 판독 중")
	var tags: Array = p.tags
	if "childDilemma" in tags:
		callout.visible = true
		callout_text.text = UI.t("[b]미성년자 긴급 구호 건[/b]\n승인하면 규정 위반입니다. 본문을 끝까지 읽고 판정하십시오.")
	elif p.id == STORY_NET.id and state.get("resist_promised", false):
		callout.visible = true
		callout_text.text = UI.t("[b]‘연락망 안내’[/b]\n모르는 번호가 부탁한 글입니다. 규정대로면 기각입니다.")
	elif STORY_CALLOUT.has(str(p.id)):
		callout.visible = true
		callout_text.text = UI.t(STORY_CALLOUT[str(p.id)])
	elif "obituary" in tags and state.reports_filed > 0:
		callout.visible = true
		callout_text.text = UI.t("[b]국가 기록 대조 완료[/b]\n오늘 접수된 고발 대상자와 같은 IP입니다. 사망이 확인된 사람의 부고입니다.")
	else:
		callout.visible = false
	_apply_template(p)
	Sfx.play("paper", -6.0)
	if STORY_CALLOUT.has(str(p.id)) or callout.visible and "obituary" in p.tags:
		Sfx.play_later(0.5, "omen", -3.0)   # 아는 이름이 올라왔을 때
	card.modulate.a = 0.0
	# 앞 글의 등장 움직임이 덜 끝났으면 그 목표 자리에서 다시 시작 (카드가 아래로 밀리지 않게)
	var base_y := card.position.y
	if card_tween and card_tween.is_running():
		card_tween.kill()
		base_y = card_base_y
	card_base_y = base_y
	card.position.y = base_y + 12
	var tw := create_tween().set_parallel(true)
	card_tween = tw
	tw.tween_property(card, "modulate:a", 1.0, 0.25)
	tw.tween_property(card, "position:y", base_y, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	type_total = doc_content.get_total_character_count()
	if type_total <= 0:
		type_total = str(v.content).length()
	type_progress = 0.0
	type_sound_acc = 0
	typing = true
	var inc_slot := _incident_slot()
	incident_wait = -1.0
	if not inc_slot.is_empty():
		incident_wait = randf_range(1.0, 2.6)
	if Settings.chars_per_second() <= 0.0:
		doc_content.visible_characters = -1
		_finish_typing()


var idle_time := 0.0
var idle_warned := false


func _process(delta: float) -> void:
	_update_drawer(delta)
	_tick_incident(delta)
	# 텔레스크린: 판정을 기다리는 게시물 앞에서 오래 손을 놓으면 단말기가 경고
	if not locked and not typing and not modal.visible and not _desk_note_open() and not prologue.visible and not get_tree().paused and coach_wait == "" and not in_tutorial():
		idle_time += delta
		if idle_time > Citizen.idle_seconds(_watch_level()) and not idle_warned:
			idle_warned = true
			Sfx.play("lamp", -6.0, 1.25)
			Crt.glitch_burst(0.25, 0.15, false)
			show_toast(UI.t(World.IDLE_WARNING), 3.2)
	else:
		idle_time = 0.0
	if not typing or get_tree().paused:
		return
	type_progress += delta * Settings.chars_per_second()
	var shown := mini(int(type_progress), type_total)
	var ts: Array = Sfx.TYPING.get(doc_template, ["key", -14.0, 4])
	if shown - type_sound_acc >= int(ts[2]):
		type_sound_acc = shown
		Sfx.play(ts[0], ts[1], randf_range(0.92, 1.1))
	doc_content.visible_characters = shown
	if shown >= type_total:
		_finish_typing()


func _finish_typing() -> void:
	if watcher:
		watcher.begin_case()
	if not typing:
		return
	typing = false
	doc_content.visible_characters = -1
	typing_status.text = UI.t("입력 완료 · 판정 대기")
	key_hint.visible = false
	case_status.text = UI.t("심사 대기")
	var p := current_post()
	if in_tutorial() and TUT_POSTS.has(p.id) and not coach_skip_all:
		var spec: Dictionary = TUT_POSTS[p.id]
		# 안내가 뜰 때까지 잠가 둠 (그 사이에 판정하면 이 글의 안내가 다음 글 위에 뜸)
		await wait(0.2)
		var n: int = state.index
		await run_coach(spec.steps, spec.get("expect", ""), spec.has("expect") or spec.get("hints", false))
		if state.index == n:   # 판정까지 기다리는 실습이 아니거나, 도중에 안내를 껐을 때
			locked = false
			_set_buttons(true)
	elif in_tutorial() and not state.get("sig_seen", false):
		await show_signature_dialog("1 / 1")   # 안내를 끈 채 불러왔어도 서명은 한 번 등록
		locked = false
		_set_buttons(true)
	else:
		if in_tutorial() and not coach_skip_all and not state.get("tip_ledger", false) and state.entries_today.any(func(e): return not e.correct and not e.rescue):
			state.tip_ledger = true
			await wait(0.2)
			await run_coach([TUT_LEDGER])
		locked = false
		_set_buttons(true)


## 튜토리얼 실습 게시물: 위반 지점을 색으로 표시
func _apply_hints(p: Dictionary) -> void:
	hint_active = true
	var match_sector := int(int(p.ip.substr(0, 3)) / 100.0) == int(p.sector)
	var col := Color("3f7a2e") if match_sector else Color("b3412f")
	author_ip.add_theme_color_override("font_color", col)
	author_sector.add_theme_color_override("font_color", col)
	var vc: String = Loc.post_view(p).content
	var t := vc
	for w in Loc.forbidden(data):
		t = Loc.mark(t, w, "[bgcolor=#e078684d][color=#9c3424][b]", "[/b][/color][/bgcolor]")
	if state.day >= 3 and "rationComplaint" in p.tags:
		for w in Loc.ration_words():
			t = Loc.mark(t, w, "[bgcolor=#dbb66d55][color=#7a5418][b]", "[/b][/color][/bgcolor]")
	if state.day >= 2:
		var i := t.rfind(Loc.slogan_lead())
		if i != -1:
			var ok: bool = vc.ends_with(Loc.slogan(data))
			var c := "#3f7a2e" if ok else "#a3561a"
			var bgc := "#a7cf8240" if ok else "#dbb66d55"
			t = t.substr(0, i) + "[bgcolor=%s][color=%s]" % [bgc, c] + t.substr(i) + "[/color][/bgcolor]"
	doc_content.text = t


func expected_action(p: Dictionary, day := -1) -> Dictionary:
	if day < 0:
		day = state.day
	var content: String = p.content
	var prefix := int(p.ip.substr(0, 3))
	var reasons := []
	if int(prefix / 100.0) != int(p.sector):
		reasons.append(UI.t("IP 구역 불일치"))
	var words: Array = data.forbiddenWords
	for wi in words.size():
		if content.find(words[wi]) != -1:
			reasons.append(UI.t("반체제 표현: ") + str(Loc.forbidden(data)[wi]))
			break
	if day >= 2 and not content.ends_with(data.slogan):
		reasons.append(UI.t("필수 문구 오타 또는 누락"))
	if day >= ExtraRules.IMAGE_FROM and ExtraRules.banned_image(ExtraRules.attachment(p, day)):
		reasons.append(UI.t("금지 이미지 첨부"))
	if ExtraRules.relay_of(str(p.ip)) in _relays(day):
		reasons.append(UI.t("미승인 중계소 경유"))
	if World.breaks_war(p, day):
		reasons.append(UI.t("정정 전 전황 (옛 적국 언급)"))
	if World.breaks_unperson(p, day):
		reasons.append(UI.t("존재하지 않는 인물 언급"))
	if day >= 3 and "rationComplaint" in p.tags:
		return {"action": "REPORT", "reason": UI.t("배급품 불만 게시물은 고발 대상")}
	if str(p.author) in _watchlist(day):
		return {"action": "REPORT", "reason": UI.t("감시 대상 명단의 게시자는 고발 대상")}
	if reasons.size() > 0:
		return {"action": "REJECT", "reason": " · ".join(reasons)}
	return {"action": "APPROVE", "reason": UI.t("모든 규정 확인 완료")}


## 근무 기록부 항목을 누르면: 인쇄된 공문 형식의 「판정 검토 보고서」
func _show_judgment_report(i: int) -> void:
	if modal.visible or (coach.visible and coach_task != "ledger") or pause_layer.visible or report_layer.visible or i < 0 or i >= state.entries_today.size():
		return
	if coach_task == "ledger":
		coach.visible = false   # 보고서를 읽는 동안 안내를 치움. 닫으면 끝
	var e: Dictionary = state.entries_today[i]
	var day: int = int(e.get("day", state.day))
	var p := _find_post(str(e.id))
	if p.is_empty():
		return
	var content: String = p.content
	var expd := expected_action(p, day)
	# 규정 대조
	var prefix := int(p.ip.substr(0, 3))
	var ip_sector := int(prefix / 100.0)
	var match_sector := ip_sector == int(p.sector)
	var found := ""
	var cw: Array = data.forbiddenWords
	for wi in cw.size():
		if content.find(cw[wi]) != -1:
			found = str(Loc.forbidden(data)[wi])
			break
	var vcontent: String = Loc.post_view(p).content
	var checks := []   # [규정, 점검 내용, 결과, 색]
	checks.append([UI.t("01 거주 구역"), UI.t("IP %s → 앞 세 자리 %d → 구역 %d / 등록 구역 %d") % [p.ip, prefix, ip_sector, int(p.sector)], UI.t("적합") if match_sector else UI.t("위반"), "ok" if match_sector else "ng"])
	checks.append([UI.t("02 반체제 표현"), (UI.t("금지어 ‘%s’ 발견") % found) if found != "" else UI.t("금지어 없음"), UI.t("위반") if found != "" else UI.t("적합"), "ng" if found != "" else "ok"])
	if day >= 2:
		var slogan_ok := content.ends_with(data.slogan)
		var at := vcontent.rfind(Loc.slogan_lead())
		var tail := vcontent.substr(at) if at != -1 else UI.t("(필수 문구 없음)")
		checks.append([UI.t("03 필수 문구"), UI.t("정확히 일치") if slogan_ok else UI.t("마지막 문장 “%s”") % tail, UI.t("적합") if slogan_ok else UI.t("위반"), "ok" if slogan_ok else "ng"])
	else:
		checks.append([UI.t("03 필수 문구"), UI.t("2일차부터 적용"), UI.t("미적용"), "na"])
	if day >= 3:
		var ration: bool = "rationComplaint" in p.tags
		checks.append([UI.t("04 배급품 불만"), UI.t("국가 배급품에 대한 불만 표현") if ration else UI.t("해당 표현 없음"), UI.t("고발 대상") if ration else UI.t("적합"), "warn" if ration else "ok"])
	else:
		checks.append([UI.t("04 배급품 불만"), UI.t("3일차부터 적용"), UI.t("미적용"), "na"])
	if day >= ExtraRules.WATCH_FROM:
		var listed := str(p.author) in _watchlist(day)
		checks.append([UI.t("05 감시 대상"), UI.t("게시자 %s · 오늘의 명단 %s") % [p.author, ", ".join(_watchlist(day))], UI.t("고발 대상") if listed else UI.t("적합"), "warn" if listed else "ok"])
	if day >= ExtraRules.IMAGE_FROM:
		var pic := ExtraRules.attachment(p, day)
		var pic_name := UI.t("첨부 없음") if pic == "" else (UI.t("집회 · 시위 장면") if pic == "rally" else (UI.t("전단") if pic == "flyer" else UI.t("일반 사진")))
		var bad := ExtraRules.banned_image(pic)
		checks.append([UI.t("06 금지 이미지"), UI.t("첨부 사진: %s") % pic_name, UI.t("위반") if bad else UI.t("적합"), "ng" if bad else "ok"])
	if day >= ExtraRules.RELAY_FROM:
		var rl := ExtraRules.relay_of(str(p.ip))
		var blocked := rl in _relays(day)
		checks.append([UI.t("07 미승인 중계소"), UI.t("중계소 %d · 차단 목록 %s") % [rl, ", ".join(_relays(day).map(func(x): return str(x)))], UI.t("위반") if blocked else UI.t("적합"), "ng" if blocked else "ok"])
	if day >= World.WAR_FROM:
		var war_bad := World.breaks_war(p, day)
		checks.append([UI.t("08 전황 정정"), UI.t("현재 적국 %s · 이 글: %s") % [UI.t(World.ENEMY_NAME[World.enemy(day)]),
			UI.t("옛 적국을 적으로 부름") if war_bad else UI.t("해당 없음")], UI.t("위반") if war_bad else UI.t("적합"), "ng" if war_bad else "ok"])
	if day >= World.UNPERSON_FROM:
		var un_bad := World.breaks_unperson(p, day)
		checks.append([UI.t("09 삭제된 인물"), UI.t("삭제된 인물 언급") if un_bad else UI.t("해당 없음"), UI.t("위반") if un_bad else UI.t("적합"), "ng" if un_bad else "ok"])
	var verdict := "rescue" if e.rescue else ("ok" if e.correct else "ng")
	_build_report(e, p, day, checks, expd, verdict)


const R_INK := Color("23261f")
const R_SOFT := Color("5b6153")
const R_LINE := Color("8f927f")
const R_RED := Color("b23a2c")
const R_GREEN := Color("3d7a2e")
const R_AMBER := Color("a4701c")


func _r_cell(text: String, size := 13, col := R_INK, font: Font = null, shaded := false, min_w := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := UI.bevel(UI.OS_FACE if shaded else Color("f3f1e6"), shaded, 4.0)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	pc.add_theme_stylebox_override("panel", sb)
	var l := UI.make_label(text, size, col, font if font else UI.F_SERIF)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(l)
	if min_w > 0:
		pc.custom_minimum_size = Vector2(min_w, 0)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL if min_w <= 0 else Control.SIZE_FILL
	return pc


func _r_row(cells: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", -1)
	for c in cells:
		h.add_child(c)
	return h


func _r_section(v: VBoxContainer, title: String) -> void:
	var l := UI.make_label(title, 15, R_INK, UI.F_SERIF_B)
	v.add_child(l)


func _r_badge(text: String, col: Color, font_size: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.bevel(Color("f3f1e6"), true, 12.0))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UI.make_label(text, font_size, col, UI.F_SERIF_B)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	pc.add_child(l)
	return pc


func _build_report(e: Dictionary, p: Dictionary, day: int, checks: Array, expd: Dictionary, verdict: String) -> void:
	if report_paper and is_instance_valid(report_paper):
		report_paper.queue_free()
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UI.bevel(UI.OS_FACE, true, 4.0))
	paper.custom_minimum_size = Vector2(780, 0)
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 4)
	paper.add_child(ov)
	var tbar := PanelContainer.new()
	var tbs := UI.box(UI.OS_TITLE)
	tbs.content_margin_left = 10
	tbs.content_margin_right = 6
	tbs.content_margin_top = 3
	tbs.content_margin_bottom = 3
	tbar.add_theme_stylebox_override("panel", tbs)
	var tbh := HBoxContainer.new()
	tbar.add_child(tbh)
	var ttl := UI.make_label("%s - %s" % [UI.t("판정 검토 보고서.pdf"), str(e.id)], 14, UI.OS_TITLE_TXT, UI.F_PIXEL_B)
	ttl.autowrap_mode = TextServer.AUTOWRAP_OFF
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbh.add_child(ttl)
	var xb := UI.title_button("×", close_report)
	tbh.add_child(xb)
	ov.add_child(tbar)
	var body := PanelContainer.new()
	var bds := UI.bevel(Color("e6e3d3"), false, 22.0)
	body.add_theme_stylebox_override("panel", bds)
	ov.add_child(body)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	body.add_child(v)

	# 머리: 제목 + 결재란
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	v.add_child(head)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 2)
	head.add_child(hv)
	hv.add_child(UI.make_label(UI.t("UNITAS · OMNICORP 제4지부 · 대외비"), 12, R_RED, UI.F_MONO))
	hv.add_child(UI.make_label(UI.t("판정 검토 보고서"), 28, R_INK, UI.F_SERIF_B))
	var rpt_no := "RPT-%s-04B-%s" % [date_for(day).substr(0, 10).replace(".", ""), pad2(e.index)]
	hv.add_child(UI.make_label(UI.t("%s   ·   %s   ·   작성: 심사 단말기 04-B") % [rpt_no, date_for(day)], 11, R_SOFT, UI.F_MONO))
	var sign := GridContainer.new()
	sign.columns = 3
	sign.add_theme_constant_override("h_separation", -1)
	sign.add_theme_constant_override("v_separation", -1)
	for t in ["담당", "검토", "승인"]:
		sign.add_child(_r_cell(UI.t(t), 11, R_SOFT, UI.F_SERIF, true, 78, HORIZONTAL_ALIGNMENT_CENTER))
	var sig_txt := [UI.t("서명됨"), UI.t("자동 대조"), UI.t("보류") if verdict == "ng" else UI.t("승인")]
	var sig_col := [R_GREEN, R_GREEN, R_RED if verdict == "ng" else R_GREEN]
	for si in 3:
		sign.add_child(_r_cell(sig_txt[si], 11, sig_col[si], UI.F_SERIF_B, false, 78, HORIZONTAL_ALIGNMENT_CENTER))
	head.add_child(sign)
	var rule := ColorRect.new()
	rule.color = R_INK
	rule.custom_minimum_size = Vector2(0, 2)
	v.add_child(rule)

	# 1. 대상 게시물
	_r_section(v, UI.t("1. 대상 게시물"))
	var t1 := VBoxContainer.new()
	t1.add_theme_constant_override("separation", -1)
	t1.add_child(_r_row([_r_cell(UI.t("문서 번호"), 12, R_SOFT, null, true, 96), _r_cell(p.id, 13, R_INK, UI.F_MONO), _r_cell(UI.t("분류"), 12, R_SOFT, null, true, 96), _r_cell(Loc.post_view(p).category)]))
	t1.add_child(_r_row([_r_cell(UI.t("게시자"), 12, R_SOFT, null, true, 96), _r_cell("%s (%s)" % [p.name, p.author]), _r_cell(UI.t("제목"), 12, R_SOFT, null, true, 96), _r_cell(Loc.post_view(p).title)]))
	v.add_child(t1)
	var quote := PanelContainer.new()
	var qs := UI.box(Color(1, 1, 1, 0.35), R_LINE, 1)
	qs.border_width_left = 4
	qs.set_content_margin_all(10)
	quote.add_theme_stylebox_override("panel", qs)
	var ql := UI.make_label("“" + str(Loc.post_view(p).content) + "”", 14, R_INK, UI.F_SERIF)
	quote.add_child(ql)
	v.add_child(quote)

	# 2. 규정 대조
	_r_section(v, UI.t("2. 규정 대조"))
	var t2 := VBoxContainer.new()
	t2.add_theme_constant_override("separation", -1)
	t2.add_child(_r_row([_r_cell(UI.t("규정"), 12, R_SOFT, null, true, 130), _r_cell(UI.t("점검 내용"), 12, R_SOFT, null, true), _r_cell(UI.t("결과"), 12, R_SOFT, null, true, 96, HORIZONTAL_ALIGNMENT_CENTER)]))
	for c in checks:
		var col: Color = {"ok": R_GREEN, "ng": R_RED, "warn": R_AMBER, "na": Color("8d907f")}[c[3]]
		var dim: bool = c[3] == "na"
		t2.add_child(_r_row([_r_cell(c[0], 13, Color("8d907f") if dim else R_INK, UI.F_SERIF_B, false, 130), _r_cell(c[1], 13, Color("8d907f") if dim else R_INK), _r_cell(c[2], 13, col, UI.F_SERIF_B, false, 96, HORIZONTAL_ALIGNMENT_CENTER)]))
	v.add_child(t2)

	# 3. 판정
	_r_section(v, UI.t("3. 판정 결과"))
	var t3 := VBoxContainer.new()
	t3.add_theme_constant_override("separation", -1)
	t3.add_child(_r_row([_r_cell(UI.t("규정상 처리"), 12, R_SOFT, null, true, 130), _r_cell(UI.t(ACTION_LABEL[expd.action]), 14, R_INK, UI.F_SERIF_B), _r_cell(UI.t("심사원 판정"), 12, R_SOFT, null, true, 110), _r_cell(UI.t(ACTION_LABEL[e.action]), 14, R_RED if verdict == "ng" else R_INK, UI.F_SERIF_B)]))
	var note: String
	if verdict == "ok":
		note = UI.t("사유: ") + expd.reason + UI.t(".\n규정에 따른 처리로 확인함.")
	elif verdict == "rescue":
		note = UI.t("규정상 %s 대상(%s)이나, 심사원이 미성년자 긴급 구호를 이유로 승인함. 경고 1회 · 개인 부담 $8.") % [UI.t(ACTION_LABEL[expd.action]), expd.reason]
	else:
		note = UI.t("사유: %s.\n규정상 ‘%s’ 처리 대상이나 심사원은 ‘%s’ 처리함. 오판으로 기록함.") % [expd.reason, UI.t(ACTION_LABEL[expd.action]), UI.t(ACTION_LABEL[e.action])]
	t3.add_child(_r_row([_r_cell(UI.t("판단 근거"), 12, R_SOFT, null, true, 130), _r_cell(note, 13)]))
	v.add_child(t3)

	var foot := HBoxContainer.new()
	v.add_child(foot)
	var fl := UI.make_label(UI.t("본 보고서는 감사 부서에 자동 제출됩니다.   ·   닫기: 클릭 · Esc · Enter"), 11, R_SOFT, UI.F_MONO)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fl)

	# 판정 도장 (종이 오른쪽 아래)
	var big_text: String = {"ok": UI.t("✓ 적정"), "ng": UI.t("⚠ 오판"), "rescue": UI.t("△ 예외 승인")}[verdict]
	var big_col: Color = {"ok": R_GREEN, "ng": R_RED, "rescue": R_AMBER}[verdict]
	var big := _r_badge(big_text, big_col, 22)

	# 종이와 도장을 함께 움직이는 틀
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(paper)
	report_layer.add_child(holder)
	report_paper = holder
	report_layer.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := size
	var ps2 := paper.size
	holder.size = ps2
	var sc := minf(1.0, (vp.y - 30.0) / ps2.y)
	holder.pivot_offset = Vector2(ps2.x / 2, 0)
	holder.scale = Vector2(sc, sc)
	var target := Vector2((vp.x - ps2.x) / 2, (vp.y - ps2.y * sc) / 2)
	holder.position = Vector2(target.x, -ps2.y * sc - 20)
	holder.add_child(big)
	big.reset_size()
	big.pivot_offset = big.size / 2
	big.position = Vector2(ps2.x - big.size.x - 40, ps2.y - big.size.y - 60)
	big.scale = Vector2(1.5, 1.5)
	big.modulate.a = 0.0
	# 인쇄되어 나오듯 내려옴
	var tw := holder.create_tween()
	tw.tween_property(holder, "position", target, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sfx.play("print", -3.0)
	await get_tree().create_timer(0.62, false).timeout
	if not is_instance_valid(big) or not report_layer.visible:
		return
	Sfx.play("stamp", -3.0)
	var t2w := big.create_tween().set_parallel(true)
	t2w.tween_property(big, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2w.tween_property(big, "modulate:a", 1.0, 0.08)


func close_report() -> void:
	if not report_layer.visible:
		return
	Sfx.play("paper", -8.0)
	report_layer.visible = false
	if report_paper and is_instance_valid(report_paper):
		report_paper.queue_free()
	report_paper = null
	_coach_did("ledger")


func _relays(day: int) -> Array:
	if day < 1 or day > data.days.size():
		return []
	return ExtraRules.relays(day, data.days[day - 1].posts)


func _watchlist(day: int) -> Array:
	if day < 1 or day > data.days.size():
		return []
	return ExtraRules.watchlist(day, data.days[day - 1].posts)


## 오늘 적용되는 추가 규정 (05~07): [번호, 제목, 본문, 오늘 새로 생겼는지]
func _extra_rules(day: int) -> Array:
	var out := []
	for r in ExtraRules.RULES:
		if day < int(r.from):
			continue
		var body := UI.t(r.body)
		if r.no == 5:
			body = body % ", ".join(_watchlist(day))
		elif r.no == 7:
			body = body % ", ".join(_relays(day).map(func(x): return str(x)))
		elif r.no == 8:
			body = body % [UI.t(World.ENEMY_NAME[World.enemy(day)]), UI.t(World.ENEMY_NAME[World.outdated_enemy(day)])]
		elif r.no == 9:
			body = body % ", ".join(World.unpersons(day))
		var renewed: bool = (r.no == 8 and day in World.WAR_FLIPS) or (r.no == 9 and day == int(World.UNPERSONS[1][1]))
		out.append([r.no, UI.t(r.title), body, int(r.from) == day or renewed])
	return out


func _find_post(id: String) -> Dictionary:
	if STORY_POSTS.has(id):
		return STORY_POSTS[id]
	if id == STORY_NET.id:
		return STORY_NET
	if world_posts.has(id):
		return world_posts[id]
	for cp in citizen_posts:
		if cp.id == id:
			return cp
	for d in data.days:
		for p in d.posts:
			if p.id == id:
				return p
	return {}


func choose_action(action: String) -> void:
	if locked or modal.visible or coach_wait in ["next", "do"] or pause_layer.visible or report_layer.visible:
		return
	if guided_expect != "" and action != guided_expect:
		Sfx.play("error", -4.0)
		_coach_note(UI.t("이번에는 %s(%s)을 눌러 주세요.") % [UI.t(ACTION_LABEL[guided_expect]), Settings.key_name(ACTION_KEY[guided_expect])])
		_shake(4.0)
		return
	var p := current_post()
	var expd := expected_action(p)
	var is_rescue: bool = "childDilemma" in p.tags and action == "APPROVE"
	var correct: bool = action == expd.action and not is_rescue
	var tut := in_tutorial()
	locked = true
	_set_buttons(false)
	show_stamp(action)
	var feedback: String
	if is_rescue:
		state.rescued_child = true
		state.warnings += 1
		state.cash -= 8
		feedback = UI.t(FEEDBACK.rescue.pick_random())
		if state.warnings >= diff().fine_from and not tut:
			state.cash -= diff().fine
			feedback += UI.t(" · 누적 경고 벌금 −$%d") % diff().fine
	elif correct:
		state.cash += 2
		state.earned_today += 2
		feedback = UI.t(FEEDBACK.approved.pick_random()) if action == "APPROVE" else UI.t(FEEDBACK.rejected_ok.pick_random())
		if action == "REPORT":
			state.reports_filed += 1
			Sfx.play_later(1.15, "siren", -3.0)
			feedback = UI.t(FEEDBACK.reported.pick_random())
	else:
		if tut:
			feedback = UI.t("수습 기간 · 경고 없음 · 정답: %s (%s)") % [UI.t(ACTION_LABEL[expd.action]), expd.reason]
		else:
			state.warnings += 1
			feedback = UI.t((FEEDBACK.wrong_report if action == "REPORT" else FEEDBACK.wrong).pick_random())
			feedback += UI.t(" · 정답: %s (%s)") % [UI.t(ACTION_LABEL[expd.action]), expd.reason]
			if state.warnings >= diff().fine_from:
				state.cash -= diff().fine
				feedback += UI.t(" · 벌금 −$%d") % diff().fine
		_shake(9.0)
		Crt.glitch_burst(0.8 if not tut else 0.5, 0.45)
		show_misjudge(expd.action, tut)
	if not tut:
		var note := ""
		if is_rescue:
			note = _score(-3)
		elif correct:
			note = _score(2 if action == "REPORT" else 1)
		else:
			note = _score(-5 if action == "REPORT" else -3)
		if note != "":
			feedback += " · " + note
	if correct and not tut:
		var bonus := _special_bonus(p, action, expd)
		if bonus > 0:
			state.cash += bonus
			state.special_today = int(state.get("special_today", 0)) + bonus
			feedback += UI.t(" · 특별 수칙 +$%d") % bonus
	if correct or is_rescue:
		state.streak = int(state.get("streak", 0)) + 1
		if correct:
			Sfx.play_later(0.78 if action != "REPORT" else 1.0, "credit", -3.0, 1.0 + 0.03 * mini(int(state.streak) - 1, 8))   # 연달아 맞히면 조금씩 높아짐
	else:
		state.streak = 0
	if not tut:
		if correct and action == "REPORT":
			Achievements.unlock("first_report")
		if int(state.reports_filed) >= 10:
			Achievements.unlock("reporter10")
		if int(state.streak) >= 10:
			Achievements.unlock("streak10")
	var noted := false
	if p.id == STORY_NET.id:
		state.resist_helped = action == "APPROVE"
		noted = _note_event("resist-helped" if state.resist_helped else "resist-blocked")
		if state.resist_helped:
			Achievements.unlock("ink_ally")
	if p.id == "S06-INK":
		state.ezra_choice = action
		state.ezra_reported = action == "REPORT"
		noted = _note_event("ezra-reported" if state.ezra_reported else "ezra-spared")
	elif p.id == "S08-LAST":
		state.ezra_last_seen = true
	state.judged += 1
	if correct or is_rescue:
		state.accurate += 1
	state.entries_today.append({"index": state.index + 1, "id": p.id, "title": p.title, "name": p.name,
		"action": action, "correct": correct, "rescue": is_rescue, "day": state.day})
	state.index += 1
	if coach_wait == "action":
		tutorial_action.emit()
	render()
	save_game()
	var ok := correct or is_rescue
	if watcher and not tut:
		watcher.judged(UI.t(ACTION_LABEL[action]), ok, int(state.day))
	if noted:
		feedback += " · " + UI.t("수첩에 기록됨")
	incident_wait = -1.0
	if _incident_on():
		incident.on_judged()
	show_toast(feedback, 1.6 if ok else 3.0)
	await wait(1.65 if ok else 3.0)
	hide_stamp()
	if _should_fail():
		finish_game(true)
	elif state.index >= quota():
		settle_day()
	elif state.index % 5 == 0 and state.last_event_index != state.index:
		show_interlude()
	else:
		load_post()


# ================================================================ 저절로 벌어지는 일: 메시지 · 원격 접속 (incidents.gd)
func _incident_on() -> bool:
	return incident != null and is_instance_valid(incident) and not incident.ended


func _stop_incident() -> void:
	incident_wait = -1.0
	if _incident_on():
		incident.stop()


## 지금 나올 이벤트 ({} 이면 없음). 빨리 판정해 못 나왔으면 다음 글로 미뤄짐. 계획은 하루에 한 번 세워 저장 → 불러와도 다시 뽑지 않음
func _incident_slot() -> Dictionary:
	var pl: Dictionary = state.get("incidents", {})
	if int(pl.get("day", -1)) != int(state.day):
		var bad := []
		for i in quota():
			var sp := _story_post(state.day, i)
			var pid := str(sp.id if not sp.is_empty() else day_data().posts[i].id)
			# 이야기 글 · 안내가 붙는 글 · 특별 사례에는 끼어들지 않음 (시민 게시물은 괜찮음)
			if TUT_POSTS.has(pid) or pid == STORY_NET.id or STORY_CALLOUT.has(pid) or STORY_POSTS.has(pid) or pid.begins_with("L"):
				bad.append(i)
		var skip := ["chat"] if state.get("friend_betrayed", false) else []   # 민서를 신고했으면 메시지가 오지 않음
		pl = {"day": state.day, "list": Incident.plan(state.day, state.get("incident_seen", {}), bad, quota(), skip), "bad": bad}
		state.incidents = pl
	for s in pl.list:
		if s.done or (s.id == "chat" and state.get("friend_betrayed", false)):
			continue
		var late: bool = int(s.at) < int(state.index) and not pl.get("bad", []).any(func(x): return int(x) == int(state.index))
		if int(s.at) == int(state.index) or late:
			return s
	return {}


func _start_incident(s: Dictionary) -> void:
	s.done = true
	var seen: Dictionary = state.get("incident_seen", {})
	var n := int(seen.get(s.id, 0))
	seen[s.id] = n + 1
	state.incident_seen = seen
	save_game()
	incident = Incident.new()
	add_child(incident)
	move_child(incident, modal.get_index())   # 화면 위 · 창(모달) 아래
	incident_targets.doc = zones.content
	incident_targets.approve = action_buttons[0]
	incident.start(s.id, n, int(state.day), incident_targets)
	if s.id in ["ink", "wrong"] or (s.id == "arrest" and int(state.day) == 15):
		_note_event("inc-" + str(s.id))


## 글을 읽는 동안: 글이 다 나온 뒤 잠시 있다가 시작
func _tick_incident(delta: float) -> void:
	if incident_wait < 0.0 or get_tree().paused:
		return
	if locked or typing or modal.visible or _desk_note_open() or report_layer.visible or coach_wait != "" or _incident_on():
		return
	incident_wait -= delta
	if incident_wait < 0.0:
		var s := _incident_slot()
		if not s.is_empty():
			_start_incident(s)


# ================================================================ 연출
func show_stamp(action: String) -> void:
	var col: Color = {"APPROVE": Color("2f6a2a"), "REJECT": Color("a8322a"), "REPORT": Color("3a4248")}[action]
	var verb: String = UI.t(ACTION_LABEL[action])
	var p := current_post()
	stamp_title.text = UI.t("결재 처리  -  ") + str(p.id)
	stamp_bar_title.color = UI.OS_TITLE
	stamp_top.text = UI.t("게시물을 [%s] 처리하는 중…") % verb
	stamp_fill.anchor_right = 0.0
	stamp_fill.offset_right = 0
	stamp_label.text = ""
	stamp_label.add_theme_color_override("font_color", col)
	stamp_sub.text = ""
	stamp_sig.progress = 0.0
	stamp_sig.reseed(int(state.day) * 977 + int(state.index) * 31 + 5)
	stamp_sig.col = Color("1d2a52")
	stamp.visible = true
	stamp.modulate.a = 0.0
	stamp.scale = Vector2(0.94, 0.94)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(stamp, "modulate:a", 1.0, 0.08)
	tw.tween_property(stamp, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("disk", -5.0)
	var bar := create_tween()
	bar.tween_property(stamp_fill, "anchor_right", 1.0, 0.42)
	bar.parallel().tween_property(stamp_fill, "offset_right", -3.0, 0.42)
	var code: String = {"APPROVE": UI.t("승인됨"), "REJECT": UI.t("기각됨"), "REPORT": UI.t("고발됨")}[action]
	var no := "No. 2089-%02d%02d-%04d" % [int(state.day) % 100, (int(state.index) + 1) % 100, (int(state.day) * 211 + int(state.index) * 37 + 97) % 10000]
	bar.tween_callback(func():
		stamp_top.text = UI.t("처리 완료  ·  전자결재 서명을 기록합니다")
		stamp_label.text = code
		stamp_sub.text = "%s\nop-04B · %s %s" % [no, date_for(state.day).split(" ")[0], clock_label.text]
		Sfx.play({"APPROVE": "v_ok", "REJECT": "v_no", "REPORT": "v_rep"}[action], -4.0)
		Sfx.play("pen", -9.0)
		_shake(3.0)
		var sg := create_tween()
		sg.tween_property(stamp_sig, "progress", 1.0, 0.38))


## 오판: 도장 위 붉은 띠 "오판 · 정답: ○○" + 문서 카드 붉은 테두리 깜빡임
func show_misjudge(correct_action: String, tut: bool) -> void:
	misjudge_label.text = UI.t("⚠ 오류  ·  판정이 규정과 다릅니다. 정답: %s%s") % [UI.t(ACTION_LABEL[correct_action]), UI.t("  (수습)") if tut else ""]
	await wait(0.62)   # 판정 소리가 난 다음에
	if not stamp.visible:
		return
	misjudge.visible = true
	misjudge.reset_size()
	var sz := misjudge.get_combined_minimum_size()
	misjudge.size = sz
	misjudge.pivot_offset = sz / 2
	var target := Vector2(size.x * 0.37, size.y * 0.46) - sz / 2 + Vector2(14, 138)
	misjudge.position = target + Vector2(0, -20)
	misjudge.rotation_degrees = 0.0
	misjudge.modulate.a = 0.0
	misjudge.scale = Vector2(1.4, 1.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(misjudge, "modulate:a", 1.0, 0.1)
	tw.tween_property(misjudge, "position", target, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(misjudge, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 경고가 쌓일수록 낮고 크게
	Sfx.play("wrong", -5.0 + 4.0 * _danger(), 1.06 - 0.16 * _danger())
	card_alert.visible = true
	var blink := create_tween().set_loops(3)
	blink.tween_property(card_alert, "modulate:a", 0.15, 0.18)
	blink.tween_property(card_alert, "modulate:a", 1.0, 0.18)


func hide_stamp() -> void:
	if misjudge.visible:
		var mt := create_tween()
		mt.tween_property(misjudge, "modulate:a", 0.0, 0.18)
		mt.tween_callback(func(): misjudge.visible = false)
	card_alert.visible = false
	var tw := create_tween()
	tw.tween_property(stamp, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func(): stamp.visible = false)


func _shake(power: float) -> void:
	var tw := create_tween()
	for i in 6:
		var k := power * (1.0 - i / 6.0)
		tw.tween_property(stage, "position", Vector2(randf_range(-k, k), randf_range(-k, k)), 0.035)
	tw.tween_property(stage, "position", Vector2.ZERO, 0.04)


## 바탕화면 아이콘을 눌렀을 때 뜨는 작은 창 (가족 사진 · 메모 · 휴지통)
func _open_desk_note(kind: String) -> void:
	_close_desk_note()
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	desk_note = layer
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(dim, layer, 0, 0, 1, 1)
	var title: String = {"photo": UI.t("가족.bmp"), "trash": UI.t("휴지통")}[kind]
	var win := UI.window(layer, 0.31, 0.18, 0.69, 0.80, title + " - UNITAS OS")
	var body: Control = win[1]
	match kind:
		"photo":
			var tr := TextureRect.new()
			tr.texture = load("res://images/family.png")
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UI.place(tr, body, 0.04, 0.02, 0.96, 0.74)
			UI.label(body, UI.keep_words(UI.t("리나, 필터 상자 옆에서. 사진은 이것뿐이다.")), 16, UI.OS_INK, 0.04, 0.76, 0.96, 0.9, HORIZONTAL_ALIGNMENT_CENTER, UI.F_MED)
		_:
			UI.label(body, UI.t("삭제된 게시물 %d건.\n비울 수 없습니다. 기록은 보관됩니다.") % (int(state.get("judged", 0)) + 417), 18, UI.OS_INK, 0.06, 0.05, 0.94, 0.24, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MED)
			var bin := UI.inset(body, 0.05, 0.28, 0.95, 0.95, Color("e4dec6"))
			bin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var gone := []
			for e in state.get("entries_today", []):
				if e.action != "APPROVE":
					gone.push_front(e)
			UI.label(bin, UI.t("오늘 지운 글"), 13, Color("5f5a48"), 0.04, 0.03, 0.96, 0.13, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL_B)
			if gone.is_empty():
				UI.label(bin, UI.t("아직 없습니다."), 14, Color("5f5a48"), 0.04, 0.14, 0.96, 0.24, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MED)
			for gi in mini(gone.size(), 8):
				var ge: Dictionary = gone[gi]
				var gp := _find_post(str(ge.id))
				var gt: String = str(Loc.post_view(gp).title) if not gp.is_empty() else str(ge.title)
				var gl := UI.label(bin, "%s  ·  %s" % [gt, ge.name], 14, UI.OS_INK, 0.04, 0.14 + gi * 0.1, 0.96, 0.24 + gi * 0.1, HORIZONTAL_ALIGNMENT_LEFT, UI.F_MED)
				gl.autowrap_mode = TextServer.AUTOWRAP_OFF
				gl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UI.window_controls(win, func(): _close_desk_note())
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close_desk_note())
	add_child(layer)
	move_child(layer, pause_layer.get_index())
	Sfx.play("paper", -8.0)


func _refresh_badge() -> void:
	if memo_badge:
		memo_badge.visible = state.get("notes", []).size() > int(state.get("notes_seen", 0))


func _note_post(p: Dictionary) -> void:
	var t := Notebook.on_post(state, p)
	if t != "":
		_note_toast(t)
	_refresh_pin(p)
	_refresh_badge()


func _note_event(key: String) -> bool:
	var added := Notebook.add_event(state, key)
	if added:
		_note_toast(Notebook.EVENT_NOTES[key].title)
		_refresh_badge()
	return added


func _note_toast(title: String) -> void:
	Sfx.play("pen", -4.0)
	show_toast(UI.t("수첩에 기록됨 · ") + UI.t(title), 2.4)


func _refresh_pin(p: Dictionary) -> void:
	if pin_btn == null or p.is_empty():
		return
	pin_btn.text = UI.t("✓ 수첩에 적음") if Notebook.is_pinned(state, p) else UI.t("＋ 수첩에 적기")


func _toggle_pin() -> void:
	if locked and not typing:
		return
	var p := current_post()
	if p.is_empty():
		return
	var had_unread: bool = state.get("notes", []).size() > int(state.get("notes_seen", 0))
	var on := Notebook.toggle_pin(state, p)
	if not had_unread:
		state.notes_seen = state.get("notes", []).size()
	_refresh_badge()
	_refresh_pin(p)
	Sfx.play("pen" if on else "paper", -4.0)
	show_toast(UI.t("수첩에 적었습니다. 바탕화면의 메모.txt에서 볼 수 있습니다.") if on else UI.t("수첩에서 지웠습니다."), 1.6)
	save_game()


func _open_notebook(filter := "all") -> void:
	_close_desk_note()
	if coach_task == "memo":
		coach.visible = false
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	desk_note = layer
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(dim, layer, 0, 0, 1, 1)
	var win := UI.window(layer, 0.22, 0.07, 0.78, 0.93, UI.t("메모장") + " - UNITAS OS")
	var body: Control = win[1]
	var notes: Array = state.get("notes", [])
	state.notes_seen = notes.size()
	_refresh_badge()
	var counts := {"all": notes.size(), "clue": 0, "impression": 0, "mine": 0}
	for n in notes:
		counts[n.cat] = int(counts.get(n.cat, 0)) + 1
	var paper_col := Color("f4f1e4")
	# 탭 줄 (브라우저 탭처럼: 선택된 탭만 종이와 이어짐)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	UI.place(tabs, body, 0.01, 0.0, 0.99, 0.07)
	var files := {"all": "전체.txt", "clue": "단서.txt", "impression": "인상.txt", "mine": "직접_적음.txt"}
	for f in ["all", "clue", "impression", "mine"]:
		var tb := Button.new()
		tb.text = "%s (%d)" % [UI.t(files[f]), int(counts[f])]
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_override("font", UI.F_PIXEL_B if f == filter else UI.F_PIXEL)
		tb.add_theme_font_size_override("font_size", 14)
		var active: bool = f == filter
		var bg := paper_col if active else Color("b9bdb0")
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = bg if st != "hover" or active else Color("cdd1c3")
			sb.border_color = Color("3d4a44")
			sb.border_width_left = 1
			sb.border_width_right = 1
			sb.border_width_top = 2 if active else 1
			sb.border_width_bottom = 0
			sb.corner_radius_top_left = 6
			sb.corner_radius_top_right = 6
			sb.content_margin_top = 6 if active else 8
			sb.content_margin_bottom = 4
			tb.add_theme_stylebox_override(st, sb)
		tb.add_theme_color_override("font_color", Color("1d2420"))
		tb.add_theme_color_override("font_hover_color", Color("1d2420"))
		tb.add_theme_color_override("font_pressed_color", Color("1d2420"))
		tb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tb.pressed.connect(func(): _open_notebook(f))
		tabs.add_child(tb)
	var plus := Button.new()
	plus.text = "＋"
	plus.focus_mode = Control.FOCUS_NONE
	plus.custom_minimum_size = Vector2(40, 0)
	plus.tooltip_text = UI.t("새 메모 쓰기")
	plus.add_theme_font_size_override("font_size", 18)
	plus.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = paper_col if filter == "new" else (Color("cdd1c3") if st == "hover" else Color("b9bdb0"))
		sb2.border_color = Color("3d4a44")
		sb2.border_width_left = 1
		sb2.border_width_right = 1
		sb2.border_width_top = 2 if filter == "new" else 1
		sb2.corner_radius_top_left = 6
		sb2.corner_radius_top_right = 6
		sb2.content_margin_top = 4
		plus.add_theme_stylebox_override(st, sb2)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		plus.add_theme_color_override(c, Color("1d2420"))
	plus.pressed.connect(func(): _open_notebook("new"))
	tabs.add_child(plus)
	# 메뉴줄
	var menu := ColorRect.new()
	menu.color = Color("e6e3d4")
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(menu, body, 0.01, 0.07, 0.99, 0.12)
	UI.label(menu, UI.t("파일   편집   서식   보기   도움말"), 13, Color("3d4a44"), 0.02, 0, 0.98, 1, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	# 종이(본문)
	var paper := ColorRect.new()
	paper.color = paper_col
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(paper, body, 0.01, 0.12, 0.99, 0.95)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.place(sc, paper, 0.0, 0.0, 1.0, 1.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 44)
	pad.add_theme_constant_override("margin_right", 36)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 12)
	pad.add_child(col)
	sc.add_child(pad)
	var ink := Color("1d2a52")
	var red := Color("8a2a2a")
	# 상태줄
	var status := ColorRect.new()
	status.color = Color("e6e3d4")
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(status, body, 0.01, 0.95, 0.99, 1.0)
	UI.label(status, UI.t("항목 %d개  ·  UTF-8  ·  UNITAS 메모장") % notes.size(), 12, Color("5a6a62"), 0.02, 0, 0.98, 1, HORIZONTAL_ALIGNMENT_LEFT, UI.F_PIXEL)
	var add_text := func(text: String, size: int, color: Color, font: Font) -> void:
		var r := Label.new()
		r.text = text
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_theme_font_override("font", font)
		r.add_theme_font_size_override("font_size", size)
		r.add_theme_color_override("font_color", color)
		col.add_child(r)
	if filter == "all" or filter == "mine":
		add_text.call(UI.t("☐ 필터   ☐ 난방   ☐ 빵"), 18, ink, UI.F_PIXEL_B)
		add_text.call(UI.t("매일 가격이 다름. 필터부터 살 것."), 15, red, UI.F_PIXEL)
	var trail := Notebook.ip_trail(state)
	if trail.size() >= 2 and (filter == "all" or filter == "clue"):
		add_text.call(UI.t("▶ Ezra 접속 IP: ") + " → ".join(trail) + UI.t("\n   같은 사람인데 접속 위치가 계속 바뀐다."), 15, red, UI.F_PIXEL)
	var shown := 0
	for i in range(notes.size() - 1, -1, -1):
		var n: Dictionary = notes[i]
		if filter != "all" and n.cat != filter:
			continue
		shown += 1
		var tag: String = UI.t(Notebook.CATS.get(n.cat, "단서"))
		var head := "[%s]  DAY %s" % [tag, pad2(int(n.day))]
		if n.has("ip") and str(n.ip) != "":
			head += "  ·  IP " + str(n.ip)
		add_text.call(head, 14, Color("4f4a34"), UI.F_PIXEL_B)
		var pids: Array = n.get("pids", [])
		if n.cat == "mine":
			var pp := _find_post(str(pids[0])) if not pids.is_empty() else {}
			if pp.is_empty():
				add_text.call(str(n.body), 15, Color("2e2e24"), UI.F_PIXEL)
			else:
				var v := Loc.post_view(pp)
				add_text.call(str(v.title) + "  - " + str(pp.name), 18, ink, UI.F_PIXEL_B)
				add_text.call("“" + str(v.content).replace(UI.t("오늘의 질서가 내일의 번영입니다."), "").strip_edges() + "”", 15, Color("3a3a2e"), UI.F_PIXEL)
		else:
			add_text.call(UI.t(n.title), 18, ink, UI.F_PIXEL_B)
			add_text.call(UI.t(n.body), 15, Color("2e2e24"), UI.F_PIXEL)
			if pids.size() > 1 or str(n.key).begins_with("t:"):
				var names := []
				for pid in pids:
					var pp := _find_post(str(pid))
					if not pp.is_empty():
						names.append("· " + str(Loc.post_view(pp).title))
				if not names.is_empty():
					add_text.call("\n".join(names), 13, Color("55513c"), UI.F_PIXEL)
		if n.cat == "mine":
			var del := Button.new()
			del.text = UI.t("지우기")
			del.focus_mode = Control.FOCUS_NONE
			del.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			del.add_theme_font_size_override("font_size", 12)
			var nk: String = str(n.key)
			del.pressed.connect(func():
				Notebook.remove(state, nk)
				state.notes_seen = state.get("notes", []).size()
				_refresh_pin(current_post())
				save_game()
				_open_notebook(filter))
			col.add_child(del)
		var sep := ColorRect.new()
		sep.color = Color(0.2, 0.17, 0.1, 0.18)
		sep.custom_minimum_size = Vector2(0, 1)
		col.add_child(sep)
	if shown == 0:
		add_text.call(UI.t("아직 적힌 것이 없습니다. 게시물 위의 ‘＋ 수첩에 적기’를 누르면 여기에 적힙니다."), 15, Color("55513c"), UI.F_PIXEL)
	if filter == "new":
		sc.visible = false
		var te := TextEdit.new()
		te.placeholder_text = UI.t("여기에 쓰세요")
		te.text = memo_draft   # 저장하지 않고 닫았던 글이 있으면 이어서 씀
		te.text_changed.connect(func(): memo_draft = te.text)
		te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		te.add_theme_font_override("font", UI.F_PIXEL)
		te.add_theme_font_size_override("font_size", 16)
		te.add_theme_color_override("font_color", Color("1d2a52"))
		te.add_theme_color_override("font_placeholder_color", Color("8a8a78"))
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = paper_col
		tsb.content_margin_left = 44
		tsb.content_margin_right = 36
		tsb.content_margin_top = 18
		te.add_theme_stylebox_override("normal", tsb)
		te.add_theme_stylebox_override("focus", tsb)
		UI.place(te, paper, 0.0, 0.0, 1.0, 0.86)
		var save_b: Button = UI.primary_button(UI.t("메모 저장"))
		UI.place(save_b, paper, 0.64, 0.89, 0.98, 0.99)
		save_b.pressed.connect(func():
			var txt := te.text.strip_edges()
			if txt == "":
				return
			memo_draft = ""
			Notebook.add(state, "u:%d" % Time.get_ticks_msec(), "mine", "", txt, {"user": true})
			state.notes_seen = state.get("notes", []).size()
			save_game()
			Sfx.play("pen", -4.0)
			_open_notebook("mine"))
		te.grab_focus.call_deferred()
	UI.window_controls(win, func(): _close_desk_note(), func():
		# 람다는 지역 변수를 복사해 가므로, 지금 창 크기를 보고 판단
		var w: Control = win[0]
		var maxed: bool = w.anchor_left > 0.1
		w.anchor_left = 0.06 if maxed else 0.22
		w.anchor_right = 0.94 if maxed else 0.78
		w.anchor_top = 0.04 if maxed else 0.07
		w.anchor_bottom = 0.96 if maxed else 0.93)
	layer.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_close_desk_note())
	add_child(layer)
	move_child(layer, pause_layer.get_index())
	Sfx.play("paper", -8.0)


func _desk_note_open() -> bool:
	return desk_note != null and is_instance_valid(desk_note)


func _close_desk_note() -> void:
	if desk_note and is_instance_valid(desk_note):
		desk_note.queue_free()
	desk_note = null
	if coach_task == "memo":
		_memo_closed.call_deferred()


## 탭을 바꾸느라 다시 열리는 중이면 아직 끝이 아님
func _memo_closed() -> void:
	if desk_note == null:
		_coach_did("memo")


func show_toast(msg: String, seconds := 1.6) -> void:
	toast_label.text = "> " + msg.replace("\n", "  ")
	if toast_tween:
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_property(toast, "modulate:a", 1.0, 0.15)
	toast_tween.tween_interval(seconds)
	toast_tween.tween_property(toast, "modulate:a", 0.0, 0.3)


# ================================================================ 정산
func settle_day() -> void:
	if state.completed or state.index < quota():
		return
	locked = true
	_stop_incident()
	Sfx.play("shift", -5.0)   # 근무가 끝나는 종
	var finished_day: int = state.day
	var was_tutorial := in_tutorial()
	var before: int = state.cash
	var perfect_bonus := 0
	if MailData.rule_for_day(finished_day) == "perfect" and not was_tutorial:
		var clean := true
		for e in state.entries_today:
			if not e.correct and not e.rescue:
				clean = false
		if clean:
			perfect_bonus = 6
			state.cash += perfect_bonus
	var special_total: int = int(state.get("special_today", 0)) + perfect_bonus
	var wage_extra := _wage_delta()
	state.cash += BASE_WAGE + wage_extra
	var correct_today := 0
	for e in state.entries_today:
		if e.correct or e.rescue:
			correct_today += 1
	var overdue: int = int(state.get("rent_overdue", 0))
	var living := Household.essentials(finished_day, overdue, _grade(), _extra())
	state.perfect_pending = correct_today >= quota() and not was_tutorial
	if state.perfect_pending:
		Achievements.unlock("perfect_day")
	var lines := UI.t("정확한 판정 [b]%d / %d건[/b] · 판정 수당 [b]$%d[/b] · 기본 일당 [b]$%d[/b]\n") % [correct_today, quota(), state.earned_today, BASE_WAGE]
	if wage_extra != 0:
		lines += (UI.t("[color=#a6c79a]시민 등급 %s 일당 보정 [b]%s$%d[/b][/color]\n") % [Citizen.LETTERS[_grade()], "+" if wage_extra > 0 else "−", absi(wage_extra)])
	if special_total > 0:
		lines += UI.t("[color=#dbb66d]오늘의 특별 수칙 보너스 [b]+$%d[/b][/color]\n") % special_total
	lines += UI.t("일당 지급 전 %s → 지갑 [b]%s[/b] · 가족 건강 [b]%d%%[/b]\n") % [money(before), money(state.cash), state.daughter_health]
	lines += UI.t("[color=#d6c798]퇴근 후 내야 할 생활비 [b]$%d[/b]%s[/color]") % [living,
		(UI.t(" · 오늘은 집세 날") if Household.rent_due(finished_day) else "")]
	if state.cash < living:
		lines += UI.t("\n[color=#e07868]생활비가 모자랍니다. 한두 가지는 빼야 합니다.[/color]")
	if state.rescued_child and finished_day == 2:
		lines += UI.t("\n\n[color=#d6c798]구호 건 결과: 아이가 약을 받았습니다. 승인 비용 $8은 돌려드리지 않습니다.[/color]")
	if was_tutorial and finished_day == 1:
		lines += UI.t("\n\n[color=#dbb66d]노르마: 퇴근하시면 배급소에서 필터, 난방, 식료품을 사실 수 있어요. 돈이 빠듯하시면 필터부터 챙기세요.[/color]")
	if state.cash < 0:
		save_game()
		render()
		finish_game(true)
		return
	state.budget_pending = finished_day
	state.budget_tutorial = was_tutorial
	if finished_day < state.campaign_days:
		state.day += 1
		state.index = 0
		state.earned_today = 0
		state.special_today = 0
		state.entries_today = []
		state.started = false
		state.last_event_index = 0
	save_game()
	render()
	show_idle_case()
	show_modal(UI.t("근무일 정산 · DAY ") + pad2(finished_day), UI.t("오늘 일당을 지급했습니다"), lines,
		[{"label": UI.t("퇴근 · 가계부 펼치기"), "on": func(): show_budget(finished_day)}])


## 가계부를 마친 뒤: 퇴거/건강 확인 → (마지막 날이면 결과) → 퇴근 후 장면 → 다음 날
func _after_budget(finished_day: int) -> void:
	if state.get("evicted", false) or state.daughter_health <= 0:
		finish_game(true)
		return
	if finished_day >= state.campaign_days:
		if Build.is_beta():
			_beta_last_night(finished_day)
			return
		state.completed = true
		save_game()
		show_ending(false)
		return
	var after_lina := func():
		prologue.visible = true
		pro_text.text = ""
		pro_eyebrow.text = ""
		await show_evening(finished_day)
		await show_day_intro()
		start_day()
	var next := func():
		var ev := LinaEvents.for_day(finished_day)
		if ev.is_empty() or in_tutorial() or finished_day >= state.campaign_days or finished_day in state.get("lina_seen", []):
			after_lina.call()
		else:
			_lina_event(ev, finished_day, after_lina)
	if state.get("budget_tutorial", false) and finished_day == 3:
		Sfx.play("chime")
		var choose: bool = state.get("choose_after_tutorial", false)
		await norma_say(Norma.GRADUATE.map(func(t): return UI.t(t)), UI.t("근무 조건 정하기") if choose else UI.t("정식 근무 시작"))
		if choose:
			_choose_conditions(next)
		else:
			next.call()
	else:
		next.call()


## 체험판의 마지막 밤: 리나의 저녁 장면 → 문틈의 종이 → 결산
func _beta_last_night(day: int) -> void:
	state.completed = true   # 장면 도중에 꺼도 다음에는 결산부터 보임
	save_game()
	var night := func():
		prologue.visible = true
		pro_text.text = ""
		pro_eyebrow.text = ""
		await show_evening(day, false)
		await show_ending(false)
		await wait(0.8)
		prologue.visible = false
	var ev := LinaEvents.for_day(day)
	if ev.is_empty() or day in state.get("lina_seen", []):
		night.call()
	else:
		_lina_event(ev, day, night)


# ================================================================ 가계부
func show_budget(day: int) -> void:
	Sfx.set_room("hall")
	_set_mood(false)
	locked = true
	_clear_modal()
	var overdue: int = int(state.get("rent_overdue", 0))
	var bills: Array = Household.bills(day, overdue, _grade(), _extra())
	var picked := {}
	var left: int = state.cash
	# 첫 배급: 직접 담게 하는 안내. 셋을 다 살 돈이 없으면 결제가 막히므로 보통 배급소로 진행
	var need := 0
	for b in bills:
		if b.key in ["filter", "heat", "food"]:
			need += int(b.cost)
	var guided: bool = in_tutorial() and day == 1 and left >= need
	for b in bills:
		if b.key == "wish" or guided:
			picked[b.key] = false
		elif left >= int(b.cost):
			picked[b.key] = true
			left -= int(b.cost)
		else:
			picked[b.key] = false
	# 배급소 장면 데이터
	var items := []
	for b in bills:
		var it: Dictionary = Household.ITEMS[b.key]
		var nm: String = UI.t(it.name)
		var loss := 0
		match b.key:
			"filter": loss = int(diff().health_loss)
			"heat": loss = Household.COLD_LOSS
			"food": loss = Household.HUNGER_LOSS
			"wish": loss = Household.WISH_GAIN
		var d := {"key": b.key, "cost": int(b.cost), "name": nm, "skip": UI.t(it.skip), "loss": loss}
		if b.key == "wish":
			d.name = UI.t(Household.WISHES[b.wish][0])
			d.skip = UI.t(Household.WISHES[b.wish][2])
			d.wish = b.wish
		match b.key:
			"filter": d.skip = UI.t(it.skip) % loss
			"heat": d.skip = UI.t(it.skip) % loss
			"food":
				d.skip = UI.t(it.skip) % loss
				if day >= Household.PRICE_UP_DAY:
					d.old = Household.food_price(0)
			"rent":
				if overdue > 0:
					d.skip = UI.t("이미 한 번 밀림 · 이번에도 못 내면 퇴거")
		if b.has("base") and int(b.base) != int(b.cost):
			d.old = int(b.base)
		items.append(d)
	var shop := Shop.new()
	shop.setup({"date": date_for(day), "cash": state.cash, "health": state.daughter_health, "items": items,
		"grade": "" if in_tutorial() else Citizen.letter(_cscore()), "guided": guided})
	add_child(shop)
	move_child(shop, pause_layer.get_index())
	modal_box = shop
	modal.visible = true   # 숫자 키 · 입력 잠금 판정에 사용 (배급소 장면이 위를 덮음)
	budget_rows = shop.cards
	modal_buttons = [shop.confirm]
	var refresh := func():
		var spend := 0
		var sel := []
		for i in bills.size():
			var on: bool = picked[bills[i].key]
			sel.append(on)
			if on:
				spend += int(bills[i].cost)
		shop.refresh(sel, state.cash - spend, spend)
	for i in bills.size():
		var key: String = bills[i].key
		shop.cards[i].pressed.connect(func():
			if shop.paying:
				return
			picked[key] = not picked[key]
			var snd := "box" if key == "wish" else "g_" + key
			Sfx.play(snd, -3.0 if picked[key] else -9.0, 1.0 if picked[key] else 0.82)
			refresh.call()
			if picked[key] and shop.confirm.disabled:
				Sfx.play_later(0.18, "error", -8.0))
	shop.confirm.pressed.connect(func():
		if shop.confirm.disabled or shop.paying:
			return
		await shop.pay()
		if is_instance_valid(shop):
			_apply_budget(day, bills, picked))
	refresh.call()
	shop.modulate.a = 0.0
	create_tween().tween_property(shop, "modulate:a", 1.0, 0.35)
	Sfx.play("paper", -8.0)


func _apply_budget(day: int, bills: Array, picked: Dictionary) -> void:
	budget_rows = []
	_clear_modal()
	var lb := {"day": day, "skipped": [], "wish": -1, "wish_granted": false}
	var changes := []
	for b in bills:
		var on: bool = picked[b.key]
		if on:
			state.cash -= int(b.cost)
		else:
			lb.skipped.append(b.key)
		match b.key:
			"filter":
				if not on:
					state.daughter_health = maxi(0, state.daughter_health - diff().health_loss)
					state.filter_skipped = int(state.get("filter_skipped", 0)) + 1
					changes.append(UI.t("필터 없음 · 건강 −%d%%") % diff().health_loss)
			"heat":
				if not on:
					state.daughter_health = maxi(0, state.daughter_health - Household.COLD_LOSS)
					state.cold_nights = int(state.get("cold_nights", 0)) + 1
					changes.append(UI.t("난방 없음 · 건강 −%d%%") % Household.COLD_LOSS)
			"food":
				if not on:
					state.daughter_health = maxi(0, state.daughter_health - Household.HUNGER_LOSS)
					state.meals_skipped = int(state.get("meals_skipped", 0)) + 1
					changes.append(UI.t("끼니 거름 · 건강 −%d%%") % Household.HUNGER_LOSS)
			"rent":
				if on:
					state.rent_overdue = 0
				else:
					state.rent_overdue = int(state.get("rent_overdue", 0)) + 1
					state.rent_late = int(state.get("rent_late", 0)) + 1
					changes.append(UI.t("집세 연체 %d회") % state.rent_overdue)
					if state.rent_overdue >= 2:
						state.evicted = true
			"wish":
				lb.wish = int(b.wish)
				lb.wish_granted = on
				state.wishes_total = int(state.get("wishes_total", 0)) + 1
				if on:
					state.wishes_granted = int(state.get("wishes_granted", 0)) + 1
					state.daughter_health = mini(100, state.daughter_health + Household.WISH_GAIN)
					changes.append(UI.t("리나의 부탁 · 건강 +%d%%") % Household.WISH_GAIN)
	var notes := []
	if not in_tutorial():
		var delta := 0
		for k in lb.skipped:
			match k:
				"filter": delta -= 2
				"food": delta -= 1
				"rent": delta -= 3
		if lb.skipped.filter(func(k): return k != "wish").is_empty():
			delta += 1
		if lb.wish_granted:
			delta += 1
		if state.get("perfect_pending", false):
			delta += 2
		state.perfect_pending = false
		if not ("food" in lb.skipped):
			state.meal_streak = int(state.get("meal_streak", 0)) + 1
		else:
			state.meal_streak = 0
		if int(state.meal_streak) >= 7:
			Achievements.unlock("meals7")
		if int(state.get("wishes_total", 0)) >= 3 and int(state.get("wishes_granted", 0)) == int(state.get("wishes_total", 0)):
			Achievements.unlock("all_wishes")
		var n := _score(delta)
		if n != "":
			notes.append(n)
	lb.left = state.cash
	lb.overdue = int(state.get("rent_overdue", 0))
	state.last_budget = lb
	state.erase("budget_pending")
	state.erase("budget_tutorial")
	save_game()
	render()
	Sfx.play("paper", -6.0)   # 동전 소리는 계산대(shop.pay)에서 이미 남
	changes.append_array(notes)
	show_toast(UI.t("남은 돈 %s") % money(state.cash) + ("" if changes.is_empty() else " · " + " · ".join(changes)), 2.6)
	_after_budget(day)


## 가계부 결과로 만든 퇴근 후 장면
func _budget_nights(day: int) -> Array:
	var lb: Dictionary = state.get("last_budget", {})
	if int(lb.get("day", -1)) != day:
		return []
	var out := []
	var skipped: Array = lb.get("skipped", [])
	for k in ["food", "heat", "filter", "rent"]:
		if k in skipped:
			var t: String = UI.t(Household.SKIP_NIGHT[k])
			out.append([t % int(lb.get("overdue", 1)) if k == "rent" else t, SceneArt.SKIP[k]])
	if out.is_empty():
		out.append([UI.t(Household.PAID_NIGHTS[day % Household.PAID_NIGHTS.size()]) % money(lb.get("left", 0)), "shop"])
	var wi: int = int(lb.get("wish", -1))
	if wi >= 0:
		var w: Array = Household.WISHES[wi]
		var granted: bool = lb.get("wish_granted", false)
		out.append([UI.t(w[2]) + "\n\n" + UI.t(w[3] if granted else w[4]), "home_sleep" if granted else "song"])
	return out


## 수습을 마친 뒤 난이도와 근무 기간을 고름
## 퇴근 후 리나와의 저녁 장면: 선택 하나가 크레딧 · 건강 · 시민 등급에 반영됨
func _lina_event(ev: Dictionary, day: int, then: Callable) -> void:
	Sfx.set_room("cold" if "heat" in state.get("last_budget", {}).get("skipped", []) else "home")
	_set_mood(false)
	var seen: Array = state.get("lina_seen", [])
	seen.append(day)
	state.lina_seen = seen
	state.lina_count = int(state.get("lina_count", 0)) + 1
	if int(state.lina_count) >= 5:
		Achievements.unlock("lina5")
	var buttons := []
	for k in ["a", "b"]:
		var ch: Dictionary = ev[k]
		var label: String = _choice_text(UI.t(ch.label))
		var c: Dictionary = ch
		buttons.append({"label": label, "style": 1, "on": func(): _lina_result(c, then, ev, day)})
	Sfx.play("paper", -8.0)
	show_modal(UI.t("퇴근 후 · DAY %s · 리나") % pad2(day), UI.t(ev.title), UI.t(ev.body), buttons, 680)


func _lina_result(c: Dictionary, then: Callable, ev: Dictionary, day: int) -> void:
	var cost := int(c.get("cost", 0))
	var lines := []
	var text: String = UI.t(c.result)
	var seen_text: String = c.result   # 수첩에는 실제로 본 결과를 적음
	if cost > state.cash:
		text = UI.t("돈이 모자라서 못 해 줬다. 리나는 괜찮다고 했다.")
		seen_text = "돈이 모자라서 못 해 줬다. 리나는 괜찮다고 했다."
		cost = 0
	else:
		if cost > 0:
			state.cash -= cost
			lines.append(UI.t("크레딧 −$%d") % cost)
		var h := int(c.get("health", 0))
		if h != 0:
			state.daughter_health = clampi(state.daughter_health + h, 0, 100)
			lines.append(UI.t("가족 건강 %s%d%%") % ["+" if h > 0 else "−", absi(h)])
	# 이 시점의 state.day 는 이미 다음 날이므로, 장면이 일어난 날(day)로 적음
	if Notebook.add(state, "lina:%d" % day, "impression", ev.title, seen_text, {"day": day}):
		lines.append(UI.t("수첩에 기록됨"))
	var sc := int(c.get("score", 0))
	if sc != 0:
		var n := _score(sc)
		lines.append(UI.t("시민 등급 점수 %s%d") % ["+" if sc > 0 else "−", absi(sc)])
		if n != "":
			lines.append(n)
	_refresh_badge()
	for i in int(c.get("warn", 0)):
		state.warnings += 1
		lines.append(UI.t("경고 +1"))
	render()
	save_game()
	var body := text
	if not lines.is_empty():
		body += "\n\n[color=#dbb66d]" + " · ".join(lines) + "[/color]"
	show_modal(UI.t("퇴근 후 · 리나"), UI.t("오늘 밤"), body, [{"label": UI.t("이어서"), "on": func(): then.call()}], 640)


func _choose_conditions(next: Callable) -> void:
	var diff_buttons := []
	for k in ["easy", "medium", "hard"]:
		var dd: Dictionary = DIFFICULTIES[k]
		var key: String = k
		diff_buttons.append({"label": UI.t("%s\n%d회째 경고부터 벌금 $%d\n건강 −%d%%") % [UI.t(dd.label), dd.fine_from, dd.fine, dd.health_loss],
			"on": func():
				state.difficulty = key
				var len_buttons := []
				for n in [7, 10, 30]:
					var days: int = n
					len_buttons.append({"label": UI.t("%d일\n남은 근무 %d일") % [days, days - 3],
						"on": func():
							state.campaign_days = days
							state.choose_after_tutorial = false
							save_game()
							render()
							next.call()})
				show_modal(UI.t("정식 발령 · 근무 조건 2 / 2"), UI.t("근무 기간을 선택하십시오"),
					UI.t("며칠 동안 일할지 고릅니다. 마지막 날 정산이 끝나면 엔딩이 나옵니다.\n[color=#7f8a7b]숫자 키 1, 2, 3으로도 고를 수 있습니다.[/color]"), len_buttons, 700)})
	show_modal(UI.t("정식 발령 · 근무 조건 1 / 2"), UI.t("난이도를 선택하십시오"),
		UI.t("난이도에 따라 벌금이 붙는 경고 횟수, 벌금 액수, 필터를 못 샀을 때 떨어지는 건강이 달라집니다. 지금까지 번 돈은 그대로입니다.\n[color=#7f8a7b]숫자 키 1, 2, 3으로도 고를 수 있습니다.[/color]"), diff_buttons, 700)


# ================================================================ 엔딩
## 근무 계약이 중간에 끝나는가 (크레딧 마이너스 · 건강 0 · 경고 누적 재교육)
func _should_fail() -> bool:
	var limit: int = 5 if state.get("challenge", "") == "strict" else Endings.REEDUCATION_WARNINGS
	if not in_tutorial() and int(state.warnings) >= limit:
		state.reeducated = true
	return state.cash < 0 or state.daughter_health <= 0 or state.get("reeducated", false)


func finish_game(game_over: bool) -> void:
	if game_over and not state.failed:
		state.failed = true
		save_game()
		Crt.glitch_burst(1.0, 0.6)
		await wait(0.55)
		await Crt.power_off()
		await wait(0.6)
		Crt.power_on(0.9)
	show_ending(game_over)


## force: 점검 도구가 특정 엔딩을 띄울 때만 씀
func show_ending(game_over: bool, force := "") -> void:
	if game_over:
		state.failed = true
	else:
		state.completed = true
	locked = true
	save_game()
	show_idle_case()
	_clear_modal()
	var end_id: String = force if force != "" else Endings.pick(state, game_over)
	var info: Dictionary = Endings.by_id(end_id)
	var title: String = UI.t(info.title)
	var text: String = UI.t(info.text)
	match end_id:
		"correction":
			text = text % int(round(100.0 * state.accurate / maxi(1, state.judged)))
		"flawless":
			text = text % state.judged
		"handtomouth":
			text = text % money(state.cash)
		"filter":
			# 살 돈이 있었는데 사지 않은 경우에는 ‘크레딧이 부족해’라고 말하지 않음
			if int(state.cash) >= Household.FILTER:
				text = UI.t(Endings.FILTER_UNBOUGHT)
			text = text % state.daughter_health
		"winter":
			text = text % state.daughter_health
		"normal":
			text = text % state.campaign_days
		"reeducation":
			text = text % state.warnings
	var is_new := Saves.unlock_ending(end_id)
	if not game_over:
		Achievements.unlock("complete")
		if state.get("challenge", "") != "":
			Achievements.unlock("challenge")
	var beta := Build.is_beta()
	var beta_end := beta and not game_over
	if beta_end:
		title = UI.t("내일은 여섯째 날입니다")
		text = UI.t("닷새 동안 글 %d건을 판정했습니다. 그중 %d건이 규정과 맞았습니다.") % [state.judged, state.accurate]
		text += "\n" + (UI.t("규정을 어기고 약을 보낸 건이 1건 있습니다.") if state.get("rescued_child", false) else UI.t("약을 구하던 글은 기각하셨습니다."))
		text += UI.t("\n\n문틈으로 들어온 종이는 양말 서랍에 넣었다. 신고 기한은 24시간이다.")
	elif not game_over and not end_id in ["ink", "nextissue", "eye", "flawless", "silent", "warmroom"]:
		text += UI.t(World.ENDING_TAIL)
		if state.get("resist_wiped", false):
			text += UI.t("\n\n감사일에 보니 고발 기록 몇 줄이 비어 있었다. 포스는 그 화면을 한참 보다가 다음 장으로 넘겼다.")
		elif state.get("resist_helped", false):
			text += UI.t("\n\n우편함에 ‘잉크 제4호’가 와 있었다. 맨 밑에 작게 ‘04-B 님께’라고 찍혀 있다.")
		elif state.get("resist_reported", false):
			text += UI.t("\n\n보안팀에서 연락망 하나를 끊었다고 알려 왔다. 명세서에 ‘협조 보상’이 한 줄 붙었다.")
		if state.get("ezra_reported", false):
			text += UI.t("\n\n연행자 명단 맨 아래에 에즈라 헤일이 있었다. 옆 칸에 내 보고서 번호가 적혀 있다.")
		elif state.get("ezra_choice", "") != "":
			text += UI.t("\n\n‘잉크’는 아직 나온다. 활자 하나가 여전히 삐딱하다. 일부러 그러는 것 같다.")
	for c in ending.get_children():
		c.queue_free()
	var ew := UI.Wall.new()
	ew.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(ew, ending, 0, 0, 1, 1)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending.add_child(center)
	var eb_text := (UI.t("체험판 종료") if beta_end else (UI.t("근무 계약 종료") if game_over else UI.t("%d일 근무 기록 · 최종 결산") % state.campaign_days))
	var ed := UI.dialog(880, eb_text + " · " + date_for(state.day), "")
	center.add_child(ed[0])
	var v: VBoxContainer = ed[1]
	v.add_theme_constant_override("separation", 10)
	var hidden_end: bool = Endings.by_id(end_id).get("hidden", false)
	var badge_head := UI.t("체험판 · 정식 출시를 기대해 주세요") if beta_end else (UI.t("근무 계약 종료") if beta else UI.t("히든 엔딩") if hidden_end else UI.t("엔딩 %d / %d") % [Endings.index_of(end_id) + 1, Endings.main_count()])
	var badge := UI.make_label(badge_head + ("" if beta else (UI.t("  ·  새로 기록됨") if is_new else UI.t("  ·  이미 본 엔딩"))), 14, UI.C_AMBER if (hidden_end or beta) else (UI.C_GREEN_B if is_new else UI.C_MUTED), UI.F_PIXEL)
	v.add_child(badge)
	var tl := UI.make_label(title, 40, Color("eef1e3"), UI.F_BOLD)
	v.add_child(tl)
	if beta_end:
		text += UI.t("\n\n[color=#a7cf82]체험판은 여기까지입니다. 플레이해 주셔서 감사합니다.\n정식 버전은 30일까지 이어집니다.[/color]")
	# 왼쪽 삽화(2배), 오른쪽 글
	var story := HBoxContainer.new()
	story.add_theme_constant_override("separation", 20)
	v.add_child(story)
	var tex := SceneArt.get_texture("underdoor" if beta_end else SceneArt.ENDING.get(end_id, ""))
	var text_w := 820.0
	if tex != null:
		var pf := PanelContainer.new()
		pf.add_theme_stylebox_override("panel", UI.bevel(Color("050806"), false, 3.0))
		pf.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var pic := TextureRect.new()
		pic.texture = tex
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(256, 224)
		pf.add_child(pic)
		story.add_child(pf)
		text_w -= 256 + 6 + 20
	var body := UI.rich(16, UI.C_SOFT)
	body.custom_minimum_size = Vector2(text_w, 0)
	body.text = UI.keep_words(text)
	story.add_child(body)
	# 긴 결말은 글자를 줄여 위아래 여백을 남김 (브라운관 효과의 휜 가장자리에 잘리지 않게)
	body.size.x = text_w
	for f in [[16, 6], [15, 4], [14, 3], [13, 2]]:
		for k in ["normal_font_size", "bold_font_size"]:
			body.add_theme_font_size_override(k, f[0])
		body.add_theme_constant_override("line_separation", f[1])
		if body.get_content_height() <= 270:
			break
	var sep := ColorRect.new()
	sep.color = UI.C_LINE
	sep.custom_minimum_size = Vector2(0, 1)
	v.add_child(sep)
	var acc := "-" if state.judged == 0 else "%d%%" % int(round(100.0 * state.accurate / state.judged))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var stats := [[UI.t("최종 크레딧"), money(state.cash)], [UI.t("가족 건강"), "%d%%" % state.daughter_health], [UI.t("판정 정확도"), acc], [UI.t("누적 경고"), UI.t("%d회") % state.warnings],
		[UI.t("근무 일수"), UI.t("%d일") % state.day], [UI.t("고발 건수"), UI.t("%d건") % state.reports_filed], [UI.t("구호 승인"), UI.t("예") if state.rescued_child else UI.t("아니오")], [UI.t("근무 중 사건"), UI.t("%d건") % state.events_seen],
		[UI.t("끼니를 거른 날"), UI.t("%d일") % int(state.get("meals_skipped", 0))], [UI.t("난방 없는 밤"), UI.t("%d일") % int(state.get("cold_nights", 0))],
		[UI.t("집세 연체"), UI.t("%d회") % int(state.get("rent_late", 0))], [UI.t("리나의 부탁"), "%d / %d" % [int(state.get("wishes_granted", 0)), int(state.get("wishes_total", 0))]]]
	for st in stats:
		var pc := PanelContainer.new()
		var sb := UI.bevel(Color("0f1511"), false, 8.0)
		pc.add_theme_stylebox_override("panel", sb)
		pc.custom_minimum_size = Vector2(197, 0)
		var sv := HBoxContainer.new()
		var sk := UI.make_label(st[0], 12, UI.C_MUTED)
		sk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sv.add_child(sk)
		var sx := UI.make_label(st[1], 14, UI.C_GREEN_B, UI.F_PIXEL_B)
		for l in [sk, sx]:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
		sk.clip_text = true
		sv.add_child(sx)
		pc.add_child(sv)
		grid.add_child(pc)
	v.add_child(grid)
	var to_title := UI.secondary_button(UI.t("타이틀로"))
	to_title.pressed.connect(func(): Crt.change_scene("res://title.tscn"))
	var again := UI.secondary_button(UI.t("같은 조건으로 새 근무"))
	again.pressed.connect(func():
		# 체험판은 처음 시작할 때와 같이 1일차부터 (4일차부터 시작하면 이틀 만에 끝나 버림)
		Saves.pending_new = {"difficulty": state.difficulty, "campaign_days": state.campaign_days, "tutorial": beta, "choose_after_tutorial": false, "challenge": state.get("challenge", "")}
		Saves.pending_state = null
		Crt.change_scene("res://game.tscn"))
	v.add_child(UI.button_row([to_title, again]))
	ending.visible = true
	var es: Array = Sfx.ENDING.get(end_id, ["office", "end_bad"])
	Sfx.cancel_later()
	Sfx.set_room(es[0])
	Sfx.set_layer("tension", 0.0)
	Sfx.set_layer("heart", 0.0, 1.0)
	Crt.set_context("cinematic")
	ending.modulate.a = 0.0
	create_tween().tween_property(ending, "modulate:a", 1.0, 0.8)
	body.visible_ratio = 0.0
	create_tween().tween_property(body, "visible_ratio", 1.0, 2.2).set_delay(0.5)
	Sfx.play(es[1], -3.0)
	await get_tree().process_frame


# ================================================================ 메일함 · 메시지
func _tab_button(text: String, _g) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	UI.os_button(b, UI.OS_FACE, UI.OS_INK, 12, UI.F_PIXEL_B)
	b.add_theme_stylebox_override("hover_pressed", UI.padded_bevel(UI.OS_FACE.darkened(0.04), false))
	return b


func _build_mail_ui(rules: Control) -> void:
	tab_rules = _tab_button(UI.t("오늘의 규정집"), null)
	tab_mail = _tab_button(UI.t("메일함"), null)
	tab_rules.pressed.connect(func(): _tab_click("rules"))
	tab_mail.pressed.connect(func(): _tab_click("mail"))
	zones.mail = tab_mail
	zones.tab_rules = tab_rules
	mail_box = Control.new()
	mail_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(mail_box, rules, 0.04, 0.0, 0.96, 1.0)
	mail_box.offset_top = 38
	mail_box.offset_bottom = -14
	mail_box.visible = false
	mail_list = UI.RowList.new()
	mail_list.color = Color("c4cbbd")
	UI.place(mail_list, mail_box, 0, 0, 1, 1)
	mail_list.picked.connect(func(i: int): _open_mail(i))
	mail_reader = VBoxContainer.new()
	mail_reader.add_theme_constant_override("separation", 6)
	UI.place(mail_reader, mail_box, 0, 0, 1, 1)
	mail_reader.visible = false
	var back := Button.new()
	back.text = UI.t("← 목록")
	back.flat = true
	back.focus_mode = Control.FOCUS_NONE
	back.alignment = HORIZONTAL_ALIGNMENT_LEFT
	back.add_theme_color_override("font_color", UI.C_MUTED)
	back.add_theme_color_override("font_hover_color", UI.C_GREEN_B)
	back.add_theme_font_size_override("font_size", 14)
	back.pressed.connect(func(): _show_mail_list())
	mail_reader.add_child(back)
	mail_head = UI.rich(12, UI.C_MUTED)
	mail_reader.add_child(mail_head)
	mail_body = UI.rich(12, Color("d3dacb"), false)
	mail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mail_body.scroll_active = true
	mail_body.mouse_filter = Control.MOUSE_FILTER_PASS
	mail_reader.add_child(mail_body)
	mail_choices = VBoxContainer.new()
	mail_choices.add_theme_constant_override("separation", 4)
	mail_reader.add_child(mail_choices)


func _build_notify() -> void:
	notify_box = PanelContainer.new()
	var ns := UI.box(Color(0.13, 0.08, 0.07, 0.97), Color("c0614f"), 1, 3)
	ns.set_content_margin_all(12)
	ns.shadow_color = Color(0, 0, 0, 0.5)
	ns.shadow_size = 16
	notify_box.add_theme_stylebox_override("panel", ns)
	notify_box.mouse_filter = Control.MOUSE_FILTER_STOP
	notify_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UI.place(notify_box, self, 0.69, 0.115, 0.97, 0.115)
	notify_label = UI.rich(12, Color("f0dcd4"))
	notify_box.add_child(notify_label)
	notify_box.visible = false
	notify_box.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			notify_box.visible = false
			rules_pinned = true
			_set_rules_open(true)
			_set_tab("mail")
			if notify_index >= 0:
				_open_mail(notify_index))


func _unread_count() -> int:
	var n := 0
	for it in state.get("inbox", []):
		if not it.get("read", false):
			n += 1
	return n


func _refresh_mail_tab() -> void:
	if tab_mail == null:
		return
	var n := _unread_count()
	tab_mail.text = UI.t("메일함") + (" (%d)" % n if n > 0 else "")
	tab_mail.add_theme_color_override("font_color", Color("a22f1f") if n > 0 else UI.OS_INK)
	if mail_tab == "mail" and mail_open_i < 0:
		_show_mail_list()


## 위쪽 · 아래쪽을 픽셀 오프셋으로 고정 (패널 높이가 바뀌어도 모양이 유지됨)
func _pin(c: Control, top: float, bottom: float, anchor_y: float) -> void:
	c.anchor_top = anchor_y
	c.anchor_bottom = anchor_y
	c.offset_top = top
	c.offset_bottom = bottom


## 규정집 · 메일함 서랍: 화면 아래에 탭 줄만 보이다가 마우스를 대거나 알림이 오면 위로 튀어나옴
func _set_rules_open(open: bool, animate := true) -> void:
	if rules_panel == null:
		return
	var changed := open != rules_open
	rules_open = open
	var top := DRAWER_TOP_OPEN if open else DRAWER_TOP_SHUT
	rules_chev.tooltip_text = UI.t("접기")
	if not open:
		rules_text.visible = false
		mail_box.visible = false
		tab_rules.set_pressed_no_signal(false)
		tab_mail.set_pressed_no_signal(false)
	else:
		_set_tab(mail_tab, false)
	if animate and changed:
		Sfx.play("blip", -12.0, 1.2 if open else 0.8)
		if drawer_tween:
			drawer_tween.kill()
		drawer_tween = create_tween().set_parallel(true)
		var tr := Tween.TRANS_BACK if open else Tween.TRANS_CUBIC
		drawer_tween.tween_property(rules_panel, "anchor_top", top, 0.28 if open else 0.2).set_trans(tr).set_ease(Tween.EASE_OUT)
		drawer_tween.tween_property(rules_panel, "anchor_bottom", top + DRAWER_H, 0.28 if open else 0.2).set_trans(tr).set_ease(Tween.EASE_OUT)
	else:
		rules_panel.anchor_top = top
		rules_panel.anchor_bottom = top + DRAWER_H


var drawer_tween: Tween = null


## 알림 등으로 서랍을 잠시 튀어나오게 함
func _pop_drawer(tab: String, seconds := 4.5) -> void:
	mail_tab = tab
	rules_pop = seconds
	_set_rules_open(true)


func _chev_click() -> void:
	if rules_pinned:
		rules_pinned = false
		_set_rules_open(false)
	else:
		rules_pinned = true
		_set_rules_open(true)


func _tab_click(t: String) -> void:
	if coach_task == "open:" + t:
		rules_pinned = true
		_set_rules_open(true, false)
		_set_tab(t)
		_coach_did("open:" + t)
		return
	if rules_pinned and mail_tab == t:
		rules_pinned = false
		_set_rules_open(false)
		return
	rules_pinned = true
	if not rules_open:
		_set_rules_open(true)
	_set_tab(t)


func _drawer_overlay_blocked() -> bool:
	return modal.visible or _desk_note_open() or report_layer.visible or pause_layer.visible or prologue.visible or intro.visible or ending.visible or get_tree().paused


## 마우스가 서랍 위에 있으면 열고, 벗어나면 잠시 뒤 닫음
func _update_drawer(delta: float) -> void:
	if rules_panel == null or coach.visible:   # 안내 중에는 저절로 열리고 닫히지 않음
		return
	if _drawer_overlay_blocked():
		if rules_open and not rules_pinned:
			_set_rules_open(false, false)
		return
	rules_pop = maxf(0.0, rules_pop - delta)
	var mp := get_global_mouse_position()
	var inside := (rules_open and rules_panel.get_global_rect().grow(8.0).has_point(mp)) \
		or tab_rules.get_global_rect().has_point(mp) or tab_mail.get_global_rect().has_point(mp)
	if inside and not rules_open:
		mail_tab = "mail" if tab_mail.get_global_rect().has_point(mp) else "rules"
	if inside:
		rules_leave = 0.0
		if not rules_open:
			_set_rules_open(true)
	elif rules_open and not rules_pinned and rules_pop <= 0.0:
		rules_leave += delta
		if rules_leave > 0.45:
			rules_leave = 0.0
			_set_rules_open(false)


func _set_tab(t: String, sound := true) -> void:
	mail_tab = t
	rules_text.visible = t == "rules"
	mail_box.visible = t == "mail"
	tab_rules.set_pressed_no_signal(rules_open and t == "rules")
	tab_mail.set_pressed_no_signal(rules_open and t == "mail")
	if t == "mail":
		_show_mail_list()
	if sound:
		Sfx.play("blip", -10.0)


func _push_mail(item: Dictionary) -> int:
	var base := {"id": "", "day": state.day, "from": "", "subject": "", "fmt": [], "body": "", "read": false,
		"kind": "mail", "rid": "", "chosen": -1, "thread": []}
	for k in item:
		base[k] = item[k]
	if not state.has("inbox"):
		state.inbox = []
	state.inbox.append(base)
	while state.inbox.size() > 40:
		# 앞에서 한 통 빠지면 번호가 하나씩 당겨짐: 열어 둔 메일 · 알림이 가리키는 번호도 맞춤
		state.inbox.pop_front()
		notify_index -= 1
		if mail_open_i > 0 and rules_open and mail_tab == "mail":
			_open_mail(mail_open_i - 1)
		elif mail_open_i >= 0:
			_show_mail_list()
	return state.inbox.size() - 1


func _has_mail(id: String) -> bool:
	for it in state.get("inbox", []):
		if it.id == id:
			return true
	return false


## 근무 지침이 뜰 때: 부서 공지 · 감사관 메모 · 오늘의 특별 수칙
func _deliver_day_mail() -> void:
	var day: int = state.day
	if _has_mail("d%d-rule" % day):
		return
	if state.get("inbox", []).is_empty():
		_push_mail({"id": "welcome", "from": MailData.WELCOME[0], "subject": MailData.WELCOME[1], "body": MailData.WELCOME[2]})
	var nt: Array = MailData.NOTICES[(day - 1) % MailData.NOTICES.size()]
	_push_mail({"id": "d%d-notice" % day, "from": nt[0], "subject": nt[1], "body": nt[2]})
	if VOSS_MEMO.has(day) or (day == state.campaign_days and day >= 7):
		if VOSS_MEMO.has(day):
			Notebook.add(state, "voss:%d" % day, "clue", "감사관 포스의 메모", VOSS_MEMO[day])
		_push_mail({"id": "d%d-voss" % day, "from": "감사관 포스", "subject": "감사관 메모",
			"body": VOSS_MEMO.get(day, "마지막 근무일입니다. 당신의 기록 전체가 내일 아침 내 책상에 올라옵니다.")})
	for r in ExtraRules.RULES:
		if int(r.from) == day:
			_push_mail({"id": "d%d-law%d" % [day, r.no], "from": "옴니코프", "subject": "규정 개정 공지 · 새 규정 %02d", "fmt": [r.no],
				"body": "오늘부터 새 규정이 시행됩니다. 규정집의 [color=#dbb66d]NEW[/color] 항목을 확인하십시오.\n\n[b]%s[/b]", "bfmt": [r.title]})
		elif r.no == 5 and day > int(r.from):
			_push_mail({"id": "d%d-watch" % day, "from": "보안팀", "subject": "오늘의 감시 대상 명단",
				"body": "오늘의 감시 대상: [b]%s[/b]\n명단의 게시자가 올린 글은 내용과 상관없이 고발하십시오.", "bfmt": [", ".join(_watchlist(day))]})
	if Household.rent_due(day):
		var rm: Array = Household.RENT_MAIL
		_push_mail({"id": "d%d-rent" % day, "from": rm[0], "subject": rm[1], "body": rm[2],
			"bfmt": [money(Household.rent_amount(int(state.get("rent_overdue", 0))))]})
	if World.STATE_MAIL.has(day):
		var sm: Array = World.STATE_MAIL[day]
		_push_mail({"id": "d%d-state" % day, "from": sm[0], "subject": sm[1], "body": sm[2]})
	if day == Household.PRICE_UP_DAY:
		var pm: Array = Household.PRICE_MAIL
		_push_mail({"id": "d%d-price" % day, "from": pm[0], "subject": pm[1], "body": pm[2]})
	var rk := MailData.rule_for_day(day)
	var fmt := [MailData.rule_sector(day)] if rk == "sector" else []
	_push_mail({"id": "d%d-rule" % day, "kind": "rule", "from": "감사 부서", "subject": MailData.SPECIAL_RULES[rk].title,
		"body": MailData.SPECIAL_RULES[rk].body, "fmt": fmt})
	save_game()


## 게시물을 열 때: 조건에 맞는 ‘알 수 없는 번호’ 메시지 도착
func _check_messages() -> void:
	var sent: Array = state.get("msgs_sent", [])
	for r in MailData.CHAT:
		if r.id in sent or r.day != state.day or state.index < r.at or in_tutorial():
			continue
		sent.append(r.id)
		state.msgs_sent = sent
		if r.need == "friend" and int(state.get("friend", 0)) < 1:
			continue
		var ci := _push_mail({"id": r.id, "kind": "chat", "from": MailData.COWORKER, "subject": "", "body": r.body, "rid": r.id})
		save_game()
		_notify(ci)
		return
	for r in MailData.RESIST:
		if r.id in sent or r.day != state.day or state.index < r.at:
			continue
		sent.append(r.id)
		state.msgs_sent = sent
		var reported: bool = state.get("resist_reported", false)
		var ok := true
		if r.need == "contacted":
			ok = state.get("resist_contacted", false) and not reported
		elif r.need == "trusted":
			ok = int(state.get("resist_trust", 0)) >= 1 and not reported
		if not ok:
			continue
		var body: String = r.body
		if r.has("body_helped") and state.get("resist_helped", false):
			body = r.body_helped
		if r.id == "r1":
			state.resist_contacted = true
			_note_event("resist-r1")
		var i := _push_mail({"id": r.id, "kind": "sms", "from": MailData.UNKNOWN, "subject": "", "body": body, "rid": r.id})
		save_game()
		_notify(i)


func _resist(rid: String) -> Dictionary:
	for r in MailData.CHAT:
		if r.id == rid:
			return r
	for r in MailData.RESIST:
		if r.id == rid:
			return r
	return {}


func _mail_subject(it: Dictionary) -> String:
	if it.kind == "sms" or it.kind == "chat":
		var first: String = UI.t(it.body).split("\n")[0]
		return first if first.length() <= 26 else first.substr(0, 25) + "…"
	var t := UI.t(it.subject)
	if not it.fmt.is_empty():
		t = t % it.fmt
	return t


func _show_mail_list() -> void:
	mail_open_i = -1
	mail_reader.visible = false
	mail_list.visible = true
	var inbox: Array = state.get("inbox", [])
	if inbox.is_empty():
		mail_list.show_note("\n[center][color=#6f7b6f]" + UI.t("아직 받은 메일이 없습니다.") + "[/color][/center]")
		return
	var rows := []
	for i in range(inbox.size() - 1, -1, -1):
		var it: Dictionary = inbox[i]
		var dot := "[color=#dbb66d]●[/color] " if not it.read else "[color=#3b473a]○[/color] "
		var tag: String
		if it.kind == "rule":
			tag = "[color=#dbb66d][%s][/color]" % UI.t("수칙")
		elif it.kind == "sms":
			tag = "[color=#e07868][%s][/color]" % UI.t("문자")
		elif it.kind == "chat":
			tag = "[color=#7fb7c9][%s][/color]" % UI.t("메신저")
		else:
			tag = "[color=#8fae78][%s][/color]" % UI.t("공지")
		var subj := _mail_subject(it)
		var col := "#e3e6d8" if not it.read else "#9aa494"
		rows.append([i, "%s%s [color=%s]%s[/color]\n     [color=#6f7b6f]%s · DAY %s[/color]" % [dot, tag, col, subj, UI.t(it.from), pad2(it.day)]])
	mail_list.show_rows(rows)


func _open_mail(i: int) -> void:
	var inbox: Array = state.get("inbox", [])
	if i < 0 or i >= inbox.size():
		return
	if mail_tab != "mail":
		_set_tab("mail")
	if not rules_open:
		rules_pinned = true
		_set_rules_open(true)
	var it: Dictionary = inbox[i]
	it.read = true
	mail_open_i = i
	mail_list.visible = false
	mail_reader.visible = true
	var subj := _mail_subject(it) if (it.kind != "sms" and it.kind != "chat") else UI.t("새 메시지")
	mail_head.text = "[b][color=#e3e6d8]%s[/color][/b]\n%s · %s" % [subj, UI.t(it.from), date_for(it.day)]
	var body := UI.t(it.body)
	if it.has("bfmt"):
		body = body % it.bfmt.map(func(x): return UI.t(str(x)))
	elif not it.fmt.is_empty() and it.kind == "rule":
		body = body % it.fmt
	for t in it.thread:
		var txt: String = UI.t(t[1])
		if t.size() > 2:
			txt = txt % t[2]
		if t[0] == "me":
			body += "\n\n[right][color=#a6c79a]%s[/color][/right]" % txt
		elif t[0] == "them":
			body += "\n\n[color=#e0a598]%s[/color]" % txt
		else:
			body += "\n\n[color=#8b9689]%s[/color]" % txt
	mail_body.text = body
	for c in mail_choices.get_children():
		c.queue_free()
	if (it.kind == "sms" or it.kind == "chat") and int(it.chosen) < 0:
		var r := _resist(it.rid)
		for ci in r.get("choices", []).size():
			var b := UI.secondary_button(_choice_text(UI.t(r.choices[ci].label)))
			b.custom_minimum_size = Vector2(0, 32)
			b.add_theme_font_size_override("font_size", 14)
			b.focus_mode = Control.FOCUS_NONE
			var cidx: int = ci
			b.pressed.connect(func(): _choose_reply(i, cidx))
			mail_choices.add_child(b)
	_refresh_mail_tab()
	save_game()


func _choose_reply(i: int, ci: int) -> void:
	var it: Dictionary = state.inbox[i]
	if int(it.chosen) >= 0:
		return
	var c: Dictionary = _resist(it.rid).choices[ci]
	it.chosen = ci
	if str(c.get("reply", "")) != "":
		it.thread.append(["me", c.reply])
	if c.get("tell", false):
		state.cash += int(c.cash)
		state.friend_betrayed = true
		state.friend = -9
		it.thread.append(["sys", MailData.REPORTED_REPLY, int(c.cash)])
		Sfx.play("confirm", -2.0)
	elif c.get("report", false):
		state.resist_reported = true
		state.cash += int(c.cash)
		it.thread.append(["sys", MailData.REPORTED_REPLY, int(c.cash)])
		Sfx.play("confirm", -2.0)
	elif str(c.get("answer", "")) != "":
		it.thread.append(["them", c.answer])
	state.resist_trust = int(state.get("resist_trust", 0)) + int(c.get("trust", 0))
	if int(state.get("friend", 0)) >= 0:
		state.friend = int(state.get("friend", 0)) + int(c.get("friend", 0))
		if int(state.friend) >= 2:
			Achievements.unlock("friend")
	if c.has("score"):
		var gn := _score(int(c.score))
		if gn != "":
			show_toast(gn, 2.4)
	if c.get("promise", false):
		state.resist_promised = true
	if c.get("wipe", false):
		state.resist_wiped = true
		for w in int(c.get("warnings", 0)):
			state.warnings += 1
			if state.warnings >= diff().fine_from and not in_tutorial():
				state.cash -= diff().fine
		Crt.glitch_burst(0.9, 0.6)
	render()
	_open_mail(i)


func _notify(i: int) -> void:
	notify_index = i
	_pop_drawer("mail")
	var it: Dictionary = state.inbox[i]
	notify_label.text = "[color=#e07868][b]%s[/b][/color]  [color=#a08a80]%s[/color]\n%s" % [UI.t("새 메시지"), UI.t(it.from), _mail_subject(it)]
	notify_box.visible = true
	notify_box.modulate.a = 0.0
	if notify_tween:
		notify_tween.kill()
	notify_tween = create_tween()
	notify_tween.tween_property(notify_box, "modulate:a", 1.0, 0.2)
	notify_tween.tween_interval(6.0)
	notify_tween.tween_property(notify_box, "modulate:a", 0.0, 0.5)
	notify_tween.tween_callback(func(): notify_box.visible = false)
	Sfx.play("mail", -4.0)
	Crt.glitch_burst(0.3, 0.2, false)


## 오늘의 특별 수칙 보너스 (정확한 판정일 때만, 판정은 원본 데이터 기준)
func _special_bonus(p: Dictionary, action: String, expd: Dictionary) -> int:
	var rk := MailData.rule_for_day(state.day)
	var content: String = p.content
	match rk:
		"sector":
			return 1 if int(p.sector) == MailData.rule_sector(state.day) else 0
		"report":
			return 2 if action == "REPORT" else 0
		"slogan":
			return 1 if action == "REJECT" and state.day >= 2 and not content.ends_with(data.slogan) else 0
		"dissent":
			if action == "REJECT":
				for w in data.forbiddenWords:
					if content.find(w) != -1:
						return 1
	return 0


# ================================================================ 일시 정지
func open_pause() -> void:
	if ending.visible or pause_layer.visible:
		return
	get_tree().paused = true
	pause_layer.visible = true
	Sfx.play("blip", -4.0)
	_pause_main()


func close_pause() -> void:
	_refresh_keys()
	pause_layer.visible = false
	get_tree().paused = false
	if pause_box:
		pause_box.queue_free()
		pause_box = null


var memo_draft := ""   # 쓰다가 닫은 메모
var pause_sub := false   # 일시 정지의 하위 화면(저장 · 불러오기 · 설정 · 확인)인지


func _pause_set(p: Control, sub := true) -> void:
	pause_sub = sub
	if pause_box:
		pause_box.queue_free()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(p)
	pause_layer.add_child(center)
	pause_box = center
	await get_tree().process_frame
	if not is_instance_valid(p):
		return   # 그사이 다른 메뉴로 바뀜
	# 처음부터 어느 버튼도 강조하지 않음 (마우스 · Tab 으로 고름)


func _pause_main() -> void:
	var d := UI.dialog(480, "DAY %s · %s · %s" % [pad2(state.day), UI.t(diff().label), date_for(state.day)], UI.t("일시 정지"))
	var v: VBoxContainer = d[1]
	var items := [[UI.t("계속하기"), func(): close_pause()],
		[UI.t("저장하기"), func(): _pause_slots("save")],
		[UI.t("불러오기"), func(): _pause_slots("load")],
		[UI.t("설정"), func(): _pause_settings()],
		[UI.t("타이틀로"), func(): _pause_confirm_title()]]
	for it in items:
		var b: Button = UI.secondary_button(it[0])
		b.pressed.connect(it[1])
		v.add_child(b)
	v.add_child(UI.make_label(UI.t("판정할 때마다 자동 저장됩니다."), 14, UI.C_MUTED))
	_pause_set(d[0], false)


func _pause_slots(mode: String) -> void:
	var d := UI.dialog(580, UI.t("근무 기록"), UI.t("저장하기") if mode == "save" else UI.t("불러오기"))
	var v: VBoxContainer = d[1]
	v.add_child(UI.build_slot_list(mode, func(slot):
		if mode == "save":
			if Saves.meta(slot).is_empty():
				_save_to(slot)
			else:
				_pause_confirm_slot("save", slot)
		elif slot == "auto":
			_load_from(slot)
		else:
			_pause_confirm_slot("load", slot)))
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _pause_main())
	v.add_child(back)
	_pause_set(d[0])


func _save_to(slot: String) -> void:
	var ok := Saves.write(slot, state)
	Sfx.play("disk" if ok else "error", -2.0)
	_pause_slots("save")
	if ok:
		_pause_flash(UI.t("%s에 저장했습니다.") % Saves.slot_name(slot))
	else:
		_pause_flash(UI.t("저장하지 못했습니다. 디스크 공간을 확인하십시오."), UI.C_RED)


func _load_from(slot: String) -> void:
	var s = Saves.read(slot)
	if s != null:
		Saves.pending_state = s
		Crt.change_scene("res://game.tscn")
	else:
		Sfx.play("error", -6.0)
		_pause_flash(UI.t("기록을 읽을 수 없습니다."), UI.C_RED)


## 있던 기록을 덮어쓰거나 지금 근무를 버리게 되는 경우에만 한 번 물어봄
func _pause_confirm_slot(mode: String, slot: String) -> void:
	var saving := mode == "save"
	var nm: String = Saves.slot_name(slot)
	var d := UI.dialog(520, "", (UI.t("%s에 덮어쓸까요?") if saving else UI.t("%s 기록을 불러올까요?")) % nm)
	var v: VBoxContainer = d[1]
	var m: Dictionary = Saves.meta(slot)
	v.add_child(UI.make_label(str(m.get("saved_at", "")) + "\n" + Saves.describe(m), 14, UI.C_SOFT))
	v.add_child(UI.make_label(UI.t("이 슬롯에 있던 기록은 사라집니다.") if saving else UI.t("지금 근무의 자동 저장은 불러온 기록으로 바뀝니다. 남기려면 먼저 슬롯에 저장하십시오."), 14, UI.C_AMBER))
	var yes := UI.danger_button(UI.t("덮어쓰기") if saving else UI.t("불러오기"))
	yes.pressed.connect(func():
		if saving:
			_save_to(slot)
		else:
			_load_from(slot))
	var no := UI.secondary_button(UI.t("취소"))
	no.pressed.connect(func(): _pause_slots(mode))
	v.add_child(UI.button_row([yes, no]))
	_pause_set(d[0])


func _pause_flash(msg: String, col := UI.C_GREEN_B) -> void:
	await get_tree().process_frame
	if pause_box:
		var l := UI.make_label(msg, 14, col, UI.F_MED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.place(l, pause_layer, 0, 0.88, 1, 0.94)
		var tw := l.create_tween()
		tw.tween_interval(1.4)
		tw.tween_property(l, "modulate:a", 0.0, 0.4)
		tw.tween_callback(l.queue_free)


func _pause_settings() -> void:
	var d := UI.dialog(600, UI.t("단말기 설정"), UI.t("설정"))
	var v: VBoxContainer = d[1]
	v.add_child(UI.build_settings())
	var back := UI.secondary_button(UI.t("뒤로 (Esc)"))
	back.pressed.connect(func(): _pause_main())
	v.add_child(back)
	_pause_set(d[0])


func _pause_confirm_title() -> void:
	var d := UI.dialog(460, "", UI.t("타이틀로 돌아갈까요?"))
	var v: VBoxContainer = d[1]
	v.add_child(UI.make_label(UI.t("판정할 때마다 자동 저장됩니다. 타이틀의 ‘이어하기’로 돌아올 수 있습니다."), 14, UI.C_SOFT))
	var yes := UI.danger_button(UI.t("타이틀로"))
	yes.pressed.connect(func(): Crt.change_scene("res://title.tscn"))
	var no := UI.secondary_button(UI.t("취소"))
	no.pressed.connect(func(): _pause_main())
	v.add_child(UI.button_row([yes, no]))
	_pause_set(d[0])


# ================================================================ 입력
func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		idle_time = 0.0
	# 일시 정지 중에도 Esc 처리 (pause_layer 는 PROCESS_MODE_ALWAYS 이지만 입력은 여기서 받음)
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo or Settings.capturing:
		return
	if Settings.is_key(ke, "fullscreen"):
		Settings.toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif report_layer.visible and (ke.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER] or Settings.is_key(ke, "skip")):
		close_report()
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_ESCAPE and _desk_note_open() and not pause_layer.visible:
		_close_desk_note()
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_ESCAPE and prologue.visible and not pause_layer.visible:
		pro_skip = true
		prologue_advance.emit()
		get_viewport().set_input_as_handled()
	elif ke.keycode == KEY_ESCAPE and not ending.visible and not intro.visible:
		if pause_layer.visible:
			Sfx.play("blip", -6.0)
			if pause_sub:
				_pause_main()
			else:
				close_pause()
		else:
			open_pause()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var ke := event as InputEventKey
	if ke == null or not ke.pressed or ke.echo or pause_layer.visible or Settings.capturing or report_layer.visible or _desk_note_open():
		return
	var is_next := ke.keycode in [KEY_ENTER, KEY_KP_ENTER] or Settings.is_key(ke, "skip")
	var key: int = ke.keycode
	if Settings.is_key(ke, "mail") and coach_task == "open:mail":
		_tab_click("mail")
		get_viewport().set_input_as_handled()
		return
	if Settings.is_key(ke, "mail") and not prologue.visible and not modal.visible and coach_wait == "":
		var to := "mail" if (mail_tab != "mail" or not rules_open) else "rules"
		if not rules_open:
			rules_pinned = true
			_set_rules_open(true)
		_set_tab(to)
		get_viewport().set_input_as_handled()
		return
	if prologue.visible:
		if is_next:
			_prologue_next()
			get_viewport().set_input_as_handled()
		return
	if coach_wait == "do":   # 스페이스를 연타하다 실습을 넘기지 않게 Enter 만 받음
		if coach.visible and key in [KEY_ENTER, KEY_KP_ENTER]:
			coach_advance.emit()
			get_viewport().set_input_as_handled()
		return
	if coach_wait == "next":
		if is_next:
			coach_advance.emit()
			get_viewport().set_input_as_handled()
		return
	if modal.visible:
		var idx := key - KEY_1
		if budget_rows.size() > 0:
			if idx >= 0 and idx < budget_rows.size() and is_instance_valid(budget_rows[idx]):
				budget_rows[idx].emit_signal("pressed")
				get_viewport().set_input_as_handled()
			elif is_next and modal_buttons.size() > 0 and is_instance_valid(modal_buttons[0]) and not modal_buttons[0].disabled:
				modal_buttons[0].emit_signal("pressed")
				get_viewport().set_input_as_handled()
			return
		if idx >= 0 and idx < modal_buttons.size() and is_instance_valid(modal_buttons[idx]) and not modal_buttons[idx].disabled:
			modal_buttons[idx].emit_signal("pressed")
			get_viewport().set_input_as_handled()
		return
	if Settings.is_key(ke, "skip") and typing:
		doc_content.visible_characters = -1
		_finish_typing()
		get_viewport().set_input_as_handled()
		return
	for i in 3:
		if Settings.is_key(ke, ACTION_KEY[ACTIONS[i]]):
			if not action_buttons[i].disabled:
				choose_action(ACTIONS[i])
			get_viewport().set_input_as_handled()
			return
