#!/usr/bin/env python3
"""게시물 첨부 도트 사진 생성기 (Pillow). 96×72 도트로 그려 images/photos/<종류>_<번호>.png 로 저장합니다.
게임은 이 파일을 정수 2배(192×144)로 또렷하게 확대해 보여 줍니다.

사용법 (godot 폴더에서):  python3 tools/gen_pixel_photos.py [--sheet 시트.png]
"""
import math, os, random, sys
from PIL import Image, ImageDraw

W, H = 96, 72
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "images", "photos")
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def C(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


class Cv:
    def __init__(self, bg=(0, 0, 0)):
        self.im = Image.new("RGB", (W, H), bg)
        self.d = ImageDraw.Draw(self.im)

    def px(self, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.im.putpixel((int(x), int(y)), c)

    def rect(self, x0, y0, x1, y1, c):
        self.d.rectangle([x0, y0, x1, y1], fill=c)

    def poly(self, pts, c):
        self.d.polygon(pts, fill=c)

    def ell(self, x0, y0, x1, y1, c):
        self.d.ellipse([x0, y0, x1, y1], fill=c)

    def line(self, a, b, c, w=1):
        self.d.line([a, b], fill=c, width=w)

    def grad(self, y0, y1, top, bot, x0=0, x1=W - 1, dither=True, steps=7):
        n = max(y1 - y0, 1)
        for y in range(y0, y1 + 1):
            t = (y - y0) / n
            for x in range(x0, x1 + 1):
                tt = t
                if dither:
                    tt = round(t * steps + (BAYER[y % 4][x % 4] / 16.0 - 0.47)) / steps
                self.px(x, y, mix(top, bot, max(0.0, min(1.0, tt))))

    def dither_rect(self, x0, y0, x1, y1, c, amount):
        """amount(0~1) 만큼의 점을 규칙적으로 찍어 반투명 그림자처럼 보이게"""
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if BAYER[y % 4][x % 4] / 16.0 < amount:
                    self.px(x, y, c)

    def glow(self, cx, cy, r, c, strength=0.7):
        for y in range(int(cy - r), int(cy + r) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                d = math.hypot(x - cx, y - cy) / r
                if d < 1:
                    a = (1 - d) * strength
                    if BAYER[y % 4][x % 4] / 16.0 < a and 0 <= x < W and 0 <= y < H:
                        self.px(x, y, mix(self.im.getpixel((x, y)), c, min(1.0, a + 0.25)))

    def finish(self, grain_rng=None, vignette=True):
        # 가장자리만 규칙 디더로 살짝 어둡게 (잡음 없이)
        if vignette:
            for y in range(H):
                for x in range(W):
                    dx = (x - W / 2) / (W / 2)
                    dy = (y - H / 2) / (H / 2)
                    a = max(0.0, (dx * dx + dy * dy) - 0.85) * 0.55
                    if BAYER[y % 4][x % 4] / 16.0 < a:
                        self.px(x, y, shade(self.im.getpixel((x, y)), 0.78))
        return self.im.quantize(28, dither=Image.Dither.NONE).convert("RGB")


def clouds(cv, rng, y0, y1, c, n=6):
    for _ in range(n):
        x = rng.randint(-10, W)
        y = rng.randint(y0, y1)
        for k in range(rng.randint(3, 5)):
            r = rng.randint(4, 8)
            cv.ell(x + k * 6 - r, y - r // 2, x + k * 6 + r, y + r // 2, c)


def windows(cv, x0, y0, x1, y1, rng, lit, off, density=0.35, gx=4, gy=4):
    for y in range(y0 + 2, y1 - 1, gy):
        for x in range(x0 + 2, x1 - 1, gx):
            if rng.random() < density:
                cv.rect(x, y, x + 1, y + 1, lit if rng.random() < 0.8 else shade(lit, 0.7))
            else:
                cv.rect(x, y, x + 1, y + 1, off)


def building(cv, x, w, top, base, col, rng, lit, off, density=0.35, roof=True):
    cv.rect(x, top, x + w - 1, base, col)
    cv.rect(x, top, x, base, shade(col, 1.15))
    cv.rect(x + w - 1, top, x + w - 1, base, shade(col, 0.82))
    if roof:
        cv.rect(x, top, x + w - 1, top, shade(col, 1.25))
        if rng.random() < 0.5:
            ax = x + rng.randint(1, max(1, w - 2))
            cv.line((ax, top - rng.randint(3, 8)), (ax, top), shade(col, 0.9))
    windows(cv, x, top, x + w, base, rng, lit, off, density)


# ------------------------------------------------------------------ 장면
def city(v):
    rng = random.Random(100 + v)
    cv = Cv()
    sky = [(C("8b7b6e"), C("c9a77f")), (C("5f6b78"), C("a79484"))][v % 2]
    cv.grad(0, 46, *sky)
    clouds(cv, rng, 4, 26, mix(sky[0], sky[1], 0.5), 5)
    cv.glow(70, 40, 22, C("f2cf8c"), 0.5)
    for layer, (col, hmin, hmax, wmin, wmax, dens) in enumerate([(C("7a7070"), 22, 38, 7, 12, 0.18), (C("524b4e"), 16, 40, 8, 14, 0.3), (C("302c31"), 10, 36, 9, 16, 0.4)]):
        x = -rng.randint(0, 6)
        while x < W:
            w = rng.randint(wmin, wmax)
            top = 50 - rng.randint(hmin, hmax) - (2 - layer) * 0
            building(cv, x, w, top + layer * 3, 56 + layer * 2, col, rng, C("f0c46a"), shade(col, 0.82), dens)
            x += w + rng.randint(0, 1)
    # 대형 스크린
    sx = rng.randint(14, 56)
    cv.rect(sx, 24, sx + 18, 33, C("1a1d22"))
    cv.rect(sx + 1, 25, sx + 17, 32, C("3b8f86"))
    cv.rect(sx + 3, 27, sx + 9, 28, C("d8efe8"))
    cv.rect(sx + 3, 30, sx + 14, 30, C("a7d8cf"))
    cv.glow(sx + 9, 28, 14, C("5fcfc0"), 0.35)
    # 도로
    cv.rect(0, 57, W, H, C("2b2b2f"))
    cv.rect(0, 57, W, 58, C("4a4a4f"))
    for x in range(2, W, 14):
        cv.rect(x, 66, x + 6, 66, C("a59d86"))
    for x in (12, 50, 86):
        cv.line((x, 44), (x, 57), C("1d1d20"))
        cv.rect(x - 2, 43, x + 2, 44, C("1d1d20"))
        cv.glow(x, 46, 6, C("ffd890"), 0.6)
    return cv.finish()


def factory(v):
    rng = random.Random(200 + v)
    cv = Cv()
    sky = [(C("6c6560"), C("d19a62")), (C("575b63"), C("b9a58a"))][v % 2]
    cv.grad(0, 50, *sky)
    cv.glow(20, 44, 26, C("ffb866"), 0.5)
    smoke = mix(sky[0], C("d8cfc2"), 0.45)
    for sx in (54, 66, 78):
        for k in range(7):
            r = 3 + k // 2
            cv.ell(sx + k * 3 - r + (k % 2), 22 - k * 3 - r, sx + k * 3 + r + (k % 2), 22 - k * 3 + r, mix(smoke, sky[0], k / 9))
    # 뒷 건물
    for x, w, h in ((0, 14, 18), (16, 10, 12), (28, 16, 20)):
        cv.rect(x, 52 - h, x + w, 54, C("63585a"))
    # 본 건물
    cv.rect(6, 36, 90, 58, C("3a3638"))
    for x in range(6, 90, 12):
        cv.poly([(x, 36), (x + 12, 28), (x + 12, 36)], C("3a3638"))
        cv.line((x, 36), (x + 12, 28), C("5a5254"))
    for sx, h in ((56, 36), (68, 30), (80, 38)):
        cv.rect(sx, 52 - h, sx + 5, 44, C("4c4244"))
        cv.rect(sx, 52 - h, sx + 1, 44, C("6d6063"))
        cv.rect(sx - 1, 52 - h, sx + 6, 53 - h, C("201c1d"))
        cv.rect(sx, 53 - h + 3, sx + 5, 53 - h + 4, C("9b3b2b"))
    for x in range(10, 52, 7):
        cv.rect(x, 44, x + 4, 50, C("f2b45a"))
        cv.rect(x, 44, x + 4, 45, C("ffe3a0"))
        cv.rect(x + 2, 44, x + 2, 50, C("a8742f"))
    cv.glow(30, 47, 22, C("ffb050"), 0.35)
    # 울타리와 땅
    cv.rect(0, 58, W, H, C("2a2527"))
    cv.rect(0, 58, W, 59, C("4a4244"))
    for x in range(0, W, 4):
        cv.line((x, 52), (x, 62), C("151314"))
    cv.line((0, 53), (W, 53), C("151314"))
    cv.line((0, 61), (W, 61), C("151314"))
    return cv.finish()


def bus(v):
    rng = random.Random(300 + v)
    cv = Cv()
    sky = [(C("858b8c"), C("c3c0b0")), (C("4b5560"), C("808a8f"))][v % 2]
    cv.grad(0, 44, *sky)
    x = 0
    while x < W:
        w = rng.randint(10, 18)
        top = rng.randint(14, 32)
        building(cv, x, w, top, 50, mix(C("6a6e70"), sky[1], 0.4), rng, C("e3c078"), C("55595c"), 0.2)
        x += w
    cv.rect(0, 50, W, H, C("494a4b"))
    cv.rect(0, 50, W, 51, C("77786f"))
    cv.rect(0, 62, W, 63, C("c9ba70"))
    # 정류장 표지
    cv.rect(8, 28, 9, 56, C("303234"))
    cv.rect(3, 22, 14, 30, C("b53a32"))
    cv.rect(4, 23, 13, 24, C("efe6d0"))
    cv.rect(5, 26, 12, 26, C("efe6d0"))
    # 버스
    bx0, bx1, by0, by1 = 22, 90, 30, 58
    body = C("d6a935") if v % 2 == 0 else C("c89530")
    cv.rect(bx0, by0, bx1, by1, body)
    cv.rect(bx0, by0, bx1, by0 + 1, shade(body, 1.2))
    cv.rect(bx0, by1 - 7, bx1, by1, shade(body, 0.78))
    cv.rect(bx0, by1 - 9, bx1, by1 - 8, C("55400f"))
    for i in range(7):
        wx = bx0 + 4 + i * 9
        if wx + 7 > bx1:
            break
        cv.rect(wx, 34, wx + 7, 44, C("2c3a44"))
        cv.rect(wx, 34, wx + 7, 36, C("4e6574"))
        if rng.random() < 0.75:
            hx = wx + rng.randint(2, 5)
            cv.ell(hx - 1, 38, hx + 1, 40, C("0f1316"))
            cv.rect(hx - 2, 41, hx + 2, 44, C("0f1316"))
    cv.rect(bx1 - 9, 34, bx1 - 1, 52, C("2c3a44"))   # 앞문 쪽 큰 창
    cv.rect(bx1 - 9, 34, bx1 - 1, 36, C("4e6574"))
    cv.rect(bx0 + 2, by0 + 1, bx0 + 14, by0 + 3, C("191919"))
    cv.rect(bx0 + 3, by0 + 2, bx0 + 7, by0 + 2, C("f2a43a"))
    for wx in (bx0 + 12, bx1 - 18):
        cv.ell(wx - 6, 52, wx + 6, 64, C("131313"))
        cv.ell(wx - 3, 55, wx + 3, 61, C("807f78"))
        cv.ell(wx - 1, 57, wx + 1, 59, C("3d3c38"))
    cv.rect(bx1 - 1, 52, bx1 + 1, 54, C("f6e7a1"))
    cv.dither_rect(0, 64, W, H, C("1f2022"), 0.5)
    if v % 2:
        for _ in range(70):
            x0 = rng.randint(0, W); y0 = rng.randint(0, H)
            cv.line((x0, y0), (x0 - 1, y0 + 3), C("aab6bf"))
    return cv.finish()


def flower(v):
    rng = random.Random(400 + v)
    cv = Cv()
    cv.rect(0, 0, W, H, C("8a8070"))
    # 창
    cv.rect(10, 4, 60, 48, C("3b3f44"))
    sky = (C("9ba0a0"), C("d0c6a8")) if v % 2 == 0 else (C("6d7684"), C("b0a898"))
    cv.grad(6, 46, *sky, x0=12, x1=58)
    x = 12
    while x < 58:
        w = rng.randint(6, 12)
        top = rng.randint(24, 36)
        cv.rect(x, top, min(x + w, 58), 46, mix(C("56585c"), sky[1], 0.2))
        windows(cv, x, top, min(x + w, 58), 46, rng, C("f0d080"), C("484a4e"), 0.25, 3, 4)
        x += w + 1
    cv.rect(34, 4, 36, 48, C("3b3f44"))
    cv.rect(10, 24, 60, 25, C("3b3f44"))
    cv.rect(8, 48, 62, 51, C("b6ab94"))
    cv.rect(8, 51, 62, 52, C("7a705f"))
    # 커튼
    for i in range(6):
        cv.rect(62 + i * 5, 0, 64 + i * 5, 48, C("6f6258") if i % 2 == 0 else C("5c5148"))
    cv.rect(0, 52, W, H, C("5a4a3c"))
    cv.rect(0, 52, W, 53, C("77634f"))
    for x in range(0, W, 16):
        cv.rect(x, 53, x, H, C("4a3c30"))
    # 유리병 + 꽃
    jx = 30 + (v % 2) * 10
    cv.poly([(jx - 5, 44), (jx + 5, 44), (jx + 4, 51), (jx - 4, 51)], C("9fc2c0"))
    cv.rect(jx - 4, 47, jx + 4, 51, C("6aa09c"))
    cv.rect(jx - 3, 44, jx - 3, 51, C("e6f3ee"))
    cv.rect(jx + 5, 51, jx + 12, 52, C("4a4036"))   # 그림자
    cv.line((jx, 44), (jx + 1, 30), C("4f7d3b"), 1)
    cv.line((jx + 1, 40), (jx + 6, 36), C("4f7d3b"))
    cv.ell(jx + 3, 34, jx + 8, 37, C("5f9447"))
    pet = C("d9677a") if v % 2 == 0 else C("e3b34a")
    for dx, dy in ((0, -1), (2, 0), (-2, 0), (0, 2), (-1, 1), (1, 1), (-1, -1), (1, -1)):
        cv.ell(jx + 1 + dx * 2 - 1, 27 + dy * 2 - 1, jx + 1 + dx * 2 + 1, 27 + dy * 2 + 1, pet)
    cv.ell(jx, 26, jx + 2, 28, C("5a3a22"))
    cv.px(jx + 6, 33, pet)
    cv.px(jx + 6, 34, shade(pet, 0.7))
    return cv.finish()


def drawing(v):
    rng = random.Random(500 + v)
    cv = Cv(C("6a5845"))
    cv.rect(0, 0, W, H, C("7a6650"))
    for y in range(0, H, 6):
        cv.rect(0, y, W, y, C("6f5c48"))
    # 종이
    cv.rect(6, 4, 90, 68, C("eee8d4"))
    cv.rect(6, 4, 7, 68, C("d6cfb8"))
    cv.rect(8, 69, 92, 70, C("4a3d30"))
    for y in range(14, 66, 6):
        cv.rect(10, y, 88, y, C("c9d3dc"))
    cv.rect(16, 4, 16, 68, C("e0a8a8"))
    # 크레용
    def wob(x0, y0, x1, y1, col, w=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        for i in range(n + 1):
            t = i / n
            x = x0 + (x1 - x0) * t + rng.choice((0, 0, 0, 1, -1)) * 0.6
            y = y0 + (y1 - y0) * t + rng.choice((0, 0, 0, 1, -1)) * 0.6
            cv.px(int(x), int(y), col)
            if w > 1:
                cv.px(int(x) + 1, int(y), col)
    # 해
    cv.ell(66, 8, 80, 22, C("f2c53a"))
    for a in range(0, 360, 45):
        wob(73 + 9 * math.cos(math.radians(a)), 15 + 9 * math.sin(math.radians(a)), 73 + 13 * math.cos(math.radians(a)), 15 + 13 * math.sin(math.radians(a)), C("f2c53a"))
    # 풀밭
    cv.rect(10, 58, 88, 63, C("6fbf5a"))
    for x in range(10, 88, 3):
        wob(x, 58, x + rng.choice((-1, 0, 1)), 55 - rng.randint(0, 2), C("4f9f40"))
    # 집
    cv.rect(24, 36, 50, 58, C("d9534a") if v % 2 == 0 else C("4a8fd0"))
    cv.poly([(21, 36), (37, 22), (53, 36)], C("2f7a3a"))
    cv.rect(31, 44, 38, 51, C("f6df5a"))
    cv.line((34, 44), (34, 51), C("a58d2a"))
    cv.line((31, 47), (38, 47), C("a58d2a"))
    cv.rect(41, 46, 47, 58, C("8a5a34"))
    cv.px(42, 52, C("f6df5a"))
    # 막대 사람 (둘은 작고, 하나는 화면 앞에 앉은 큰 사람)
    for sx, hgt in ((58, 7), (66, 7)):
        cv.ell(sx - 2, 40, sx + 1, 43, C("202020"))
        wob(sx, 43, sx, 51, C("202020"))
        wob(sx - 3, 46, sx + 3, 46, C("202020"))
        wob(sx, 51, sx - 2, 57, C("202020"))
        wob(sx, 51, sx + 2, 57, C("202020"))
    # 화면 앞에 앉은 큰 사람
    cv.rect(72, 34, 86, 50, C("3a4a5a"))
    cv.rect(73, 35, 85, 49, C("8aa8bc"))
    cv.ell(78, 52, 82, 56, C("202020"))
    wob(80, 56, 80, 62, C("202020"))
    # 낙서 / 지우개 자국
    for _ in range(14):
        x0 = rng.randint(12, 86); y0 = rng.randint(10, 64)
        cv.px(x0, y0, C("d9d2bc"))
    return cv.finish(vignette=False)


def meal(v):
    rng = random.Random(600 + v)
    cv = Cv(C("6b7266"))
    for y in range(H):
        for x in range(W):
            if (x // 3 + y // 3) % 7 == 0:
                cv.px(x, y, C("626a5e"))
    cv.rect(0, 0, W, 3, C("3c423a"))
    # 식판
    cv.rect(6, 6, 90, 66, C("9aa09a"))
    cv.rect(6, 6, 90, 7, C("c4cac2"))
    cv.rect(6, 65, 90, 66, C("6a706a"))
    cv.rect(8, 8, 88, 64, C("7d837d"))
    cv.rect(46, 8, 47, 64, C("a4aaa4"))
    cv.rect(8, 36, 46, 37, C("a4aaa4"))
    # 수프 그릇
    cv.ell(12, 12, 40, 34, C("b8bdb6"))
    cv.ell(14, 14, 38, 32, C("8a8f89"))
    soup = C("a77c46") if v % 2 == 0 else C("7a9a56")
    cv.ell(16, 16, 36, 30, soup)
    cv.ell(18, 17, 30, 22, shade(soup, 1.15))
    for _ in range(9):
        x = rng.randint(19, 33); y = rng.randint(19, 28)
        cv.rect(x, y, x + 1, y + 1, rng.choice((C("d8c58a"), C("5e7a44"), C("e3dcc4"))))
    # 빵
    cv.rect(12, 41, 38, 58, C("c9944d"))
    cv.rect(12, 41, 38, 43, C("e2b672"))
    cv.rect(12, 56, 38, 58, C("9a6a32"))
    for x in range(15, 37, 5):
        cv.rect(x, 46, x + 1, 47, C("a87a3c"))
        cv.rect(x + 2, 51, x + 3, 52, C("a87a3c"))
    # 밥 / 죽
    cv.ell(52, 12, 82, 34, C("b8bdb6"))
    cv.ell(54, 14, 80, 32, C("e3e0d0"))
    cv.ell(56, 15, 72, 24, C("f4f1e4"))
    # 컵과 숟가락
    cv.ell(54, 42, 70, 58, C("5b6a74"))
    cv.ell(56, 44, 68, 56, C("2f3b44"))
    cv.rect(58, 46, 62, 48, C("55677a"))
    cv.rect(74, 40, 77, 44, C("c9ccc6"))
    cv.line((75, 44), (75, 62), C("c9ccc6"), 2)
    cv.rect(74, 56, 77, 62, C("e3e6df"))
    cv.dither_rect(6, 60, 90, 64, C("3c423a"), 0.2)
    return cv.finish()


def bag(v):
    rng = random.Random(700 + v)
    cv = Cv()
    cv.grad(0, 46, C("8f9a96"), C("b4b8ab"))
    for x in range(0, W, 12):
        cv.rect(x, 0, x, 46, C("7d8884"))
    for y in range(8, 46, 10):
        cv.rect(0, y, W, y, C("7d8884"))
    cv.rect(0, 40, W, 46, C("5b6360"))     # 걸레받이
    cv.rect(0, 47, W, H, C("5e594f"))
    for x in range(0, W, 12):
        cv.rect(x, 47, x, H, C("4d493f"))
    # 벤치
    cv.rect(0, 45, W, 49, C("8a6a46"))
    cv.rect(0, 45, W, 45, C("b08a5c"))
    cv.rect(0, 49, W, 50, C("5a4228"))
    for x in (10, 80):
        cv.rect(x, 50, x + 3, 66, C("3a3a3e"))
    cv.dither_rect(0, 51, W, 55, C("3a352c"), 0.3)
    # 가방
    col = C("4a6b4a") if v % 2 == 0 else C("6b5a3c")
    bx = 32
    cv.rect(bx, 26, bx + 34, 45, col)
    cv.rect(bx, 26, bx + 34, 28, shade(col, 1.25))
    cv.rect(bx, 42, bx + 34, 45, shade(col, 0.7))
    cv.rect(bx + 32, 28, bx + 34, 45, shade(col, 0.8))
    cv.rect(bx + 2, 32, bx + 32, 40, shade(col, 0.88))
    cv.rect(bx + 2, 32, bx + 32, 32, shade(col, 1.12))
    cv.rect(bx + 14, 29, bx + 20, 35, C("b5a05a"))
    cv.rect(bx + 15, 30, bx + 19, 34, C("8a7838"))
    cv.px(bx + 17, 32, C("e2cd7e"))
    # 끈
    for i in range(0, 26):
        t = i / 25
        y = 26 - int(14 * math.sin(math.pi * t))
        cv.rect(bx + 6 + i, y - 1, bx + 6 + i, y + 1, shade(col, 0.75))
    # 이름표 대신 꿰맨 자국
    for x in range(bx + 3, bx + 31, 3):
        cv.px(x, 37, C("d8cfa8"))
    cv.rect(bx + 24, 36, bx + 28, 41, shade(col, 1.1))
    return cv.finish()


def uniform(v):
    rng = random.Random(800 + v)
    cv = Cv()
    cv.rect(0, 0, W, H, C("5c6a68"))
    for x in range(0, W, 20):
        cv.rect(x, 0, x, H, C("4a5755"))
        cv.rect(x + 1, 0, x + 1, H, C("6d7b79"))
    cv.dither_rect(0, 0, W, 10, C("3c4745"), 0.35)
    # 옷걸이
    cv.rect(47, 6, 48, 12, C("303030"))
    cv.line((48, 12), (30, 20), C("303030"))
    cv.line((48, 12), (66, 20), C("303030"))
    col = C("56633f") if v % 2 == 0 else C("3f5a6b")
    # 몸통
    cv.rect(33, 22, 63, 66, col)
    cv.rect(33, 22, 63, 24, shade(col, 1.2))
    # 소매
    cv.poly([(33, 22), (24, 28), (19, 58), (27, 59), (33, 40)], shade(col, 0.88))
    cv.poly([(63, 22), (72, 28), (77, 58), (69, 59), (63, 40)], shade(col, 0.78))
    cv.rect(19, 55, 27, 59, shade(col, 0.65))
    cv.rect(69, 55, 77, 59, shade(col, 0.55))
    # 칼라
    cv.poly([(40, 21), (48, 33), (56, 21)], shade(col, 0.6))
    cv.poly([(33, 22), (44, 22), (48, 32), (42, 36)], shade(col, 1.12))
    cv.poly([(63, 22), (52, 22), (48, 32), (54, 36)], shade(col, 1.0))
    # 단추 줄
    cv.line((48, 33), (48, 66), shade(col, 0.7))
    for y in range(40, 66, 7):
        cv.ell(46, y, 49, y + 3, C("d8c47a"))
        cv.px(46, y, C("fff2b0"))
    # 주머니와 이름표
    cv.rect(37, 44, 45, 52, shade(col, 0.82))
    cv.rect(37, 44, 45, 44, shade(col, 1.2))
    cv.rect(52, 40, 60, 44, C("e8e2c8"))
    cv.rect(53, 42, 59, 42, C("55524a"))
    cv.rect(53, 43, 57, 43, C("55524a"))
    cv.rect(37, 41, 38, 41, C("c8a032"))
    # 주름
    for _ in range(14):
        x = rng.randint(35, 61); y = rng.randint(46, 64)
        cv.rect(x, y, x + rng.randint(2, 5), y, shade(col, 0.82))
    cv.dither_rect(60, 24, 63, 66, C("20281f"), 0.35)
    return cv.finish()


def glove(v):
    """면장갑(손바닥 쪽): 손가락 · 손바닥 · 리브 손목이 거의 1 : 1 : 0.6 비율"""
    rng = random.Random(900 + v)
    cv = Cv()
    cv.rect(0, 0, W, 48, C("5d544e"))
    cv.dither_rect(0, 0, W, 48, C("4a423d"), 0.2)
    for y in range(4, 46, 5):
        for x in range(3, W, 5):
            cv.px(x, y, C("3a332f"))
    cv.line((9, 6), (9, 28), C("9aa0a6"), 2)
    cv.rect(7, 26, 11, 34, C("9a4a2c"))
    cv.rect(7, 26, 11, 27, C("c4683c"))
    cv.line((82, 8), (90, 20), C("a8adb2"), 2)
    cv.ell(78, 3, 86, 11, C("b8bdc2"))
    cv.ell(80, 5, 84, 9, C("5d544e"))
    cv.dither_rect(0, 38, W, 48, C("3a332f"), 0.35)
    cv.rect(0, 48, W, H, C("84654a"))
    cv.rect(0, 48, W, 49, C("b8946a"))
    for y in range(53, H, 7):
        cv.rect(0, y, W, y, C("6a4f38"))
    for x in range(8, W, 23):
        cv.rect(x, 49, x, H, C("725640"))
    cv.dither_rect(0, 50, W, 54, C("4b3926"), 0.3)

    # 실루엣 마스크
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    def finger(x0, x1, top):
        r = (x1 - x0) / 2
        d.rectangle([x0, top + r, x1, 38], fill=255)
        d.ellipse([x0, top, x1, top + 2 * r], fill=255)
    finger(32, 38, 12)      # 검지
    finger(40, 46, 5)       # 중지 (가장 길다)
    finger(48, 54, 9)       # 약지
    finger(56, 62, 18)      # 소지 (짧고 바깥으로)
    d.polygon([(32, 34), (62, 34), (62, 42), (60, 50), (58, 56), (36, 56), (33, 50), (31, 42)], fill=255)
    # 엄지: 바깥으로 벌어진 가늘고 긴 캡슐 (끝마디 + 아랫마디)
    d.line([(34, 52), (26, 43)], fill=255, width=11)
    d.line([(26, 43), (19, 33)], fill=255, width=9)
    d.ellipse([14, 27, 24, 37], fill=255)
    d.polygon([(30, 42), (36, 42), (37, 56), (31, 56), (28, 50)], fill=255)
    d.polygon([(35, 54), (59, 54), (60, 67), (34, 67)], fill=255)   # 손목 리브

    cream = C("e8e0c8") if v % 2 == 0 else C("d6d8dc")
    # 그림자
    for y in range(H):
        for x in range(W):
            if m.getpixel((x, y)) and x + 4 < W and y + 3 < H and not m.getpixel((x + 4, y + 3)) and BAYER[(y + 3) % 4][(x + 4) % 4] / 16.0 < 0.6:
                if cv.im.getpixel((x + 4, y + 3))[0] > 40:
                    cv.px(x + 4, y + 3, shade(cv.im.getpixel((x + 4, y + 3)), 0.55))
    # 면 뜨개 질감 + 입체감
    for y in range(H):
        for x in range(W):
            if not m.getpixel((x, y)):
                continue
            col = cream
            # 뜨개 코: 마름모 무늬로 살짝 어둡게
            if (x + (y // 2) * 1) % 3 == 0 and y % 2 == 0:
                col = shade(cream, 0.93)
            if y > 54:       # 리브 (세로 골)
                col = shade(cream, 0.82) if x % 3 == 0 else (cream if x % 3 == 1 else shade(cream, 0.93))
            # 왼쪽 밝게, 오른쪽 어둡게
            left = x == 0 or not m.getpixel((x - 1, y))
            right = x == W - 1 or not m.getpixel((x + 1, y))
            top = y == 0 or not m.getpixel((x, y - 1))
            bot = y == H - 1 or not m.getpixel((x, y + 1))
            if left or top:
                col = shade(cream, 1.08) if not (left and top) else shade(cream, 0.7)
            if right or bot:
                col = shade(cream, 0.68)
            cv.px(x, y, col)
    # 손가락 사이 갈라진 선
    for x in (38.5, 46.5, 54.5):
        xi = int(x)
        for y in range(10, 38):
            if m.getpixel((xi, y)) and m.getpixel((xi + 1, y)):
                cv.px(xi, y, shade(cream, 0.72))
                cv.px(xi + 1, y, shade(cream, 0.8))
    # 엄지 아래 접히는 선, 손바닥 주름
    for i in range(5):
        cv.px(31 + i // 2, 43 + i, shade(cream, 0.9))
    cv.px(19, 39, shade(cream, 0.8)); cv.px(20, 38, shade(cream, 0.8)); cv.px(21, 38, shade(cream, 0.8)); cv.px(22, 37, shade(cream, 0.8))
    cv.rect(42, 48, 52, 48, shade(cream, 0.88))
    # 손목 가장자리의 남색 마감 (올이 풀린 듯 들쭉날쭉)
    for x in range(33, 62):
        y = 66 + (1 if rng.random() < 0.35 else 0)
        if x <= 60 and m.getpixel((min(x, W - 1), 66)):
            cv.px(x, y, C("2a3a6a"))
            cv.px(x, y - 1, C("34468a") if x % 2 else C("2a3a6a"))
    # 때 묻은 자국
    for _ in range(9):
        x = rng.randint(32, 60); y = rng.randint(14, 54)
        if m.getpixel((x, y)):
            cv.px(x, y, mix(cream, C("7a6a4a"), 0.5))
            cv.px(x + 1, y, mix(cream, C("7a6a4a"), 0.35))
    return cv.finish()


def bread(v):
    rng = random.Random(1000 + v)
    cv = Cv(C("5e4e3e"))
    cv.rect(0, 0, W, H, C("6d5a46"))
    for y in range(0, H, 8):
        cv.rect(0, y, W, y, C("5f4e3c"))
    # 포장지
    cv.poly([(8, 12), (88, 8), (92, 64), (12, 68)], C("d8cfb4"))
    cv.poly([(8, 12), (88, 8), (88, 10), (8, 14)], C("efe8d0"))
    cv.line((14, 20), (80, 17), C("bfb596"))
    # 빵 덩어리
    loaf = [(20, 54), (22, 36), (32, 26), (60, 26), (72, 36), (76, 54)]
    cv.poly(loaf, C("b27a3c"))
    cv.poly([(22, 38), (32, 28), (60, 28), (70, 38)], C("cf9a52"))
    cv.rect(21, 50, 76, 56, C("8a5a28"))
    cv.dither_rect(21, 50, 76, 56, C("6a4018"), 0.4)
    for x in (34, 46, 58):
        cv.line((x, 29), (x + 4, 38), C("8a5a28"), 2)
        cv.line((x + 1, 29), (x + 4, 36), C("e8b872"))
    # 잘린 조각
    cv.poly([(56, 44), (86, 42), (88, 62), (58, 64)], C("a8703a"))
    cv.poly([(58, 46), (84, 44), (85, 60), (60, 62)], C("e8cf94"))
    for _ in range(26):
        x = rng.randint(60, 82); y = rng.randint(47, 59)
        cv.px(x, y, C("c8a868"))
    # 칼, 부스러기
    cv.line((14, 66), (44, 60), C("a9adb0"), 2)
    cv.rect(8, 64, 16, 68, C("3a2a1c"))
    for _ in range(16):
        cv.px(rng.randint(10, 88), rng.randint(56, 68), C("c18f4a"))
    cv.dither_rect(20, 56, 78, 60, C("40301f"), 0.3)
    return cv.finish()


def umbrella(v):
    rng = random.Random(1100 + v)
    cv = Cv()
    cv.grad(0, 44, C("2f3a4c"), C("56627a"))
    # 먼 건물 + 네온 불빛
    x = 0
    while x < W:
        w = rng.randint(8, 16)
        top = rng.randint(10, 30)
        building(cv, x, w, top, 46, C("232a38"), rng, C("e6c068"), C("1d2330"), 0.25)
        x += w
    for nx, ncol in ((20, C("e0507a")), (62, C("4fd0c8")), (84, C("f0b040"))):
        cv.glow(nx, 22, 12, ncol, 0.55)
        cv.rect(nx - 3, 20, nx + 3, 23, ncol)
    cv.rect(0, 46, W, H, C("23262e"))
    cv.grad(46, 71, C("39404e"), C("1c1f26"))
    # 젖은 바닥의 반사
    for nx, ncol in ((20, C("e0507a")), (62, C("4fd0c8")), (84, C("f0b040"))):
        for y in range(48, 70, 2):
            w = int(3 + (y - 48) * 0.1)
            cv.rect(nx - w, y, nx + w, y, mix(C("2c313c"), ncol, 0.5 - (y - 48) / 60))
    # 우산
    ux = 48
    cv.line((ux, 28), (ux, 56), C("a58a5a"), 2)
    cv.arc = None
    cv.ell(ux - 3, 55, ux + 1, 59, C("a58a5a"))
    cv.rect(ux - 3, 55, ux, 56, C("a58a5a"))
    cv.poly([(ux - 30, 36), (ux - 24, 26), (ux - 12, 19), (ux, 17), (ux + 12, 19), (ux + 24, 26), (ux + 30, 36)], C("1c1c22"))
    for i, off in enumerate((-30, -18, -6, 6, 18, 30)):
        cv.line((ux + off // 3 * 1, 17 + abs(off) // 6), (ux + off, 36), C("2e2e38"))
    cv.rect(ux - 30, 36, ux + 30, 37, C("101014"))
    for sx in range(ux - 28, ux + 30, 8):
        cv.ell(sx - 2, 36, sx + 4, 40, C("1c1c22"))
    cv.rect(ux - 4, 16, ux + 4, 18, C("2e2e38"))
    cv.line((ux - 28, 28), (ux - 20, 21), C("484a58"))
    # 비
    for _ in range(110):
        x0 = rng.randint(0, W); y0 = rng.randint(0, H - 4)
        c = C("9fb0c4") if rng.random() < 0.6 else C("6d7c92")
        cv.line((x0, y0), (x0 - 1, y0 + 4), c)
    for _ in range(7):
        px_ = rng.randint(4, W - 6); py_ = rng.randint(58, 68)
        cv.line((px_ - 3, py_), (px_ + 3, py_), C("7d8aa0"))
    return cv.finish()


def flyer(v):
    rng = random.Random(1200 + v)
    cv = Cv(C("6a3c32"))
    bw, bh = 12, 5
    for r in range(0, H // bh + 1):
        off = (bw // 2) if r % 2 else 0
        for c_ in range(-1, W // bw + 2):
            x = c_ * bw - off
            col = mix(C("7a443a"), C("8e5446"), rng.random())
            cv.rect(x + 1, r * bh + 1, x + bw - 1, r * bh + bh - 1, col)
            cv.rect(x + 1, r * bh + 1, x + bw - 1, r * bh + 1, shade(col, 1.15))
    cv.dither_rect(0, 0, W, H, C("3a1e18"), 0.18)
    # 전단지
    cv.rect(24, 6, 74, 66, C("e6dfc8"))
    cv.rect(24, 6, 74, 7, C("f7f2df"))
    cv.rect(73, 6, 74, 66, C("c9c1a6"))
    cv.dither_rect(75, 9, 78, 68, C("2a1812"), 0.5)
    cv.dither_rect(26, 67, 78, 70, C("2a1812"), 0.5)
    head = C("a8322a") if v % 2 == 0 else C("2f4f8a")
    cv.rect(28, 10, 70, 22, head)
    cv.rect(30, 12, 52, 14, C("f2e8d0"))
    cv.rect(30, 17, 44, 19, C("f2e8d0"))
    cv.ell(58, 11, 68, 21, C("f2e8d0"))
    cv.ell(60, 13, 66, 19, head)
    for y in range(28, 62, 4):
        w = rng.randint(30, 40)
        cv.rect(30, y, 30 + w, y + 1, C("3a3a3a") if y < 52 else C("7a7a7a"))
    cv.rect(30, 56, 52, 62, C("c8c0a0"))
    # 테이프와 찢긴 모서리
    cv.rect(44, 3, 56, 9, C("e8dca0"))
    cv.dither_rect(44, 3, 56, 9, C("c8bc80"), 0.4)
    cv.poly([(24, 60), (32, 66), (24, 66)], C("6a3c32"))
    for _ in range(6):
        x = rng.randint(2, 20); y = rng.randint(4, 66)
        cv.rect(x, y, x + 6, y, C("4a2a22"))
    return cv.finish()


def books(v):
    rng = random.Random(1300 + v)
    cv = Cv(C("3a2c26"))
    cv.rect(0, 0, W, H, C("3a2c26"))
    cv.dither_rect(0, 0, W, H, C("2a1e1a"), 0.25)
    pal = [C("6a2a2c"), C("3a4f7a"), C("4a6a3a"), C("8a6a2c"), C("5a3a6a"), C("7a4a2a"), C("2f5f5a"), C("a8a08a")]
    for row, (y0, y1) in enumerate(((6, 33), (39, 66))):
        cv.rect(0, y1 + 1, W, y1 + 4, C("6a4a2c"))
        cv.rect(0, y1 + 1, W, y1 + 1, C("8a6a3c"))
        x = 3
        while x < W - 6:
            w = rng.randint(4, 8)
            h = rng.randint(16, y1 - y0)
            if rng.random() < 0.08:
                x += rng.randint(5, 9)     # 빠진 자리
                continue
            col = rng.choice(pal)
            top = y1 - h
            lean = rng.random() < 0.07
            if lean:
                cv.poly([(x, y1), (x + w, y1), (x + w + 5, top + 2), (x + 5, top + 2)], col)
                x += w + 5
                continue
            cv.rect(x, top, x + w - 1, y1, col)
            cv.rect(x, top, x, y1, shade(col, 1.25))
            cv.rect(x + w - 1, top, x + w - 1, y1, shade(col, 0.7))
            cv.rect(x + 1, top + 3, x + w - 2, top + 4, C("d8c27a"))
            cv.rect(x + 1, y1 - 5, x + w - 2, y1 - 4, C("d8c27a"))
            if rng.random() < 0.4:
                cv.rect(x + 1, top + 9, x + w - 2, top + 11, shade(col, 0.8))
            x += w
        # 눕혀 놓은 책
        if row == 0:
            cv.rect(66, y1 - 4, 90, y1, C("7a5a3a"))
    cv.rect(0, 5, 1, H, C("261a16"))
    cv.rect(W - 2, 5, W, H, C("261a16"))
    cv.glow(80, 10, 26, C("f2cf8c"), 0.45) if v % 2 == 0 else cv.glow(14, 10, 26, C("f2cf8c"), 0.45)
    return cv.finish()


def garden(v):
    rng = random.Random(1400 + v)
    cv = Cv()
    sky = (C("8f9c98"), C("d2d0bc")) if v % 2 == 0 else (C("6f7a82"), C("b8b6a4"))
    cv.grad(0, 36, *sky)
    clouds(cv, rng, 4, 22, mix(sky[0], sky[1], 0.55), 4)
    x = 0
    while x < W:
        w = rng.randint(8, 16)
        top = rng.randint(18, 32)
        building(cv, x, w, top, 40, mix(C("6a6e6c"), sky[1], 0.35), rng, C("e0c880"), C("545856"), 0.15)
        x += w
    # 옥상 난간과 철망
    cv.rect(0, 38, W, 41, C("77756c"))
    cv.rect(0, 38, W, 38, C("a5a396"))
    for x in range(0, W, 3):
        cv.line((x, 24), (x, 38), C("464844"))
    for y in range(24, 38, 4):
        cv.line((0, y), (W, y), C("5a5c58"))
    # 흙 밭
    cv.rect(0, 41, W, H, C("5a4634"))
    for row in range(3):
        y = 46 + row * 9
        cv.rect(0, y + 4, W, y + 7, C("46342a"))
        cv.rect(0, y + 4, W, y + 4, C("6a5642"))
        x = 4 + (row % 2) * 6
        while x < W - 4:
            r = 4 + row
            leaf = C("5f9447") if rng.random() < 0.85 else C("8aa83c")
            cv.ell(x - r, y - r + 3, x + r, y + r, shade(leaf, 0.78))
            cv.ell(x - r + 1, y - r + 2, x + r - 2, y + r - 2, leaf)
            cv.ell(x - 1, y - 2, x + 1, y, shade(leaf, 1.35))
            cv.line((x - r + 2, y), (x + r - 3, y + 1), shade(leaf, 0.8))
            x += 12 + rng.randint(-1, 2)
    cv.dither_rect(0, 41, W, 44, C("2f241b"), 0.4)
    # 물뿌리개
    cv.rect(80, 60, 90, 68, C("7d8b94"))
    cv.rect(80, 60, 90, 61, C("aab6bd"))
    cv.line((90, 62), (96, 56), C("7d8b94"), 2)
    return cv.finish()


def concert(v):
    rng = random.Random(1500 + v)
    cv = Cv(C("14141c"))
    cv.grad(0, 46, C("1c1a26"), C("3b2f3a"))
    # 무대
    cv.rect(0, 40, W, 50, C("4a3a30"))
    cv.rect(0, 40, W, 41, C("7a6048"))
    cv.rect(0, 50, W, 51, C("231a14"))
    # 현수막
    cv.rect(18, 6, 78, 16, C("8a2a2a") if v % 2 == 0 else C("2a4a8a"))
    cv.rect(18, 6, 78, 7, C("b04a4a"))
    cv.rect(24, 10, 50, 11, C("eee0b8"))
    cv.rect(24, 13, 40, 13, C("eee0b8"))
    cv.ell(60, 8, 70, 15, C("eee0b8"))
    # 조명 기둥
    for lx, tilt in ((14, 12), (48, 0), (82, -12)):
        cv.rect(lx - 2, 0, lx + 2, 4, C("303040"))
        pts = [(lx - 1, 4), (lx + 1, 4), (lx + tilt + 20, 46), (lx + tilt - 20, 46)]
        cone = Image.new("RGB", (W, H), (0, 0, 0))
        d = ImageDraw.Draw(cone)
        d.polygon(pts, fill=(255, 235, 170))
        for y in range(H):
            for x in range(W):
                if cone.getpixel((x, y))[0] > 0 and BAYER[y % 4][x % 4] / 16.0 < 0.16 - (y / H) * 0.08:
                    cv.px(x, y, mix(cv.im.getpixel((x, y)), C("ffe9b0"), 0.5))
        cv.ell(lx - 3, 3, lx + 3, 7, C("ffe9b0"))
    # 연주자 실루엣
    for mx, kind in ((26, 0), (46, 1), (66, 2)):
        cv.ell(mx - 3, 28, mx + 3, 34, C("0e0e12"))
        cv.rect(mx - 4, 34, mx + 4, 46, C("0e0e12"))
        if kind == 0:
            cv.line((mx + 4, 38), (mx + 14, 30), C("0e0e12"), 2)
        elif kind == 1:
            cv.rect(mx - 8, 40, mx + 8, 46, C("0e0e12"))
        else:
            cv.ell(mx + 3, 36, mx + 12, 46, C("0e0e12"))
    # 관객 머리
    for row, (y0, dark) in enumerate(((52, 0.55), (58, 0.4), (64, 0.28))):
        x = -3
        while x < W + 3:
            r = 4 + row
            cv.ell(x - r + 1, y0 - r, x + r - 1, y0 + r, shade(C("2a2630"), dark * 2.6))
            cv.rect(x - r, y0 + r - 2, x + r, y0 + r + 9, shade(C("2a2630"), dark * 2.6))
            x += rng.randint(7, 10)
    return cv.finish()


def rally(v):
    rng = random.Random(1600 + v)
    cv = Cv()
    sky = (C("6e7078"), C("b09a86")) if v % 2 == 0 else (C("4a4a54"), C("8f7e70"))
    cv.grad(0, 40, *sky)
    x = 0
    while x < W:
        w = rng.randint(10, 18)
        top = rng.randint(10, 26)
        building(cv, x, w, top, 46, C("45444c"), rng, C("d8b668"), C("39383f"), 0.2)
        x += w
    # 큰 연단 현수막
    cv.rect(16, 24, 80, 36, C("a42c2a"))
    cv.rect(16, 24, 80, 25, C("cc4a44"))
    cv.rect(16, 35, 80, 36, C("6a1a1a"))
    cv.rect(24, 28, 56, 29, C("f0e4c4"))
    cv.rect(24, 32, 42, 32, C("f0e4c4"))
    cv.ell(62, 27, 74, 34, C("f0e4c4"))
    cv.ell(65, 29, 71, 32, C("a42c2a"))
    cv.rect(14, 24, 16, 52, C("2a2a30"))
    cv.rect(80, 24, 82, 52, C("2a2a30"))
    # 광장
    cv.rect(0, 46, W, H, C("4a4846"))
    cv.grad(46, 71, C("5a5753"), C("2a2927"))
    # 깃발
    for fx in (6, 88):
        cv.rect(fx, 20, fx, 50, C("202020"))
        cv.poly([(fx, 20), (fx + 8, 22), (fx, 28)], C("a42c2a"))
    # 군중 (뒤→앞)
    for row, (y0, f) in enumerate(((50, 0.55), (56, 0.4), (63, 0.28))):
        x = -2
        while x < W + 2:
            r = 3 + row
            col = shade(rng.choice((C("5a4e48"), C("3c4650"), C("504048"), C("46503c"))), f * 3.4)
            cv.ell(x - r + 1, y0 - r, x + r - 1, y0 + r - 1, col)
            cv.rect(x - r, y0 + r - 2, x + r, y0 + r + 10, col)
            if rng.random() < 0.28:     # 빈 팻말
                h = rng.randint(10, 16)
                cv.rect(x + r, y0 - h, x + r, y0 + 2, C("2a2018"))
                cv.rect(x + r - 5, y0 - h - 6, x + r + 5, y0 - h, C("e0d8b8"))
                cv.rect(x + r - 3, y0 - h - 4, x + r + 3, y0 - h - 4, C("8a2020"))
            x += rng.randint(6, 9)
    return cv.finish()


def family(v=0):
    """바탕화면 '가족.bmp': 필터 상자 옆에서 웃는 리나 (게시물 사진 목록과 별개)"""
    cv = Cv()
    cv.grad(0, 44, C("c9b48a"), C("e6d3a8"))
    cv.rect(0, 44, W, H, C("7a5e44"))
    cv.rect(0, 44, W, 45, C("9a7a58"))
    for x in range(0, W, 16):
        cv.rect(x, 46, x, H, C("684e38"))
    cv.rect(8, 6, 34, 30, C("8a6a4a"))          # 벽 액자(비어 있음)
    cv.rect(10, 8, 32, 28, C("e6dcc0"))
    cv.rect(12, 26, 30, 27, C("b4a88a"))
    # 필터 상자
    cv.rect(58, 28, 88, 58, C("8f9a96"))
    cv.rect(58, 28, 88, 30, C("c4cbc8"))
    cv.rect(86, 28, 88, 58, C("6a7470"))
    cv.rect(62, 34, 84, 52, C("5e6a66"))
    for y in range(36, 51, 3):
        cv.rect(64, y, 82, y, C("4a5450"))
    cv.ell(70, 54, 76, 58, C("7fcf6a"))           # 초록불
    cv.glow(73, 56, 7, C("9fe58a"), 0.6)
    # 리나
    cv.rect(30, 52, 54, 66, C("6f8a9c"))            # 몸
    cv.rect(30, 52, 54, 53, C("8fa8b8"))
    cv.rect(24, 54, 30, 64, C("6f8a9c"))
    cv.rect(54, 54, 60, 62, C("6f8a9c"))
    cv.ell(24, 62, 30, 67, C("e8c4a0"))
    cv.ell(56, 59, 62, 64, C("e8c4a0"))
    cv.ell(32, 24, 54, 50, C("e8c4a0"))             # 얼굴
    cv.rect(31, 22, 55, 33, C("3a2a22"))            # 머리카락
    cv.ell(31, 20, 55, 34, C("3a2a22"))
    cv.rect(30, 30, 34, 44, C("3a2a22"))
    cv.rect(52, 30, 56, 44, C("3a2a22"))
    cv.rect(37, 38, 39, 41, C("2a1e18"))            # 눈
    cv.rect(47, 38, 49, 41, C("2a1e18"))
    cv.px(37, 38, C("ffffff")); cv.px(47, 38, C("ffffff"))
    cv.rect(36, 44, 50, 44, C("b8564a"))            # 웃는 입
    cv.px(35, 43, C("b8564a")); cv.px(51, 43, C("b8564a"))
    cv.rect(36, 45, 50, 45, C("d97868"))
    cv.rect(33, 42, 36, 43, C("e8a090")); cv.rect(50, 42, 53, 43, C("e8a090"))   # 볼
    return cv.finish()


SCENES = {"city": city, "factory": factory, "bus": bus, "flower": flower, "drawing": drawing, "meal": meal,
          "bag": bag, "uniform": uniform, "glove": glove, "bread": bread, "umbrella": umbrella, "flyer": flyer,
          "books": books, "garden": garden, "concert": concert, "rally": rally}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    made = []
    for key, fn in SCENES.items():
        for v in range(2):
            im = fn(v)
            im.save(os.path.join(OUT, "%s_%d.png" % (key, v)))
            made.append(im)
    family().save(os.path.join(OUT, "..", "family.png"))
    if "--sheet" in sys.argv:
        path = sys.argv[sys.argv.index("--sheet") + 1]
        cols = 8
        sheet = Image.new("RGB", (cols * (W * 2 + 6), (len(made) // cols) * (H * 2 + 6)), (255, 255, 255))
        for i, im in enumerate(made):
            sheet.paste(im.resize((W * 2, H * 2), Image.NEAREST), ((i % cols) * (W * 2 + 6), (i // cols) * (H * 2 + 6)))
        sheet.save(path)
    print("saved", len(made), "photos")
