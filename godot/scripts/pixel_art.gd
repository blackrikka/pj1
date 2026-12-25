class_name PixelArt
extends RefCounted
## 게시물 첨부 사진.
## images/photos/<종류>_<번호>.png (tools/gen_photos.py 로 그린 96×72 도트 그림) 가 있으면 그 사진을,
## 없으면 64×48 픽셀 그림을 코드로 그려 낡은 필름 사진처럼 가공합니다.

const W := 64
const H := 48
const PHOTO_DIR := "res://images/photos/"

static var _cache := {}


## 제목·본문에서 사진 소재를 고릅니다. 없으면 ""
static func pick(title: String, content: String) -> String:
	var t := title + " " + content
	# 위에서부터 먼저 맞는 줄을 씁니다. "전단" 은 금지 사진 규정(ExtraRules)이 쓰므로 어떤 글에서도 밀려나지 않게 맨 위에 둡니다.
	var table := [
		["전단", "flyer"],
		# 이야기에 나오는 물건
		["보온병", "thermos"], ["단체 사진", "staff"], ["그네", "swing"], ["인쇄소", "printshop"],
		# 잃어버린 물건 · 살림
		["우산", "umbrella"], ["고양이", "cat"], ["사원증", "idcard"], ["단추", "button"], ["분실물을 보관", "lostbox"],
		["참새", "sparrow"], ["신발", "shoes"], ["구두", "shoes"], ["석탄", "coal"], ["정전", "candle"], ["촛불", "candle"],
		["등교", "schoolbag"], ["가방", "bag"], ["회색 장갑", "grayglove"], ["장갑", "glove"], ["작업복", "uniform"], ["근무복", "uniform"],
		["화분", "pot"], ["꽃", "flower"], ["케이크", "cake"], ["그림", "drawing"],
		# 행사 · 시설
		["규탄", "speaker"], ["방공", "speaker"], ["정수", "water"], ["음악회", "concert"], ["합창단", "concert"],
		["도서", "books"], ["빌린 책", "books"], ["버스", "bus"], ["셔틀", "bus"], ["정원", "garden"], ["텃밭", "garden"],
		# 먹을 것 · 배급
		["곰팡이", "mold"], ["배급 줄", "queue"], ["빵 줄", "queue"], ["네 시간 서서", "queue"], ["배급소", "queue"], ["배급표", "coupon"], ["수프", "meal"], ["배식", "meal"], ["급식", "meal"], ["식사", "meal"], ["저녁을 먹", "supper"],
		["통조림", "cans"], ["식량이 상해", "cans"], ["양이 지난주보다", "rationbox"], ["배급", "ration"], ["빵", "bread"],
		["공장", "factory"], ["설비", "factory"], ["생산", "factory"],
	]
	for row in table:
		if t.find(row[0]) != -1:
			return row[1]
	return ""


## 생성된 사진 (없으면 null)
static func photo(key: String, seed_value: int) -> Texture2D:
	var ck := "photo_%s_%d" % [key if key != "" else "city", seed_value]
	if _cache.has(ck):
		return _cache[ck]
	var k := key if key != "" else "city"
	var found := []
	for i in 6:
		var path := PHOTO_DIR + "%s_%d.png" % [k, i]
		if ResourceLoader.exists(path):
			found.append(path)
	var tex: Texture2D = null
	if not found.is_empty():
		tex = load(found[absi(seed_value) % found.size()])
	_cache[ck] = tex
	return tex


static func make(key: String, seed_value: int) -> Texture2D:
	var ph := photo(key, seed_value)
	if ph:
		return ph
	var ck := "%s_%d" % [key, seed_value % 4]
	if _cache.has(ck):
		return _cache[ck]
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(ck)
	match key:
		"flower": _flower(img, rng)
		"drawing": _drawing(img, rng)
		"meal": _meal(img, rng)
		"bag": _bag(img, rng)
		"uniform": _uniform(img, rng)
		"glove": _glove(img, rng)
		"bread": _bread(img, rng)
		"umbrella": _umbrella(img, rng)
		"flyer": _flyer(img, rng)
		"books": _books(img, rng)
		"bus": _bus(img, rng)
		"factory": _factory(img, rng)
		"garden": _garden(img, rng)
		"concert": _concert(img, rng)
		"rally": _rally(img, rng)
		_: _city(img, rng)
	if key != "drawing":
		_film(img, rng)
	var tex := ImageTexture.create_from_image(img)
	_cache[ck] = tex
	return tex


