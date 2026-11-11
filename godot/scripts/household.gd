class_name Household
## 퇴근 후 가계부: 하루 번 돈으로 무엇을 살지 고름 (필터 · 난방 · 식료품 · 집세 · 리나의 부탁).
## 문자열은 한국어 원문이며 화면에 쓸 때 UI.t 로 번역함.

const HEAT := 10
const FILTER := 20
const RENT := 25
const RENT_LATE_FEE := 3
const COLD_LOSS := 8
const HUNGER_LOSS := 6
const WISH_GAIN := 3
const PRICE_UP_DAY := 8

## 항목 순서 = 화면 순서 = 숫자 키 순서
const ITEMS := {
	"filter": {"name": "의료 필터 교체", "skip": "리나 건강 −%d%%"},
	"heat": {"name": "난방 연료", "skip": "추위로 건강 −%d%%"},
	"food": {"name": "식료품 (배급 빵 · 통조림)", "skip": "끼니를 거름 · 건강 −%d%%"},
	"rent": {"name": "집세 (나흘마다)", "skip": "연체 · 두 번 밀리면 퇴거"},
	"wish": {"name": "리나의 부탁", "skip": "들어주지 못함"},
}

## [물건, 값, 리나의 말, 들어준 밤, 못 들어준 밤]
const WISHES := [
	["크레파스 한 상자", 3, "“학교에서 그림 숙제가 있대. 초록색이 다 닳았어.”",
		"리나가 새 크레파스로 지붕을 칠합니다. 초록색만 벌써 반이 닳았습니다.",
		"“괜찮아, 친구 거 빌리면 돼.” 리나는 괜찮지 않은 얼굴로 웃습니다."],
	["따뜻한 우유 한 병", 2, "“기침할 때 우유 마시면 좀 나아.”",
		"리나가 두 손으로 컵을 감싸 쥐고 천천히 마십니다. 오늘 밤 기침은 조금 덜합니다.",
		"당신은 물을 데워 컵에 붓습니다. “우유야.” 리나는 모르는 척 마셔 줍니다."],
	["헌책방의 낡은 동화책", 4, "“옛날 책은 그림이 더 많대. 검열 도장이 없는 거.”",
		"표지가 떨어진 동화책. 리나는 잠들 때까지 같은 쪽을 세 번 읽어 달라고 합니다.",
		"헌책방 창문 너머의 그 책을 리나는 오래 바라보다가, 아무 말 없이 당신 손을 잡습니다."],
	["겨울 양말 한 켤레", 3, "“발가락이 양말 밖으로 나와. 친구들이 웃어.”",
		"리나가 새 양말을 신고 방 안을 미끄러지듯 걸어 다닙니다.",
		"당신은 밤늦게 헌 양말의 구멍을 꿰맵니다. 실이 모자라 색이 다른 실을 씁니다."],
	["사탕 한 봉지", 1, "“반 친구 생일이야. 다들 하나씩 가져간대.”",
		"리나는 사탕을 하나도 먹지 않고 전부 친구 몫으로 챙겨 둡니다.",
		"“나는 깜빡했다고 할게.” 리나는 거짓말을 연습하듯 혼자 중얼거립니다."],
	["학교 견학비", 5, "“다음 주에 번영 기념관 견학 간대. 안 가면 혼자 교실에 남아.”",
		"견학 신청서에 서명합니다. 리나는 기념관이 어떤 곳인지 몰라도 그저 신이 났습니다.",
		"신청서는 서랍에 들어갑니다. “그날 아픈 척할게.” 리나가 먼저 말합니다."],
]

## 모두 냈을 때의 밤 (주머니에 남은 돈 %s)
const PAID_NIGHTS := [
	"필터, 연료, 빵. 전부 사고 나니 주머니에 %s가 남았습니다.\n내일도 벌면 됩니다. 내일도 벌 수 있다면.",
	"배급소 줄은 오늘도 길었습니다. 통조림 두 개와 빵 한 덩이. 남은 돈은 %s.\n당신은 동전을 세어 보고, 한 번 더 셉니다.",
	"오늘 번 돈은 오늘 다 나갔습니다. 남은 건 %s와 내일 아침 9시 출근.\n리나는 이불 속에서 벌써 잠들어 있습니다.",
	"계산대 직원이 당신의 사원증을 보고 거스름돈을 던지듯 내줍니다. %s.\n당신은 아무 말 없이 주워 담습니다.",
]
const SKIP_NIGHT := {
	"food": "저녁은 배급 빵 반쪽입니다. 당신은 배가 부르다고 말하고 남은 쪽을 리나에게 밀어 줍니다.",
	"heat": "난방을 끊었습니다. 방 안에서도 입김이 보입니다. 리나를 담요 두 장으로 감싸고, 당신은 외투를 입은 채 잡니다.",
	"filter": "필터 교체를 미뤘습니다. 경고등이 붉게 바뀌었고, 리나는 마스크를 쓴 채 잠듭니다.",
	"rent": "집주인이 문틈으로 독촉장을 밀어 넣었습니다.\n‘연체 %d회. 한 번 더 밀리면 방을 비워 주십시오.’",
}
const HUNGRY_MORNING := "어젯밤 끼니를 걸렀습니다. 빈속에 화면의 글자가 조금 흐릿합니다."
const COLD_MORNING := "밤새 난방 없이 잤습니다. 손가락이 굳어 첫 판정까지 시간이 걸립니다."

## 메일 [보낸 이, 제목, 본문]
const RENT_MAIL := ["집주인 하그로브", "이번 주 집세 안내", "오늘 퇴근 후 집세 [b]%s[/b]를 받으러 가겠습니다.\n연체 중인 분은 연체료 $3이 붙습니다. 사정은 다들 있습니다. 저도 있습니다."]
const PRICE_MAIL := ["배급청", "식료품 가격 조정 공지", "물자 수급 안정을 위해 오늘부터 배급 식료품 가격이 [b]$8 → $9[/b]으로 조정됩니다.\n질서 있는 소비가 번영을 만듭니다."]


static func food_price(day: int) -> int:
	return 9 if day >= PRICE_UP_DAY else 8


static func rent_due(day: int) -> bool:
	return day % 4 == 3


static func days_to_rent(day: int) -> int:
	return (3 - day % 4 + 4) % 4


static func wish_for(day: int) -> int:
	## 짝수 날마다 리나의 부탁 하나 (없으면 -1)
	if day % 2 != 0 or day < 2:
		return -1
	return (day / 2 - 1) % WISHES.size()


static func rent_amount(overdue: int) -> int:
	return RENT * (1 + overdue) + (RENT_LATE_FEE if overdue > 0 else 0)


## 오늘 퇴근 후 낼 항목 목록 [{key, cost}]
static func bills(day: int, overdue: int) -> Array:
	var out := [{"key": "filter", "cost": FILTER}, {"key": "heat", "cost": HEAT}, {"key": "food", "cost": food_price(day)}]
	if rent_due(day):
		out.append({"key": "rent", "cost": rent_amount(overdue)})
	var w := wish_for(day)
	if w >= 0:
		out.append({"key": "wish", "cost": int(WISHES[w][1]), "wish": w})
	return out


## 필수 생활비 합계 (부탁 제외)
static func essentials(day: int, overdue: int) -> int:
	var s := 0
	for b in bills(day, overdue):
		if b.key != "wish":
			s += int(b.cost)
	return s
