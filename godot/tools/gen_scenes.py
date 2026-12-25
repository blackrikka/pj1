#!/usr/bin/env python3
"""이야기 장면(프롤로그 · 퇴근 후)의 도트 삽화 생성기. 128×112 도트, 정해진 32색만 씁니다.
게임은 3배(384×336)로 또렷하게 확대해 보여 줍니다. images/scenes/<이름>.png 로 저장합니다.

사용법 (godot 폴더에서):  python3 tools/gen_scenes.py [--sheet 시트.png]
밑그림을 평평한 색으로 그린 뒤 빛(전등 · 화면 · 붉은 렌즈)을 곱하고, 규칙 디더로 팔레트에 맞춥니다.
"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw

W, H = 128, 112
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "images", "scenes")
PAL = ["070b0b", "0d1514", "141f1e", "1d2c2b", "283b39", "364d4a", "47615c", "5c7971", "7a968a", "9db09d", "c3c9ab", "e6e3c8",
       "1c140d", "33241a", "4e3826", "6f5135", "946d43", "b98d55", "d9b06c", "f1d393", "fbeec4",
       "2a0f0d", "5a1c17", "9c3527", "de5a3e", "ff9a78", "15301d", "2f5a34", "5a9a4e", "9ddb7c", "2c3350", "4d5a86"]


def C(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


PALA = np.array([C(p) for p in PAL], float)
B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


class Sc:
    def __init__(s, bg="1d2c2b", amb=(0.55, 0.62, 0.62)):
        s.im = Image.new("RGB", (W, H), C(bg)); s.d = ImageDraw.Draw(s.im)
        s.amb = amb; s.lights = []; s.glows = []; s.top = []
    def r(s, x0, y0, x1, y1, c): s.d.rectangle([x0, y0, x1, y1], fill=C(c))
    def p(s, pts, c): s.d.polygon(pts, fill=C(c))
    def e(s, x0, y0, x1, y1, c): s.d.ellipse([x0, y0, x1, y1], fill=C(c))
    def l(s, x0, y0, x1, y1, c, w=1): s.d.line([x0, y0, x1, y1], fill=C(c), width=w)
    def dot(s, x, y, c):
        if 0 <= x < W and 0 <= y < H: s.im.putpixel((int(x), int(y)), C(c))
    def grad(s, y0, y1, a, b, x0=0, x1=W - 1):
        a, b = C(a), C(b)
        for y in range(y0, y1 + 1):
            t = (y - y0) / max(1, y1 - y0)
            s.d.line([x0, y, x1, y], fill=tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)))
    def light(s, x, y, rx, ry, c, k=1.0): s.lights.append((x, y, rx, ry, C(c), k))     # 물건을 비추는 빛
    def glow(s, x, y, rx, ry, c, k=0.4): s.glows.append((x, y, rx, ry, C(c), k))        # 공기 중에 번지는 빛
    def cone(s, x, y, y1, w0, w1, c, k=0.8): s.lights.append(("cone", x, y, y1, w0, w1, C(c), k))
    def lit(s, fn): s.top.append(fn)     # 빛의 영향을 받지 않고 스스로 밝은 부분
    def done(s):
        a = np.asarray(s.im, float)
        yy, xx = np.mgrid[0:H, 0:W].astype(float)
        m = np.ones((H, W, 3)) * np.array(s.amb)
        for q in s.lights:
            if q[0] == "cone":
                _, x, y, y1, w0, w1, c, k = q
                t = np.clip((yy - y) / max(1, y1 - y), 0, 1.15)
                hw = w0 + (w1 - w0) * t
                f = np.clip(1.25 - np.abs(xx - x) / np.maximum(hw, 1), 0, 1) * (yy >= y) * (1 - 0.35 * t)
            else:
                x, y, rx, ry, c, k = q
                f = np.clip(1 - np.hypot((xx - x) / rx, (yy - y) / ry), 0, 1) ** 0.9
            m += f[..., None] * np.array(c) / 255.0 * k * 1.6
        a = a * m
        for x, y, rx, ry, c, k in s.glows:
            f = np.clip(1 - np.hypot((xx - x) / rx, (yy - y) / ry), 0, 1) ** 1.6
            a += f[..., None] * np.array(c) * k
        d = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2))
        a *= (1 - np.clip(d - 0.75, 0, 1) * 0.75)[..., None]
        out = Sc.pal(a)
        im = Image.fromarray(out)
        s.im = im; s.d = ImageDraw.Draw(im)
        for fn in s.top: fn(s)
        return s.im
    @staticmethod
    def pal(a):
        by = B4[np.arange(H)[:, None] % 4, np.arange(W)[None] % 4][..., None]
        v = np.clip(a + by * (7 + a.mean(2, keepdims=True) * 0.07), 0, 255)
        w = np.array([0.8, 1.1, 0.7])
        dd = (((v[:, :, None] - PALA[None, None]) * w) ** 2).sum(-1)
        return PALA[dd.argmin(-1)].astype(np.uint8)


# ---------------------------------------------------------------- 되풀이해서 쓰는 것
def eye(s, cx, cy, k=1.0, c="f1d393", inner="070b0b"):
    """옴니코프 눈 문양"""
    w, h = int(13 * k), int(6 * k)
    s.d.rounded_rectangle([cx - w, cy - h, cx + w, cy + h], radius=h, fill=C(inner), outline=C(c))
    q = 5 if k >= 0.8 else 3; s.d.ellipse([cx - q, cy - q, cx + q, cy + q], outline=C(c))
    if k >= 0.8: s.d.rounded_rectangle([cx - 2, cy - 2, cx + 2, cy + 2], radius=1, fill=C(c))
    else: s.d.rectangle([cx - 1, cy - 1, cx + (1 if k > 0.5 else 0), cy + (1 if k > 0.5 else 0)], fill=C(c))


def person(s, x, foot, h, c="141f1e", coat=None, hat=False, face=0, hl=None):
    """서 있는 사람의 뒷모습 · 옆모습 실루엣. face: -1 왼쪽 · 1 오른쪽"""
    coat = coat or c; hw = max(3, int(h * 0.17)); hd = max(2, int(h * 0.105)); top = foot - h
    s.r(x - hw + 2, foot - int(h * 0.3), x - 1, foot, c); s.r(x + 1, foot - int(h * 0.3), x + hw - 2, foot, c)
    s.p([(x - hw + 1, top + hd * 2 + 1), (x + hw - 1, top + hd * 2 + 1), (x + hw, top + hd * 2 + 4), (x + hw + 1, foot - int(h * 0.24)), (x - hw - 1, foot - int(h * 0.24)), (x - hw, top + hd * 2 + 4)], coat)
    s.e(x - hd + face, top, x + hd + face, top + hd * 2 + 1, c)
    if hat: s.r(x - hd - 1 + face, top + hd - 1, x + hd + 1 + face, top + hd - 1, c); s.r(x - hd + 1 + face, top - 1, x + hd - 1 + face, top + hd - 1, c)
    if hl: s.l(x + hw, top + hd * 2 + 5, x + hw, foot - int(h * 0.26), hl); s.l(x + hd + face, top + 2, x + hd + face, top + hd * 2 - 1, hl)


def snow(s, seed, n=40, y1=H, c="9db09d", x0=0, x1=W - 1, y0=0):
    g = random.Random(seed)
    s.lit(lambda q: [q.dot(g.randint(x0, x1), g.randint(y0, y1 - 1), c) for _ in range(n)])


def filterbox(s, x, y, led="9ddb7c", on=True):
    """의료 필터: 통풍구와 상태등이 있는 상자"""
    s.r(x, y, x + 25, y + 30, "7a968a"); s.r(x, y, x + 25, y + 1, "9db09d"); s.r(x + 23, y, x + 25, y + 30, "47615c")
    s.r(x + 3, y + 5, x + 20, y + 20, "283b39")
    for k in range(y + 7, y + 20, 3): s.r(x + 4, k, x + 19, k, "141f1e")
    s.r(x + 10, y + 7, x + 13, y + 18, "5c7971"); s.r(x + 6, y + 11, x + 17, y + 14, "5c7971")
    s.r(x + 1, y + 31, x + 4, y + 33, "283b39"); s.r(x + 20, y + 31, x + 23, y + 33, "283b39")
    if on:
        s.light(x + 17, y + 25, 46, 40, led, 0.55); s.glow(x + 17, y + 25, 26, 22, led, 0.35)
    s.lit(lambda q: (q.r(x + 15, y + 24, x + 18, y + 26, led), q.dot(x + 15, y + 24, "fbeec4")) if on else None)


def lina(s, x, foot, c="6f5135", face=0, arm=None, dress="7a968a"):
    """리나: 단발머리 아이"""
    s.r(x - 3, foot - 6, x - 2, foot, "c3c9ab"); s.r(x + 2, foot - 6, x + 3, foot, "c3c9ab")
    s.r(x - 4, foot, x - 2, foot, "33241a"); s.r(x + 2, foot, x + 4, foot, "33241a")
    s.p([(x - 4, foot - 20), (x + 4, foot - 20), (x + 7, foot - 6), (x - 7, foot - 6)], dress)
    if arm:
        s.l(x + 3 * arm, foot - 18, x + 13 * arm, foot - 23, dress, 2); s.r(x + 13 * arm - 1, foot - 25, x + 13 * arm + 1, foot - 23, "d9b06c")
    else:
        s.l(x - 5, foot - 18, x - 7, foot - 10, dress, 2); s.l(x + 5, foot - 18, x + 7, foot - 10, dress, 2)
    s.e(x - 6, foot - 34, x + 6, foot - 20, "d9b06c")
    s.p([(x - 7, foot - 22), (x - 7, foot - 31), (x - 3, foot - 36), (x + 3, foot - 36), (x + 7, foot - 31), (x + 7, foot - 22), (x + 5, foot - 22), (x + 5, foot - 29), (x - 5, foot - 29), (x - 5, foot - 22)], "33241a")
    s.r(x - 3 + face, foot - 27, x - 2 + face, foot - 25, "1c140d"); s.r(x + 2 + face, foot - 27, x + 3 + face, foot - 25, "1c140d")


def room(s, window=True, wall="47615c", floor="4e3826"):
    """리나와 사는 단칸방"""
    s.r(0, 0, W, 78, wall); s.r(0, 74, W, 78, "364d4a"); s.r(0, 79, W, H, floor)
    for y in range(84, H, 7): s.r(0, y, W, y, "33241a")
    for x in range(6, W, 23): s.r(x, 0, x, 73, "364d4a")
    if window:
        s.r(12, 12, 45, 50, "283b39"); s.r(14, 14, 43, 48, "1d2c2b"); s.r(28, 14, 29, 48, "283b39"); s.r(14, 30, 43, 31, "283b39"); s.r(10, 51, 47, 53, "5c7971")
        for i, (x, h) in enumerate([(14, 12), (21, 18), (30, 9), (36, 15)]): s.r(x, 48 - h, x + 6, 48, "0d1514")


def bed(s, x, y, w=58, blanket="5c7971", sleeper=True):
    s.r(x, y - 14, x + 3, y + 16, "4e3826"); s.r(x + w - 3, y - 4, x + w, y + 16, "4e3826"); s.r(x + 3, y + 6, x + w - 3, y + 11, "6f5135")
    s.r(x + 3, y, x + w - 3, y + 6, "c3c9ab"); s.r(x + 4, y - 5, x + 18, y + 1, "e6e3c8")
    if sleeper:
        s.e(x + 8, y - 10, x + 19, y + 1, "d9b06c"); s.p([(x + 6, y), (x + 6, y - 8), (x + 11, y - 12), (x + 18, y - 11), (x + 19, y - 7), (x + 12, y - 8), (x + 9, y)], "33241a"); s.l(x + 15, y - 4, x + 17, y - 4, "4e3826")
        s.p([(x + 17, y + 6), (x + 19, y - 5), (x + 30, y - 9), (x + 44, y - 6), (x + w - 4, y - 3), (x + w - 4, y + 8), (x + 17, y + 8)], blanket)
        s.l(x + 22, y - 1, x + 34, y - 3, "7a968a"); s.l(x + 36, y + 2, x + 50, y, "7a968a")


# ---------------------------------------------------------------- 프롤로그
def street():
    """배급 줄과 수호자의 초상"""
    s = Sc(amb=(0.5, 0.58, 0.58)); s.grad(0, 90, "47615c", "7a968a")
    for x, y, w in [(0, 22, 26), (24, 34, 14), (92, 28, 16), (106, 12, 22)]:
        s.r(x, y, x + w, 92, "283b39")
        for yy in range(y + 5, 80, 7):
            for xx in range(x + 3, x + w - 3, 6): s.r(xx, yy, xx + 2, yy + 3, "1d2c2b" if (xx * 7 + yy) % 5 else "b98d55")
    s.r(36, 6, 92, 92, "364d4a"); s.r(36, 6, 92, 8, "47615c")
    # 초상
    s.r(43, 12, 85, 62, "9c3527"); s.r(45, 14, 83, 60, "c3c9ab")
    s.p([(47, 60), (50, 50), (59, 46), (69, 46), (78, 50), (81, 60)], "283b39"); s.r(60, 40, 68, 48, "946d43"); s.p([(60, 47), (68, 47), (64, 54)], "e6e3c8"); s.r(63, 49, 65, 57, "9c3527")
    s.e(54, 19, 74, 45, "b98d55"); s.p([(53, 30), (53, 21), (58, 16), (70, 16), (75, 21), (75, 30), (73, 25), (55, 25)], "1d2c2b")
    s.r(56, 28, 62, 28, "1c140d"); s.r(66, 28, 72, 28, "1c140d"); s.r(57, 30, 61, 32, "e6e3c8"); s.r(67, 30, 71, 32, "e6e3c8"); s.r(58, 30, 60, 32, "1c140d"); s.r(68, 30, 70, 32, "1c140d")
    s.r(63, 33, 65, 37, "946d43"); s.r(59, 40, 69, 40, "4e3826"); s.r(58, 38, 70, 38, "4e3826")
    # 배급소
    s.r(40, 68, 88, 92, "1d2c2b"); s.r(38, 65, 90, 69, "9c3527"); s.r(46, 73, 64, 86, "f1d393"); s.r(47, 74, 63, 85, "d9b06c"); s.r(54, 77, 57, 85, "33241a"); s.e(53, 73, 58, 78, "33241a"); s.r(70, 73, 82, 92, "0d1514")
    s.r(0, 92, W, H, "364d4a"); s.r(0, 92, W, 93, "5c7971")
    for i, (x, h, hat) in enumerate([(70, 26, 0), (79, 28, 1), (89, 25, 0), (98, 29, 0), (108, 26, 1), (119, 30, 0)]): person(s, x, 100 + i % 2 * 2, h, "0d1514", "141f1e", hat, -1, "283b39")
    person(s, 113, 104, 17, "0d1514", "1d2c2b", False, -1)
    s.light(55, 82, 48, 34, "f1d393", 0.9); s.glow(55, 80, 30, 20, "d9b06c", 0.3); s.light(64, 36, 44, 40, "e6e3c8", 0.5); s.glow(64, 100, 90, 26, "7a968a", 0.22)
    snow(s, 4, 46, 92, "7a968a"); return s.done()


def press():
    """멈춘 인쇄소"""
    s = Sc("33241a", (0.42, 0.46, 0.46)); s.r(0, 0, W, 80, "4e3826"); s.r(0, 80, W, H, "33241a")
    for y in range(8, 80, 9): s.r(0, y, W, y, "33241a")
    # 활자 선반
    s.r(4, 14, 42, 74, "33241a")
    for y in range(17, 72, 8):
        for x in range(6, 40, 6): s.r(x, y, x + 4, y + 5, "946d43" if (x + y) % 4 else "b98d55"); s.dot(x + 2, y + 2, "33241a")
    # 인쇄기
    s.r(56, 56, 116, 82, "283b39"); s.r(56, 56, 116, 58, "5c7971"); s.e(62, 26, 94, 58, "1d2c2b"); s.e(65, 29, 91, 55, "47615c"); s.e(74, 38, 82, 46, "1d2c2b")
    for k in range(6):
        a = k * math.pi / 3 + .3; s.l(78, 42, 78 + 12 * math.cos(a), 42 + 12 * math.sin(a), "283b39", 2)
    s.r(94, 34, 112, 56, "364d4a"); s.r(97, 38, 109, 44, "1d2c2b"); s.r(100, 24, 104, 34, "364d4a"); s.e(97, 18, 107, 26, "5c7971")
    s.p([(40, 82), (58, 60), (62, 60), (52, 82)], "e6e3c8")
    for i in range(5): s.l(47 + i * 2.2, 78 - i * 4, 53 + i * 1.8, 78 - i * 4, "7a968a")
    s.r(60, 82, 64, 92, "1d2c2b"); s.r(108, 82, 112, 92, "1d2c2b")
    # 묶여 나갈 신문
    for x, y, n in [(14, 88, 5), (34, 94, 4), (84, 92, 5)]:
        for i in range(n): s.r(x - i % 2, y + 12 - i * 3, x + 22 - i % 2, y + 14 - i * 3, "c3c9ab" if i % 2 else "9db09d")
        s.r(x + 10, y + 14 - n * 3 + 1, x + 11, y + 14, "9c3527"); s.r(x + 3, y + 15 - n * 3, x + 18, y + 15 - n * 3, "7a968a")
    s.l(78, 0, 78, 8, "141f1e"); s.p([(72, 12), (84, 12), (81, 8), (75, 8)], "141f1e")
    s.cone(78, 12, 100, 6, 52, "f1d393", 0.85); s.lit(lambda q: q.r(75, 13, 81, 14, "fbeec4")); s.glow(78, 14, 34, 26, "d9b06c", 0.35)
    return s.done()


def omni():
    """옴니코프 청사"""
    s = Sc(amb=(0.6, 0.66, 0.68)); s.grad(0, 100, "141f1e", "5c7971")
    for x, h in [(0, 24), (14, 32), (30, 20), (92, 26), (106, 36), (118, 22)]: s.r(x, 98 - h, x + 13, 98, "1d2c2b")
    s.p([(34, 98), (40, 14), (88, 14), (94, 98)], "283b39"); s.p([(64, 98), (64, 14), (88, 14), (94, 98)], "1d2c2b"); s.r(46, 6, 82, 14, "283b39"); s.r(63, 0, 65, 6, "141f1e")
    for y in range(44, 88, 6):
        for x in range(42, 88, 5): s.r(x, y, x + 2, y + 2, "141f1e" if (x * 3 + y * 5) % 7 < 5 else "d9b06c")
    s.r(56, 84, 72, 98, "0d1514"); s.r(0, 98, W, H, "283b39"); s.p([(50, H), (58, 98), (70, 98), (78, H)], "47615c")
    for i, x in enumerate([12, 22, 34, 45, 84, 95, 107, 118]): person(s, x, 107 + i % 3, 14, "070b0b", "0d1514", i % 3 == 0, 1 if x < 64 else -1)
    s.glow(64, 28, 36, 26, "d9b06c", 0.38); s.light(64, 98, 26, 24, "f1d393", 0.6)
    def top(q):
        q.d.polygon([(64, 12), (82, 28), (64, 44), (46, 28)], outline=C("4d5a86")); eye(q, 64, 28, 0.95); q.dot(64, 0, "ff9a78"); q.r(58, 86, 70, 98, "d9b06c"); q.r(64, 86, 64, 98, "4e3826")
    s.lit(top)
    for x, d in ((20, -1), (108, 1)):   # 탐조등
        s.glows.append((x + d * 8, 40, 16, 70, C("7a968a"), 0.28))
    return s.done()


def cough():
    """기침하는 리나와 필터"""
    s = Sc(amb=(0.36, 0.46, 0.52)); room(s); bed(s, 26, 82, 62); filterbox(s, 96, 62, "9ddb7c")
    s.r(94, 95, 124, 97, "4e3826"); s.r(96, 97, 98, 110, "33241a"); s.r(120, 97, 122, 110, "33241a")
    s.l(96, 74, 84, 78, "9db09d"); s.l(84, 78, 58, 80, "9db09d")
    s.light(28, 30, 44, 50, "9db09d", 0.5); snow(s, 7, 16, 47, "c3c9ab", 15, 42, 15); return s.done()


def envelope():
    """우편함의 회색 봉투"""
    s = Sc("364d4a", (0.42, 0.48, 0.48))
    for y in range(0, H, 12): s.r(0, y, W, y, "283b39")
    s.r(10, 14, 118, 96, "283b39")
    for j in range(3):
        for i in range(4):
            x, y = 14 + i * 26, 18 + j * 26; s.r(x, y, x + 22, y + 22, "5c7971"); s.r(x, y, x + 22, y + 1, "7a968a"); s.r(x + 21, y, x + 22, y + 22, "364d4a")
            s.r(x + 4, y + 6, x + 18, y + 7, "141f1e"); s.r(x + 8, y + 12, x + 14, y + 15, "c3c9ab"); s.dot(x + 11, y + 19, "141f1e")
    x, y = 66, 44
    s.r(x + 2, y - 8, x + 21, y + 7, "c3c9ab"); s.r(x + 2, y - 8, x + 21, y - 8, "e6e3c8"); s.l(x + 2, y - 8, x + 11, y, "7a968a"); s.l(x + 21, y - 8, x + 12, y, "7a968a"); s.r(x + 2, y + 7, x + 21, y + 7, "141f1e")
    s.light(76, 42, 50, 46, "f1d393", 1.0); s.light(76, 42, 22, 20, "fbeec4", 0.5); s.lit(lambda q: eye(q, x + 12, y - 1, 0.42, "9c3527", "e6e3c8"))
    return s.done()


def interview():
    """면접실: 역광의 면접관, 뒤 벽의 붉은 표시등"""
    s = Sc("283b39", (0.42, 0.5, 0.5)); s.r(0, 0, W, 78, "364d4a")
    for x in range(0, W, 32): s.r(x, 0, x, 78, "283b39")
    s.r(14, 14, 46, 42, "1d2c2b"); s.r(17, 17, 43, 37, "141f1e"); s.r(82, 12, 116, 46, "9db09d"); s.r(84, 14, 114, 44, "c3c9ab")
    s.p([(40, 84), (43, 56), (54, 50), (74, 50), (85, 56), (88, 84)], "141f1e"); s.r(59, 44, 69, 52, "4e3826"); s.p([(58, 50), (70, 50), (64, 62)], "c3c9ab"); s.r(63, 53, 65, 64, "5a1c17")
    s.e(54, 24, 74, 48, "6f5135"); s.p([(53, 36), (53, 27), (59, 21), (70, 21), (75, 28), (75, 36), (73, 30), (55, 30)], "1c140d"); s.r(56, 34, 62, 37, "9db09d"); s.r(66, 34, 72, 37, "9db09d"); s.r(62, 35, 66, 35, "1c140d"); s.r(60, 43, 68, 43, "33241a")
    s.r(0, 82, W, H, "4e3826"); s.r(0, 82, W, 84, "946d43")
    s.p([(42, 92), (70, 90), (76, 102), (44, 104)], "e6e3c8")
    for i in range(4): s.l(47, 94 + i * 2, 68 + i, 93 + i * 2, "7a968a")
    s.r(47, 94, 58, 94, "9c3527"); s.r(76, 86, 82, 92, "6f5135"); s.p([(92, 88), (108, 88), (112, 96), (90, 96)], "283b39")
    s.light(64, 96, 52, 30, "f1d393", 0.8); s.light(30, 26, 34, 34, "de5a3e", 0.6); s.glow(39, 40, 22, 18, "9c3527", 0.5); s.light(99, 28, 50, 44, "9db09d", 0.35)
    def top(q): q.r(38, 39, 40, 40, "ff9a78"); q.r(37, 39, 37, 40, "de5a3e"); eye(q, 30, 27, 0.6, "7a968a"); eye(q, 99, 27, 0.8, "364d4a", "c3c9ab")
    s.lit(top); return s.done()


def terminal():
    """불이 들어온 단말기 04-B"""
    s = Sc("1d2c2b", (0.3, 0.38, 0.4)); s.r(0, 0, W, 80, "283b39"); s.r(0, 84, W, H, "4e3826"); s.r(0, 82, W, 84, "6f5135")
    for x in (6, 104):
        s.r(x, 22, x + 20, 44, "364d4a"); s.r(x + 3, 25, x + 17, 39, "141f1e"); s.r(x, 52, x + 20, 74, "364d4a"); s.r(x + 3, 55, x + 17, 69, "141f1e")
    s.r(33, 22, 95, 78, "946d43"); s.r(33, 22, 95, 24, "d9b06c"); s.r(92, 24, 95, 78, "6f5135"); s.r(38, 28, 90, 68, "1c140d"); s.r(48, 78, 80, 84, "6f5135"); s.r(42, 72, 54, 74, "4e3826"); s.r(58, 13, 70, 22, "33241a")
    s.r(34, 92, 94, 104, "b98d55"); s.r(34, 92, 94, 93, "d9b06c")
    for y in range(95, 103, 3):
        for x in range(37, 91, 5): s.r(x, y, x + 3, y + 1, "e6e3c8")
    for i in range(6): s.r(4 + i % 2, 100 - i * 3, 26 + i % 2, 102 - i * 3, "c3c9ab" if i % 2 else "9db09d")
    s.light(64, 50, 74, 64, "9db09d", 0.8); s.glow(64, 48, 52, 44, "5c7971", 0.3); s.glow(64, 17, 20, 16, "de5a3e", 0.5); s.light(64, 20, 34, 22, "de5a3e", 0.7)
    def top(q):
        q.r(40, 30, 88, 66, "141f1e")
        for y in range(31, 66, 2): q.r(40, y, 88, y, "0d1514")
        q.d.polygon([(64, 31), (80, 46), (64, 61), (48, 46)], outline=C("4d5a86")); eye(q, 64, 46, 0.9); q.r(44, 63, 60, 63, "9ddb7c"); q.r(62, 15, 66, 19, "de5a3e"); q.r(63, 16, 64, 17, "fbeec4"); q.r(86, 72, 88, 73, "ff9a78")
    s.lit(top); return s.done()


# ---------------------------------------------------------------- 퇴근 후
def home_green():
    s = Sc(amb=(0.4, 0.48, 0.5)); room(s); filterbox(s, 84, 54, "9ddb7c"); s.r(80, 88, 114, 90, "6f5135"); s.r(83, 90, 85, 108, "4e3826"); s.r(109, 90, 111, 108, "4e3826")
    lina(s, 60, 106, arm=1, face=1); s.light(60, 78, 50, 44, "f1d393", 0.35); snow(s, 3, 14, 47, "c3c9ab", 15, 42, 15); return s.done()


def home_red():
    """필터를 갈지 못한 밤: 붉은 경고등, 마스크"""
    s = Sc(amb=(0.3, 0.34, 0.38)); room(s); bed(s, 20, 84, 62); filterbox(s, 94, 62, "de5a3e"); s.r(92, 95, 124, 97, "4e3826"); s.r(94, 97, 96, 110, "33241a"); s.r(120, 97, 122, 110, "33241a")
    s.r(33, 80, 39, 84, "c3c9ab"); s.l(31, 80, 33, 81, "c3c9ab"); snow(s, 9, 16, 47, "9db09d", 15, 42, 15); s.light(28, 30, 40, 44, "7a968a", 0.4); return s.done()


def home_sleep():
    s = Sc(amb=(0.32, 0.42, 0.48)); room(s); bed(s, 40, 84, 64); s.r(8, 84, 30, 86, "6f5135"); s.r(10, 86, 12, 108, "4e3826"); s.r(26, 86, 28, 108, "4e3826"); s.r(18, 78, 20, 84, "4e3826"); s.p([(12, 78), (26, 78), (23, 68), (15, 68)], "d9b06c")
    s.r(76, 24, 94, 40, "4e3826"); s.r(78, 26, 92, 38, "c3c9ab"); s.p([(80, 35), (85, 29), (90, 35)], "5a9a4e"); s.r(82, 35, 88, 37, "d9b06c")
    s.light(19, 74, 72, 52, "f1d393", 1.0); s.glow(19, 73, 26, 22, "d9b06c", 0.35); s.lit(lambda q: q.p([(14, 77), (24, 77), (22, 70), (16, 70)], "fbeec4")); snow(s, 11, 14, 47, "9db09d", 15, 42, 15); return s.done()


def home_cold():
    """난방 없는 밤: 외투를 입은 채, 얼어붙은 창"""
    s = Sc(amb=(0.36, 0.46, 0.56)); room(s, wall="364d4a"); bed(s, 34, 80, 60, "4d5a86")
    s.r(100, 60, 120, 90, "1d2c2b"); s.r(102, 62, 118, 80, "0d1514")
    for x in range(103, 118, 4): s.r(x, 63, x, 79, "283b39")
    s.r(108, 22, 112, 60, "1d2c2b")
    person(s, 20, 110, 54, "0d1514", "1c140d", False, 1, "47615c"); s.light(30, 30, 60, 60, "c3c9ab", 0.55); s.glow(36, 58, 14, 8, "9db09d", 0.3); s.glow(62, 70, 14, 8, "9db09d", 0.3)
    for (x, y) in [(14, 14), (43, 14), (14, 48), (43, 48)]: s.e(x - 5, y - 4, x + 5, y + 4, "9db09d")
    s.r(5, 5, 11, 53, "364d4a"); s.r(46, 5, 50, 50, "364d4a"); s.r(5, 5, 50, 11, "364d4a"); s.r(10, 51, 47, 53, "7a968a")
    snow(s, 13, 20, 47, "e6e3c8", 15, 42, 15); return s.done()


def table():
    """반으로 나눈 빵"""
    s = Sc("1d2c2b", (0.28, 0.32, 0.32)); s.r(0, 0, W, 60, "364d4a"); s.p([(6, 58), (122, 58), (W + 14, H), (-14, H)], "6f5135")
    for i in range(1, 6): s.l(6 + i * 19, 58, -14 + i * 26, H, "4e3826")
    s.e(18, 72, 62, 92, "9db09d"); s.e(20, 73, 60, 89, "c3c9ab"); s.e(72, 72, 116, 92, "9db09d"); s.e(74, 73, 114, 89, "c3c9ab")
    s.p([(28, 82), (28, 74), (34, 68), (46, 68), (50, 73), (50, 82)], "946d43"); s.p([(29, 75), (34, 69), (46, 69), (49, 73)], "d9b06c"); s.r(48, 73, 51, 82, "f1d393")
    for x, y in [(84, 82), (90, 85), (97, 81), (101, 84)]: s.r(x, y, x + 1, y, "946d43")
    s.r(66, 60, 74, 72, "7a968a"); s.r(66, 60, 74, 61, "c3c9ab"); s.r(67, 64, 73, 68, "9c3527")
    s.l(64, 0, 64, 12, "0d1514"); s.p([(54, 20), (74, 20), (69, 12), (59, 12)], "0d1514"); s.cone(64, 20, 104, 8, 66, "f1d393", 0.9); s.glow(64, 22, 34, 26, "d9b06c", 0.3); s.lit(lambda q: q.r(58, 21, 70, 22, "fbeec4"))
    s.r(24, 30, 34, 58, "1d2c2b"); s.r(94, 30, 104, 58, "1d2c2b"); return s.done()


def shop():
    """배급소의 긴 줄 (밤)"""
    s = Sc(amb=(0.34, 0.42, 0.46)); s.grad(0, 80, "141f1e", "283b39"); s.r(20, 20, 108, 92, "364d4a"); s.r(16, 34, 112, 42, "9c3527")
    for x in range(16, 112, 16): s.r(x, 34, x + 7, 42, "c3c9ab")
    s.r(28, 46, 76, 76, "d9b06c"); s.r(52, 46, 53, 76, "4e3826"); s.r(82, 48, 100, 92, "4e3826"); s.r(28, 62, 76, 63, "6f5135")
    for x, c in [(31, "9c3527"), (37, "5c7971"), (43, "9c3527"), (57, "946d43"), (65, "946d43")]: s.r(x, 55, x + 4, 61, c)
    for x in (32, 44, 58, 68): s.r(x, 68, x + 7, 75, "946d43")
    s.r(0, 92, W, H, "283b39"); s.r(0, 92, W, 93, "47615c")
    for i, (x, h) in enumerate([(84, 30), (72, 28), (60, 31), (47, 27), (34, 30), (21, 28), (8, 31)]): person(s, x, 102 + i % 2 * 3, h, "070b0b", "0d1514", i % 3 == 1, 1, "33241a")
    s.light(52, 64, 72, 54, "f1d393", 1.0); s.glow(52, 62, 50, 34, "d9b06c", 0.32)
    def top(q): eye(q, 64, 27, 0.55, "d9b06c"); q.r(44, 27, 50, 27, "d9b06c"); q.r(78, 27, 84, 27, "d9b06c")
    s.lit(top); snow(s, 21, 60, 100, "9db09d"); return s.done()


def sink():
    """세면대: 물에 풀려 내려가는 잉크"""
    s = Sc("47615c", (0.44, 0.54, 0.54))
    for y in range(0, 70, 10): s.r(0, y, W, y, "364d4a")
    for x in range(0, W, 14): s.r(x, 0, x, 70, "364d4a")
    s.r(38, 2, 90, 42, "9db09d"); s.r(40, 4, 88, 40, "283b39")
    s.p([(44, 40), (48, 33), (57, 30), (71, 30), (80, 33), (84, 40)], "141f1e"); s.e(56, 9, 72, 31, "4e3826"); s.p([(55, 21), (55, 13), (60, 8), (69, 8), (73, 14), (73, 21), (71, 14), (57, 14)], "0d1514")
    s.l(44, 8, 50, 4, "47615c"); s.l(44, 14, 54, 4, "47615c")
    s.p([(12, 68), (116, 68), (106, 110), (22, 110)], "9db09d"); s.r(8, 63, 120, 69, "e6e3c8"); s.r(8, 69, 120, 70, "7a968a")
    s.e(24, 72, 104, 106, "5c7971"); s.e(28, 75, 100, 104, "7a968a"); s.e(36, 80, 92, 102, "9db09d")
    s.r(59, 50, 69, 63, "9db09d"); s.r(59, 50, 61, 63, "c3c9ab"); s.r(61, 46, 75, 51, "c3c9ab"); s.r(70, 51, 75, 55, "9db09d")
    for x in (44, 80): s.r(x, 57, x + 5, 63, "9db09d"); s.r(x - 2, 54, x + 7, 57, "c3c9ab")
    s.r(24, 57, 35, 62, "d9b06c"); s.r(24, 57, 35, 58, "f1d393")
    s.light(66, 26, 84, 90, "e6e3c8", 0.5)
    def top(q):
        q.r(72, 56, 74, 88, "e6e3c8"); q.r(73, 56, 73, 88, "fbeec4"); q.d.ellipse([66, 85, 80, 92], outline=C("e6e3c8")); q.e(60, 92, 68, 96, "0d1514")
        for x0, y0, x1, y1 in [(80, 90, 86, 86), (86, 86, 90, 90), (90, 90, 84, 97), (84, 97, 72, 98), (72, 98, 66, 95), (54, 84, 48, 90), (48, 90, 54, 97), (54, 97, 62, 95)]: q.l(x0, y0, x1, y1, "2c3350", 2)
        for x, y in [(46, 84), (90, 83), (58, 82), (84, 93)]: q.r(x, y, x + 1, y + 1, "2c3350")
    s.lit(top); return s.done()


def types():
    """에즈라의 기억: 활자 상자와 밤늦은 등사기"""
    s = Sc("33241a", (0.3, 0.3, 0.3)); s.r(0, 0, W, 50, "33241a")
    for y in range(6, 50, 9): s.r(0, y, W, y, "1c140d")
    s.p([(0, 50), (W, 50), (W, H), (0, H)], "6f5135"); s.r(0, 50, W, 51, "946d43")
    # 등사기: 잉크 통과 손잡이, 갓 찍힌 종이
    s.r(12, 40, 66, 48, "364d4a"); s.r(12, 40, 66, 41, "5c7971"); s.r(16, 48, 20, 52, "1d2c2b"); s.r(58, 48, 62, 52, "1d2c2b")
    s.e(24, 14, 54, 42, "47615c"); s.e(27, 17, 51, 39, "283b39"); s.e(36, 25, 42, 31, "9db09d"); s.r(24, 27, 26, 30, "7a968a"); s.l(39, 28, 62, 20, "9db09d", 2); s.r(60, 14, 64, 21, "946d43")
    s.p([(50, 36), (84, 42), (82, 49), (50, 42)], "e6e3c8"); s.l(57, 40, 78, 44, "47615c"); s.l(57, 42, 74, 45, "47615c")
    for i in range(5): s.r(88 + i % 2, 47 - i * 2, 116 + i % 2, 48 - i * 2, "c3c9ab" if i % 2 else "9db09d")
    # 활자 상자
    s.r(8, 60, 90, 106, "1c140d")
    g = random.Random(5)
    for j in range(5):
        for i in range(9):
            x, y = 10 + i * 9, 62 + j * 9
            if (i, j) in ((6, 1), (3, 3)): continue
            s.r(x, y, x + 6, y + 6, g.choice(["7a968a", "5c7971", "7a968a"])); s.r(x, y, x + 6, y, "c3c9ab"); s.r(x, y, x, y + 6, "9db09d")
            k = g.randrange(4); s.r(x + 2, y + 2, x + 4, y + 2, "141f1e"); s.r(x + (2 if k % 2 else 4), y + 2, x + (2 if k % 2 else 4), y + 5, "141f1e")
            if k > 1: s.r(x + 2, y + 5, x + 4, y + 5, "141f1e")
    # 식자용 막대에 골라 둔 활자
    s.r(95, 78, 124, 88, "33241a"); s.r(95, 86, 124, 88, "9db09d"); s.r(95, 78, 97, 88, "9db09d")
    for i in range(3): s.r(99 + i * 7, 78, 104 + i * 7, 85, "c3c9ab"); s.r(99 + i * 7, 78, 104 + i * 7, 78, "fbeec4"); s.r(101 + i * 7, 80, 102 + i * 7, 83, "141f1e")
    s.e(100, 94, 116, 104, "141f1e"); s.e(102, 95, 114, 101, "2c3350")
    s.light(66, 62, 84, 62, "f1d393", 1.05); s.light(40, 30, 44, 34, "d9b06c", 0.55); return s.done()


def song():
    """노래하는 리나"""
    s = Sc(amb=(0.42, 0.48, 0.5)); room(s); s.r(74, 58, 118, 61, "6f5135"); s.r(77, 61, 79, 108, "4e3826"); s.r(113, 61, 115, 108, "4e3826"); s.r(84, 54, 100, 57, "c3c9ab"); s.r(86, 52, 102, 54, "9c3527"); s.p([(104, 57), (114, 57), (111, 47), (107, 47)], "d9b06c")
    lina(s, 58, 107, arm=None, dress="9c3527"); s.r(57, 85, 59, 87, "5a1c17")
    s.light(108, 52, 88, 74, "f1d393", 0.95); s.glow(108, 51, 26, 22, "d9b06c", 0.35)
    def note(q, x, y, c): q.r(x, y, x, y + 7, c); q.r(x - 2, y + 7, x, y + 8, c); q.r(x, y, x + 3, y + 1, c)
    s.lit(lambda q: (note(q, 72, 62, "f1d393"), note(q, 82, 38, "b98d55"), note(q, 42, 66, "946d43"))); snow(s, 2, 14, 47, "c3c9ab", 15, 42, 15); return s.done()


def underdoor():
    """문틈으로 들어온 종이 한 장 (베타의 마지막 밤)"""
    s = Sc("1d2c2b", (0.24, 0.3, 0.34)); s.r(0, 0, W, 76, "364d4a"); s.r(0, 76, W, H, "4e3826")
    for y in range(80, H, 7): s.r(0, y, W, y, "33241a")
    s.r(36, 2, 92, 76, "1d2c2b"); s.r(40, 6, 88, 76, "4e3826"); s.r(45, 12, 83, 38, "33241a"); s.r(45, 46, 83, 70, "33241a"); s.e(80, 40, 85, 45, "b98d55")
    s.p([(46, 80), (78, 77), (84, 98), (50, 102)], "e6e3c8")
    for i in range(4): s.l(53 + i, 88 + i * 3, 76 + i, 86 + i * 3, "7a968a")
    s.light(64, 82, 56, 26, "f1d393", 1.2); s.glow(64, 76, 40, 10, "d9b06c", 0.55)
    s.lit(lambda q: (q.r(41, 75, 87, 76, "f1d393"), q.r(56, 74, 60, 76, "070b0b"), q.r(68, 74, 72, 76, "070b0b"), q.p([(52, 82), (64, 81), (65, 84), (53, 85)], "141f1e"))); return s.done()


def alley():
    """인쇄소 골목의 내려진 셔터"""
    s = Sc(amb=(0.36, 0.44, 0.48)); s.grad(0, 40, "141f1e", "283b39"); s.r(0, 0, 38, 96, "283b39"); s.r(90, 0, W, 96, "283b39"); s.r(38, 18, 90, 92, "47615c")
    for y in range(4, 96, 6):
        for x in range(-4, 38, 10): s.r(x + (y // 6 % 2) * 5, y, x + (y // 6 % 2) * 5 + 8, y + 4, "364d4a")
        for x in range(90, W, 10): s.r(x + (y // 6 % 2) * 5, y, x + (y // 6 % 2) * 5 + 8, y + 4, "364d4a")
    s.r(38, 18, 90, 30, "4e3826"); s.r(42, 21, 60, 27, "6f5135"); s.r(64, 21, 86, 27, "6f5135"); s.r(43, 33, 85, 92, "5c7971")
    for y in range(35, 92, 4): s.r(43, y, 85, y, "364d4a")
    s.r(0, 94, W, H, "283b39"); s.p([(30, H), (42, 94), (86, 94), (98, H)], "364d4a")
    person(s, 28, 108, 44, "070b0b", "0d1514", True, 1, "364d4a"); s.r(100, 24, 102, 100, "0d1514"); s.r(94, 22, 102, 24, "0d1514")
    s.cone(95, 26, 104, 4, 40, "f1d393", 0.9); s.glow(95, 27, 26, 22, "d9b06c", 0.45)
    s.lit(lambda q: (q.r(92, 25, 98, 26, "fbeec4"), q.r(60, 62, 64, 62, "e6e3c8"), q.r(57, 65, 67, 65, "e6e3c8"), q.d.ellipse([58, 67, 66, 74], outline=C("e6e3c8")))); snow(s, 33, 40, 94, "7a968a"); return s.done()


def locker():
    """사물함에 꽂힌 감사관의 메모"""
    s = Sc("283b39", (0.4, 0.48, 0.5))
    for i in range(5):
        x = 2 + i * 25; s.r(x, 6, x + 23, 98, "5c7971"); s.r(x, 6, x + 23, 7, "7a968a"); s.r(x + 22, 6, x + 23, 98, "364d4a")
        for y in (14, 18, 22): s.r(x + 5, y, x + 17, y, "283b39")
        s.r(x + 18, 50, x + 19, 58, "141f1e"); s.r(x + 7, 28, x + 15, 32, "c3c9ab")
    s.r(0, 98, W, H, "1d2c2b"); s.r(56, 38, 73, 60, "e6e3c8"); s.r(56, 38, 73, 40, "9c3527")
    for y in range(44, 58, 3): s.r(59, y, 70 - (y % 2) * 3, y, "47615c")
    s.light(64, 50, 60, 60, "f1d393", 0.8); s.glow(116, 8, 24, 20, "de5a3e", 0.4); s.light(116, 8, 40, 40, "de5a3e", 0.5); s.lit(lambda q: (q.r(112, 2, 120, 7, "141f1e"), q.r(115, 4, 117, 5, "ff9a78"))); return s.done()


def drawing():
    """리나의 그림: 초록 지붕, 노란 창문, 화면 앞의 사람"""
    s = Sc("4e3826", (0.5, 0.5, 0.48))
    for y in range(0, H, 14): s.r(0, y, W, y, "33241a")
    s.p([(20, 14), (110, 10), (114, 94), (24, 100)], "e6e3c8"); s.p([(34, 46), (52, 26), (70, 45)], "5a9a4e"); s.p([(38, 46), (67, 45), (68, 74), (39, 76)], "c3c9ab")
    for x, y in [(43, 51), (56, 50), (43, 62), (56, 61)]: s.r(x, y, x + 7, y + 6, "d9a02c"); s.r(x + 3, y, x + 3, y + 6, "6f5135")
    s.r(80, 48, 104, 68, "4d5a86"); s.r(83, 51, 101, 65, "141f1e"); s.e(74, 60, 82, 68, "b98d55"); s.p([(72, 84), (74, 69), (82, 69), (84, 84)], "9c3527"); s.l(82, 73, 90, 70, "9c3527", 2); s.l(28, 88, 110, 84, "5a9a4e", 2); s.e(92, 16, 104, 28, "d9b06c"); s.dot(92, 58, "ff9a78"); s.dot(93, 58, "ff9a78")
    for x, y, c in [(12, 104, "5a9a4e"), (30, 106, "d9b06c"), (8, 60, "9c3527")]: s.r(x, y, x + 14, y + 3, c); s.r(x + 14, y + 1, x + 16, y + 2, c)
    s.light(64, 50, 100, 90, "e6e3c8", 0.3); return s.done()


def desk():
    """비어 있는 옆자리 04-C"""
    s = Sc("283b39", (0.36, 0.44, 0.46)); s.r(0, 0, W, 78, "364d4a"); s.r(0, 74, W, 78, "283b39"); s.r(0, 78, W, H, "1d2c2b"); s.r(20, 62, 108, 66, "6f5135"); s.r(24, 66, 28, 104, "4e3826"); s.r(100, 66, 104, 104, "4e3826")
    s.r(46, 30, 84, 58, "946d43"); s.r(50, 34, 80, 52, "070b0b"); s.r(56, 58, 74, 62, "6f5135"); s.p([(54, 38), (75, 37), (76, 48), (55, 49)], "e6e3c8"); s.r(58, 41, 71, 41, "47615c"); s.r(58, 44, 67, 44, "47615c")
    s.r(52, 76, 78, 80, "141f1e"); s.r(54, 54, 56, 78, "0d1514"); s.r(74, 54, 76, 78, "0d1514"); s.r(52, 68, 78, 74, "1c140d"); s.r(64, 80, 66, 96, "0d1514"); s.l(54, 102, 65, 95, "0d1514", 2); s.l(76, 102, 65, 95, "0d1514", 2)
    s.r(90, 54, 95, 62, "7a968a"); s.l(64, 0, 64, 6, "141f1e"); s.r(48, 6, 80, 8, "9db09d"); s.cone(64, 8, 104, 18, 60, "c3c9ab", 0.8); s.glow(14, 12, 20, 18, "de5a3e", 0.45); s.lit(lambda q: (q.r(48, 9, 80, 9, "fbeec4"), q.r(12, 10, 15, 13, "de5a3e"), q.dot(13, 11, "fbeec4"))); return s.done()


SCENES = dict(street=street, press=press, omni=omni, cough=cough, envelope=envelope, interview=interview, terminal=terminal,
              home_green=home_green, home_red=home_red, home_sleep=home_sleep, home_cold=home_cold, table=table, shop=shop, sink=sink,
              types=types, song=song, underdoor=underdoor, alley=alley, locker=locker, drawing=drawing, desk=desk)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    made = {k: f() for k, f in SCENES.items()}
    for k, im in made.items(): im.save(os.path.join(OUT, k + ".png"), optimize=True)
    if "--sheet" in sys.argv:
        cols, z = 6, 2; sh = Image.new("RGB", (cols * (W * z + 6), math.ceil(len(made) / cols) * (H * z + 16)), (90, 90, 90)); d = ImageDraw.Draw(sh)
        for i, (k, im) in enumerate(made.items()):
            x, y = i % cols * (W * z + 6), i // cols * (H * z + 16); sh.paste(im.resize((W * z, H * z), 0), (x, y)); d.text((x + 3, y + H * z + 2), k, fill="white")
        sh.save(sys.argv[sys.argv.index("--sheet") + 1])
    print("saved", len(made), "scenes")