# ---------------------------------------------------------------- 도형
static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(maxi(y, 0), mini(y + h, H)):
		for xx in range(maxi(x, 0), mini(x + w, W)):
			img.set_pixel(xx, yy, c)


static func _disc(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	for yy in range(maxi(int(cy - r), 0), mini(int(cy + r) + 1, H)):
		for xx in range(maxi(int(cx - r), 0), mini(int(cx + r) + 1, W)):
			if (xx - cx) * (xx - cx) + (yy - cy) * (yy - cy) <= r * r:
				img.set_pixel(xx, yy, c)


static func _tri(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var minx := int(minf(a.x, minf(b.x, c.x)))
	var maxx := int(maxf(a.x, maxf(b.x, c.x)))
	var miny := int(minf(a.y, minf(b.y, c.y)))
	var maxy := int(maxf(a.y, maxf(b.y, c.y)))
	for yy in range(maxi(miny, 0), mini(maxy + 1, H)):
		for xx in range(maxi(minx, 0), mini(maxx + 1, W)):
			var p := Vector2(xx + 0.5, yy + 0.5)
			var d1 := (p - b).cross(a - b)
			var d2 := (p - c).cross(b - c)
			var d3 := (p - a).cross(c - a)
			var neg := d1 < 0 or d2 < 0 or d3 < 0
			var pos := d1 > 0 or d2 > 0 or d3 > 0
			if not (neg and pos):
				img.set_pixel(xx, yy, col)


static func _line(img: Image, a: Vector2, b: Vector2, c: Color, jitter := 0.0, rng: RandomNumberGenerator = null) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n:
		var p := a.lerp(b, float(i) / maxf(n - 1, 1))
		if rng and jitter > 0.0:
			p += Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter))
		if p.x >= 0 and p.x < W and p.y >= 0 and p.y < H:
			img.set_pixel(int(p.x), int(p.y), c)


static func _grad(img: Image, top: Color, bottom: Color, y0 := 0, y1 := H) -> void:
	for yy in range(y0, y1):
		var c := top.lerp(bottom, float(yy - y0) / maxf(y1 - y0 - 1, 1))
		for xx in W:
			img.set_pixel(xx, yy, c)


const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


## 도트 느낌: 살짝 따뜻한 색조 + 채널당 10단계로 줄인 색 (잡음·비네트 없이 또렷하게)
static func _film(img: Image, _rng: RandomNumberGenerator) -> void:
	var lv := 9.0
	for yy in H:
		for xx in W:
			var c := img.get_pixel(xx, yy)
			var lum := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			c = c.lerp(Color(lum * 1.08, lum * 0.98, lum * 0.82), 0.15)
			img.set_pixel(xx, yy, Color(roundf(c.r * lv) / lv, roundf(c.g * lv) / lv, roundf(c.b * lv) / lv))


# ---------------------------------------------------------------- 장면
static func _flower(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("c9c2a8"), Color("a99f86"), 0, 32)
	_rect(img, 40, 4, 18, 22, Color("dfe6e8"))
	_rect(img, 48, 4, 1, 22, Color("8f8a78"))
	_rect(img, 40, 14, 18, 1, Color("8f8a78"))
	_grad(img, Color("6e4f36"), Color("4f3826"), 32, H)
	_rect(img, 22, 24, 12, 12, Color("5d7584"))
	_rect(img, 24, 22, 8, 3, Color("4d6472"))
	for i in 3:
		var tip := Vector2(18 + i * 10 + rng.randi_range(-2, 2), 8 + rng.randi_range(0, 5))
		_line(img, Vector2(28, 23), tip, Color("4e7a3a"))
		var col: Color = [Color("e0788a"), Color("f0cf5a"), Color("e8a0b8")][i]
		_disc(img, tip.x, tip.y, 3.2, col)
		_disc(img, tip.x, tip.y, 1.0, Color("f7e7a0"))


