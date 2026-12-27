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
	"filter": {"name": "의료 필터 교체", "skip": "안 사면 리나 건강 −%d%%"},
	"heat": {"name": "난방 연료", "skip": "안 사면 추위로 건강 −%d%%"},
	"food": {"name": "식료품 (배급 빵 · 통조림)", "skip": "안 사면 끼니를 걸러 건강 −%d%%"},
	"rent": {"name": "집세 (나흘마다)", "skip": "안 내면 연체 · 두 번 밀리면 퇴거"},
	"wish": {"name": "리나의 부탁", "skip": "못 들어줌"},
}

## [물건, 값, 리나의 말, 들어준 밤, 못 들어준 밤]
const WISHES := [
	["크레파스 한 상자", 3, "“학교에서 그림 숙제 있어. 초록색 다 썼어.”",
		"새 크레파스를 사 줬더니 지붕을 세 개나 그렸다. 초록색이 벌써 반 닳았다.",
		"“괜찮아, 친구 거 빌리면 돼.” 그 친구랑은 지난주에 싸웠다고 했었다."],
	["따뜻한 우유 한 병", 2, "“기침할 때 우유 마시면 좀 나아.”",
		"우유를 데워 줬다. 코 밑에 수염이 생겼는데 말 안 해 줬다.",
		"물을 데워서 우유라고 했다. 리나는 한 모금 마시고 “응, 우유네.” 했다."],
	["헌책방의 낡은 동화책", 4, "“옛날 책은 그림이 더 많대. 도장도 없고.”",
		"표지가 떨어진 동화책을 샀다. 같은 쪽을 세 번 읽었다. 네 번째에 리나가 잠들었다.",
		"헌책방 앞에서 리나가 한참 서 있었다. 가자고 하니까 그냥 왔다."],
	["겨울 양말 한 켤레", 3, "“양말에 구멍 났어. 애들이 발가락 나왔다고 놀려.”",
		"새 양말을 신더니 방 끝에서 끝까지 미끄럼을 탄다. 아랫집에서 천장을 쳤다.",
		"구멍을 꿰맸다. 파란 실이 모자라서 끝은 빨간 실이다."],
	["사탕 한 봉지", 1, "“반 친구 생일이야. 다들 하나씩 가져간대.”",
		"사탕 한 봉지를 사 줬다. 리나가 하나를 까서 반으로 쪼개더니 큰 쪽을 나한테 줬다.",
		"“깜빡했다고 할게.” 자기 전까지 그 말을 두 번 더 연습했다."],
	["학교 견학비", 5, "“다음 주에 번영 기념관 견학 간대. 안 가면 교실에서 자습이야.”",
		"견학 신청서에 서명했다. 기념관에 뭐가 있냐고 물었더니 모른다고, 버스를 탄다고 했다.",
		"신청서를 서랍에 넣었다. “그날 배 아플 거야.” 리나가 먼저 말했다."],
	["머리끈 한 개", 1, "“머리가 자꾸 눈 찔러. 반 애들은 다 머리끈 있어.”",
		"거울 앞에서 세 번을 다시 묶었다. 학교 늦는다고 했더니 한 번 더 묶었다.",
		"셔츠 소매를 잘라서 끈을 만들어 줬다. 어차피 단추도 없던 셔츠다."],
	["작은 화분 하나", 4, "“우리 집에도 초록색 있으면 좋겠어. 크레파스 말고 진짜.”",
		"화분을 창가에 놨다. 리나가 아침마다 잎을 센다. 어제도 세 장, 오늘도 세 장.",
		"리나가 화분을 그려서 창가에 붙였다. 물은 안 줘도 된다고 좋아했다."],
	["따뜻한 장갑", 3, "“학교 갈 때 손 시려. 연필이 안 잡혀.”",
		"장갑을 끼고 박수를 치는데 소리가 안 난다. 리나는 이게 왜 웃긴지 한참 설명했다.",
		"학교 앞까지 손을 잡고 갔다. 왼손만 따뜻했다고 한다. 오늘은 오른손을 잡기로 했다."],
	["사진 한 장", 5, "“사진관에서 가족사진 싸게 찍어 준대. 우리 둘이 찍은 건 없잖아.”",
		"사진이 나왔다. 리나는 웃었고 나는 눈을 감았다. 다시 찍으면 돈을 또 내야 한다.",
		"“나중에 찍자.” 했더니 나중이 언제냐고 물었다. 대답을 못 했다."],
]

## 모두 냈을 때의 밤 (주머니에 남은 돈 %s)
const PAID_NIGHTS := [
	"필터, 연료, 빵. 다 사고 %s 남았다.\n계산대에서 영수증을 두 장 줬다. 한 장은 회사로 간다.",
	"배급소 줄이 길었다. 통조림 두 개에 빵 한 덩이. 남은 돈 %s.\n한 번 더 셌는데 그대로다.",
	"번 만큼 나갔다. 남은 건 %s.\n리나는 이불 속에서 벌써 잔다. 신발을 신은 채로.",
	"계산대 직원이 사원증을 보고 거스름돈을 던지듯 줬다. %s.\n동전 하나가 굴러가서 바닥을 더듬었다.",
]
const SKIP_NIGHT := {
	"food": "저녁은 배급 빵 반쪽. 회사에서 먹고 왔다고 하고 리나를 줬다.",
	"heat": "난방을 끊었다. 방에서도 입김이 난다. 리나한테 담요 두 장을 주고 나는 외투를 입고 누웠다.",
	"filter": "필터를 못 갈았다. 경고등이 빨갛다. 리나는 마스크를 쓰고 잔다.",
	"rent": "집주인이 문 밑으로 독촉장을 밀어 넣었다.\n‘연체 %d회. 한 번 더 밀리면 방을 비워 주십시오.’",
}
const HUNGRY_MORNING := "어제 저녁을 걸렀더니 화면 글자가 흐릿하다."
const COLD_MORNING := "밤새 난방 없이 잤다. 손이 곱아서 첫 판정이 늦었다."

## 메일 [보낸 이, 제목, 본문]
const RENT_MAIL := ["집주인 하그로브", "이번 주 집세 안내", "오늘 저녁에 집세 [b]%s[/b] 받으러 갑니다. 문 좀 열어 주세요.\n밀린 분은 $3 더 받습니다. 저도 위에 내야 돼서 어쩔 수 없어요."]
const PRICE_MAIL := ["배급청", "식료품 가격 조정 공지", "식료품이 오늘부터 [b]$8 → $9[/b]입니다.\n빵 무게를 물으면 그대로라고 하십시오."]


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
static func bills(day: int, overdue: int, grade := 2, extra := 0) -> Array:
	var out := [{"key": "filter", "cost": FILTER}, {"key": "heat", "cost": HEAT}, {"key": "food", "cost": food_price(day)}]
	# 시민 등급 · 도전 모드에 따른 가격 보정 (원래 가격은 base 에 남김)
	for b in out:
		b.base = b.cost
		b.cost = maxi(1, int(b.cost) + Citizen.price_delta(grade, b.key) + extra)
	if rent_due(day):
		out.append({"key": "rent", "cost": rent_amount(overdue)})
	var w := wish_for(day)
	if w >= 0:
		out.append({"key": "wish", "cost": int(WISHES[w][1]), "wish": w})
	return out


## 필수 생활비 합계 (부탁 제외)
static func essentials(day: int, overdue: int, grade := 2, extra := 0) -> int:
	var s := 0
	for b in bills(day, overdue, grade, extra):
		if b.key != "wish":
			s += int(b.cost)
	return s