static func _drawing(img: Image, rng: RandomNumberGenerator) -> void:
	_rect(img, 0, 0, W, H, Color("f4f1e6"))
	_disc(img, 9, 9, 5, Color("f2c84b"))
	for i in 8:
		var a := TAU * i / 8.0
		_line(img, Vector2(9, 9) + Vector2(cos(a), sin(a)) * 6, Vector2(9, 9) + Vector2(cos(a), sin(a)) * 9, Color("f2c84b"))
	_rect(img, 24, 22, 22, 16, Color("5fa35a"))
	_tri(img, Vector2(21, 23), Vector2(35, 10), Vector2(49, 23), Color("2f6b32"))
	_rect(img, 28, 26, 5, 5, Color("f2d75a"))
	_rect(img, 38, 28, 5, 10, Color("8a5a3a"))
	_rect(img, 0, 40, W, 8, Color("8cc56f"))
	for k in 3:
		var x := 8 + k * 7
		_disc(img, x, 30, 2, Color("3a3a3a"))
		_line(img, Vector2(x, 32), Vector2(x, 38), Color("3a3a3a"), 0.4, rng)
		_line(img, Vector2(x - 3, 34), Vector2(x + 3, 34), Color("3a3a3a"), 0.4, rng)
	# 크레용 질감
	for i in 120:
		var x := rng.randi_range(0, W - 1)
		var y := rng.randi_range(0, H - 1)
		var c := img.get_pixel(x, y)
		img.set_pixel(x, y, c.lightened(0.12))


static func _meal(img: Image, rng: RandomNumberGenerator) -> void:
	_rect(img, 0, 0, W, H, Color("7d817c"))
	_rect(img, 6, 6, 52, 36, Color("b4b9b2"))
	_rect(img, 7, 7, 50, 34, Color("c7ccc5"))
	_disc(img, 20, 18, 8, Color("eeeeea"))
	_disc(img, 20, 18, 6, Color("a6703f"))
	_disc(img, 42, 18, 8, Color("eeeeea"))
	_disc(img, 42, 18, 6, Color("e9e3cf"))
	_rect(img, 13, 30, 18, 8, Color("c99a5b"))
	_rect(img, 36, 31, 16, 6, Color("6f9a4f"))
	_line(img, Vector2(54, 8), Vector2(54, 38), Color("8d918a"))


static func _bag(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("b4b8b0"), Color("8a8e86"))
	_rect(img, 0, 34, W, 4, Color("6d4e36"))
	_rect(img, 4, 38, 3, 10, Color("4b3626"))
	_rect(img, 57, 38, 3, 10, Color("4b3626"))
	_rect(img, 18, 16, 28, 18, Color("2f62b0"))
	_rect(img, 18, 22, 28, 2, Color("1f4a88"))
	_rect(img, 22, 26, 8, 5, Color("4a7ec8"))
	for i in 14:
		var a := PI + PI * i / 13.0
		img.set_pixel(int(32 + cos(a) * 9), int(16 + sin(a) * 9), Color("2f5888"))


static func _uniform(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("b8b19a"), Color("9a937c"))
	_line(img, Vector2(20, 8), Vector2(44, 8), Color("6b5a40"))
	_rect(img, 22, 10, 20, 30, Color("4e6248"))
	_rect(img, 14, 10, 8, 18, Color("465a41"))
	_rect(img, 42, 10, 8, 18, Color("465a41"))
	for i in 4:
		_rect(img, 31, 14 + i * 6, 2, 2, Color("d8c27a"))
	_rect(img, 24, 14, 5, 3, Color("6f8466"))


static func _glove(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("8d7a62"), Color("6e5c47"))
	_rect(img, 24, 22, 16, 16, Color("9a9c98"))
	for i in 4:
		_rect(img, 24 + i * 4, 10 + absi(i - 1) * 2, 3, 13, Color("a6a8a4"))
	_rect(img, 18, 26, 7, 4, Color("a6a8a4"))
	_rect(img, 24, 36, 16, 4, Color("6f716d"))


static func _bread(img: Image, rng: RandomNumberGenerator) -> void:
	_rect(img, 0, 0, W, H, Color("6b6d68"))
	_disc(img, 32, 25, 20, Color("d8d6cf"))
	_disc(img, 32, 25, 18, Color("e7e5de"))
	for yy in range(14, 36):
		for xx in range(16, 48):
			var dx := (xx - 32) / 15.0
			var dy := (yy - 25) / 9.0
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(xx, yy, Color("c08c4f") if dy > -0.5 else Color("a8743d"))
	for i in 9:
		_disc(img, rng.randf_range(20, 44), rng.randf_range(18, 32), rng.randf_range(1.2, 2.6), Color("6f8a5e").lerp(Color("cfd8c0"), rng.randf()))


static func _umbrella(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("3b4a5c"), Color("27323f"))
	for i in 60:
		var x := rng.randi_range(0, W - 1)
		var y := rng.randi_range(0, H - 4)
		_line(img, Vector2(x, y), Vector2(x - 1, y + 3), Color("7f93a8"))
	for yy in range(10, 26):
		for xx in range(12, 52):
			var dx := (xx - 32) / 20.0
			var dy := (yy - 26) / 16.0
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(xx, yy, Color("2f2f36") if int(xx / 5) % 2 == 0 else Color("3b3b44"))
	_line(img, Vector2(32, 26), Vector2(32, 40), Color("8f7a5a"))
	_rect(img, 29, 40, 4, 1, Color("8f7a5a"))


static func _flyer(img: Image, rng: RandomNumberGenerator) -> void:
	for yy in H:
		for xx in W:
			var brick := (yy % 6 == 0) or ((xx + (6 if int(yy / 6) % 2 == 0 else 0)) % 12 == 0)
			img.set_pixel(xx, yy, Color("6e4a3c") if brick else Color("8a5b48"))
	_rect(img, 18, 6, 28, 36, Color("e7e2d4"))
	_rect(img, 22, 10, 20, 6, Color("b8342a"))
	_rect(img, 30, 11, 4, 4, Color("e7e2d4"))
	for i in 6:
		_rect(img, 21, 20 + i * 3, rng.randi_range(14, 22), 1, Color("2b2b2b"))
	_rect(img, 31, 4, 2, 3, Color("9a9a9a"))


static func _books(img: Image, rng: RandomNumberGenerator) -> void:
	_rect(img, 0, 0, W, H, Color("5a4330"))
	for shelf in 2:
		var y0 := 4 + shelf * 22
		var x := 3
		while x < W - 4:
			var w := rng.randi_range(3, 6)
			var h := rng.randi_range(13, 18)
			var col: Color = [Color("8a3b2e"), Color("3d5a6e"), Color("5e6e3a"), Color("b39a5a"), Color("6a4a6e")][rng.randi() % 5]
			_rect(img, x, y0 + 18 - h, w, h, col)
			_rect(img, x, y0 + 18 - h + 3, w, 1, col.lightened(0.3))
			x += w + 1
		_rect(img, 0, y0 + 18, W, 3, Color("3d2c1e"))


static func _bus(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("9aa29a"), Color("b8b2a0"), 0, 30)
	_rect(img, 0, 30, W, 18, Color("55585a"))
	_rect(img, 0, 38, W, 1, Color("d8d0a0"))
	_rect(img, 8, 14, 46, 18, Color("c9a640"))
	for i in 5:
		_rect(img, 11 + i * 8, 17, 6, 6, Color("4f6470"))
	_rect(img, 8, 26, 46, 2, Color("8a6f2a"))
	_disc(img, 16, 33, 3.5, Color("1f1f1f"))
	_disc(img, 46, 33, 3.5, Color("1f1f1f"))


static func _factory(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("b8916a"), Color("8a8073"), 0, 34)
	for i in 6:
		_disc(img, 14 + i * 5 + rng.randf_range(-1, 1), 10 - i * 1.2, 3.5 + i * 0.6, Color("9b948a").lerp(Color("c4b8a6"), i / 6.0))
	_rect(img, 12, 12, 4, 16, Color("4a4540"))
	_rect(img, 40, 16, 4, 12, Color("4a4540"))
	_rect(img, 4, 26, 56, 22, Color("3e3a36"))
	for i in 5:
		_tri(img, Vector2(4 + i * 11, 26), Vector2(15 + i * 11, 26), Vector2(15 + i * 11, 20), Color("3e3a36"))
	for i in 6:
		_rect(img, 8 + i * 8, 32, 4, 4, Color("d8b45a"))


static func _garden(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("a9b4a0"), Color("8a9a80"), 0, 24)
	_grad(img, Color("5a4632"), Color("4a3826"), 24, H)
	for row in 3:
		for i in 8:
			var x := 4 + i * 8 + row * 2
			var y := 28 + row * 6
			_disc(img, x, y, 2.4, Color("5f8f47").lerp(Color("8fb862"), rng.randf()))


static func _concert(img: Image, rng: RandomNumberGenerator) -> void:
	_rect(img, 0, 0, W, H, Color("2a2622"))
	_tri(img, Vector2(20, 0), Vector2(44, 0), Vector2(52, 34), Color("5a5038"))
	_tri(img, Vector2(20, 0), Vector2(12, 34), Vector2(52, 34), Color("5a5038"))
	_rect(img, 0, 34, W, 14, Color("4a3a2a"))
	_rect(img, 28, 22, 4, 12, Color("1e1a16"))
	_disc(img, 30, 20, 2.4, Color("1e1a16"))
	for i in 10:
		_disc(img, 3 + i * 6.5, 44, 3, Color("15120f"))


static func _city(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("b39b78"), Color("8f8678"), 0, 34)
	var x := 0
	while x < W:
		var w := rng.randi_range(5, 10)
		var h := rng.randi_range(10, 26)
		_rect(img, x, H - 14 - h, w, h + 14, Color("3d3c3a").lerp(Color("5a5752"), rng.randf()))
		for wy in range(H - 12 - h, H - 4, 4):
			for wx in range(x + 1, x + w - 1, 3):
				if rng.randf() < 0.3 and wx < W:
					img.set_pixel(wx, wy, Color("d8b45a"))
		x += w + 1


## 집회 · 시위 장면: 붉은 현수막 · 피켓 · 치켜든 주먹 (규정 06 금지 이미지)
static func _rally(img: Image, rng: RandomNumberGenerator) -> void:
	_grad(img, Color("8f8a80"), Color("b0a48e"), 0, 30)
	_rect(img, 0, 30, W, 18, Color("4d4a45"))
	# 건물 실루엣
	_rect(img, 0, 8, 12, 24, Color("5e5a54"))
	_rect(img, 52, 4, 12, 28, Color("5e5a54"))
	# 붉은 현수막
	_rect(img, 10, 10, 44, 9, Color("b3332a"))
	for i in 5:
		_rect(img, 14 + i * 8, 13, 5, 3, Color("efe4d2"))
	_line(img, Vector2(10, 10), Vector2(10, 30), Color("3a2a22"))
	_line(img, Vector2(53, 10), Vector2(53, 30), Color("3a2a22"))
	# 피켓
	for k in 3:
		var x := 6 + k * 21 + rng.randi_range(-2, 2)
		_rect(img, x, 20, 9, 6, Color("e8dfc8"))
		_rect(img, x + 2, 22, 5, 1, Color("b3332a"))
		_line(img, Vector2(x + 4, 26), Vector2(x + 4, 33), Color("6b5a44"))
	# 군중 (머리 · 어깨 · 치켜든 주먹)
	for row in 2:
		for i in 12:
			var x := 2 + i * 5 + row * 2 + rng.randi_range(-1, 1)
			var y := 36 + row * 6
			var c := Color("1f1d1b").lerp(Color("3a3632"), rng.randf())
			_disc(img, x, y, 2.2, c)
			_rect(img, x - 3, y + 2, 7, 6, c)
			if rng.randf() < 0.35:
				_line(img, Vector2(x + 2, y), Vector2(x + 3, y - 6), c)
				_disc(img, x + 3, y - 7, 1.2, c)
