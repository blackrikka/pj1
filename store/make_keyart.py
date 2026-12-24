#!/usr/bin/env python3
"""상점용 키아트 (16:9 · 1:1). 작은 도트 그림을 그린 뒤 정수 배로 키움.
   python3 store/make_keyart.py  →  store/keyart_16x9.png · store/keyart_1x1.png"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "godot", "fonts", "Galmuri11-Bold.ttf")
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(v, cols):
    """0~1 값을 색 단계로 바꿈 (단계 사이는 도트 무늬로 섞음)"""
    h, w = v.shape
    th = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    n = len(cols) - 1
    i = np.clip(np.floor(np.clip(v, 0, 1) * n + th), 0, n).astype(int)
    return np.array([rgb(c) for c in cols])[i]


def put(img, mask, col):
    img[mask] = col[mask] if getattr(col, "ndim", 1) == 3 else col


def rect(img, x0, y0, x1, y1, c):
    img[max(0, y0):max(0, y1), max(0, x0):max(0, x1)] = rgb(c)


def bevel(img, x0, y0, x1, y1, face, hi, lo, t=2):
    rect(img, x0, y0, x1, y1, lo)
    rect(img, x0, y0, x1 - t, y1 - t, hi)
    rect(img, x0 + t, y0 + t, x1 - t, y1 - t, face)


def text_mask(s, scale):
    f = ImageFont.truetype(FONT, 12)
    l, t, r, b = f.getbbox(s)
    im = Image.new("1", (r + 2, b + 2))
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    d.text((0, 0), s, font=f, fill=1)
    a = np.array(im)
    ys, xs = np.where(a)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return np.kron(a, np.ones((scale, scale), bool))


def grow(m, n):
    for _ in range(n):
        k = m.copy()
        k[1:] |= m[:-1]; k[:-1] |= m[1:]; k[:, 1:] |= m[:, :-1]; k[:, :-1] |= m[:, 1:]
        m = k
    return m


def logo(img, s, cx, y, scale):
    m = text_mask(s, scale)
    h, w = m.shape
    H, W = img.shape[:2]
    full = np.zeros((H, W), bool)
    x = cx - w // 2
    full[y:y + h, x:x + w] = m
    put(img, grow(full, 5), rgb("3a2410"))
    put(img, grow(full, 3), rgb("0a0d14"))
    sh = np.zeros_like(full); sh[scale:, :] = full[:-scale, :]
    put(img, sh, rgb("8a4f1c"))
    col = np.zeros_like(img)
    for i in range(h):          # 가로 띠로 나눈 금색 (작게 줄여도 깨끗하게)
        col[y + i] = rgb(["ffe5a4", "fbd07a", "f2bd55", "e8a63f"][min(3, i // scale * 4 // (h // scale))])
    put(img, full, col)
    top = full.copy(); top[1:] &= ~full[:-1]
    put(img, top, rgb("fff6d8"))
    return h


def eye(img, cx, cy, rx, ry, dim=False):
    H, W = img.shape[:2]
    Y, X = np.mgrid[0:H, 0:W]
    u = (X - cx) / rx
    lid = ry * np.clip(1 - np.abs(u) ** 1.9, 0, None)
    ins = (np.abs(u) < 1) & (np.abs(Y - cy) < lid)
    out = grow(ins, 2 if dim else 4)
    line = grow(ins, 1 if dim else 2)
    if not dim:
        put(img, out, rgb("5a3513"))
    put(img, line, rgb("4e4a34" if dim else "e8a63f"))
    put(img, ins, rgb("0b1118"))
    if dim:
        d = np.hypot(X - cx, Y - cy)
        put(img, ins & (d < ry * 0.8), rgb("33505a"))
        put(img, ins & (d < ry * 0.35), rgb("06090d"))
        return
    # 흰자: 가운데로 갈수록 밝게
    put(img, ins, ramp(0.9 - np.abs(u) * 0.95 - np.abs(Y - cy) / ry * 0.25, ["0d141d", "1c2a35", "35505a", "5f8486"]))
    d = np.hypot(X - cx, Y - cy)
    r = ry * 0.93
    a = np.arctan2(Y - cy, X - cx)
    v = 0.35 + 0.5 * (d / r) + 0.22 * np.sign(np.sin(a * 22)) * (d > r * 0.45)
    put(img, ins & (d < r + 2), rgb("0a0f16"))
    put(img, ins & (d < r), ramp(v, ["1d3a5c", "35628e", "6f9dc4", "b5d6e6"]))
    put(img, ins & (d < r * 0.5), rgb("060a10"))
    put(img, ins & (d < r * 0.17), rgb("e0503f"))          # 렌즈의 붉은 불
    put(img, ins & (d < r * 0.09), rgb("ffc9a8"))
    q = max(2, int(r * 0.2))
    rect(img, int(cx - r * 0.55), int(cy - r * 0.55), int(cx - r * 0.55) + q * 2, int(cy - r * 0.55) + q, "f4fbff")
    # 윗눈꺼풀 그늘
    put(img, ins & ((Y - cy) < -lid + 3), rgb("0a0f16"))


def paper(img, x, y, w, h, marks, stamp=None):
    rect(img, x + 2, y + 2, x + w + 2, y + h + 2, "0a0d10")
    rect(img, x, y, x + w, y + h, "cfc8ae")
    rect(img, x, y, x + w, y + 1, "efe9d2")
    for i, (l, black) in enumerate(marks):
        yy = y + 4 + i * 4
        if yy + 2 > y + h:
            break
        rect(img, x + 4, yy, x + 4 + int((w - 8) * l), yy + (3 if black else 1), "14161a" if black else "8d8871")
    if stamp:
        sx, sy = x + w - 21, y + h - 13
        rect(img, sx, sy, sx + 17, sy + 9, stamp)
        rect(img, sx + 1, sy + 1, sx + 16, sy + 8, "cfc8ae")
        rect(img, sx + 3, sy + 3, sx + 14, sy + 6, stamp)


def rubber(img, x, y, col, dark):
    rect(img, x + 5, y, x + 13, y + 8, "7a5230"); rect(img, x + 5, y, x + 7, y + 8, "b07c48")
    rect(img, x + 7, y + 8, x + 11, y + 13, "4e331d")
    bevel(img, x, y + 13, x + 18, y + 20, col, col, dark, 1)
    rect(img, x + 1, y + 20, x + 17, y + 22, "14100e")


def scene(W, H, mon, eye_at, lines, head_y, head_s):
    img = np.zeros((H, W, 3), float)
    Y, X = np.mgrid[0:H, 0:W]
    cx = W // 2
    x0, y0, x1, y1 = mon
    # 벽: 단말기 불빛이 번짐
    g = 1.05 - np.hypot((X - cx) / (W * 0.62), (Y - H * 0.42) / (H * 0.75))
    img[:] = ramp(g, ["06090c", "0b1216", "13201f", "1f3331", "2f4a46"])
    # 벽에 늘어선 다른 단말기들
    for r in range(5):
        for c in range(-1, W // 44 + 2):
            mx, my = c * 44 + (W % 44) // 2 + (0 if r % 2 else 0), 6 + r * 40
            if my + 32 > H * 0.86:
                continue
            bevel(img, mx + 3, my, mx + 41, my + 32, "26302e", "3a4844", "10171a", 1)
            rect(img, mx + 7, my + 4, mx + 37, my + 25, "0a1114")
            eye(img, mx + 22, my + 14, 11, 5, dim=True)
            rect(img, mx + 34, my + 28, mx + 36, my + 30, "7a2f27" if (r + c) % 3 else "e0503f")
    # 책상
    dy = int(H * 0.86)
    img[dy:] = ramp((0.75 - np.abs(X - cx) / W * 1.3 - (Y - dy) / H * 1.6)[dy:], ["0a0b0c", "17150f", "2b2418", "453822"])
    rect(img, 0, dy, W, dy + 1, "6b5733")
    # 모니터
    rect(img, x0 + 40, y1, x1 - 40, y1 + 8, "4b4739"); rect(img, x0 + 24, y1 + 8, x1 - 24, y1 + 13, "6d6853")
    bevel(img, x0 - 3, y0 - 3, x1 + 3, y1 + 3, "0a0d10", "0a0d10", "0a0d10", 1)
    bevel(img, x0, y0, x1, y1, "b5ae98", "ded8c2", "6d6853", 3)
    v = 0.2 + (Y - y0) / (y1 - y0) * 0.6
    f = np.zeros((H, W), bool); f[y0 + 3:y1 - 3, x0 + 3:x1 - 3] = True
    put(img, f, ramp(1 - v, ["938c76", "a8a18a", "bdb69f"]))
    sx0, sy0, sx1, sy1 = x0 + 13, y0 + 11, x1 - 13, y1 - 19
    bevel(img, sx0 - 4, sy0 - 4, sx1 + 4, sy1 + 4, "23271f", "5b5745", "d8d2bc", 2)
    # 화면: 눈에서 뻗는 빛줄기
    ex, ey, erx, ery = eye_at
    scr = np.zeros((H, W), bool); scr[sy0:sy1, sx0:sx1] = True
    for c in ((sx0, sy0), (sx1 - 1, sy0), (sx0, sy1 - 1), (sx1 - 1, sy1 - 1)):
        scr[c[1], c[0]] = False
    a = np.arctan2(Y - ey, X - ex)
    d = np.hypot((X - ex) / (sx1 - sx0), (Y - ey) / (sy1 - sy0))
    ray = (np.sin(a * 14) > 0) * 0.24
    put(img, scr, ramp(0.72 - d * 0.95 + ray, ["070b14", "0d1626", "16263a", "24405a", "3b6377"]))
    eye(img, ex, ey, erx, ery)
    # 화면 테두리 문구
    rect(img, sx0, sy0, sx1, sy0 + 7, "2f5157"); rect(img, sx0 + 3, sy0 + 2, sx0 + 36, sy0 + 5, "9fc0bc")
    for i in range(3):
        rect(img, sx1 - 8 - i * 8, sy0 + 2, sx1 - 3 - i * 8, sy0 + 5, "c4bda6")
    scan = scr & (Y % 3 == 0)
    img[scan] *= 0.86
    # 모니터 아래 단추 · 붉은 렌즈
    by = y1 - 11
    for i in range(3):
        rect(img, x0 + 14 + i * 12, by, x0 + 22 + i * 12, by + 4, "6d6853"); rect(img, x0 + 14 + i * 12, by, x0 + 22 + i * 12, by + 1, "ded8c2")
    rect(img, x1 - 24, by - 1, x1 - 16, by + 5, "3a1511"); rect(img, x1 - 23, by, x1 - 17, by + 4, "e0503f"); rect(img, x1 - 22, by, x1 - 20, by + 2, "ffc9a8")
    # 책상 위
    L = [(0.9, 0), (1, 1), (0.7, 0), (0.85, 1), (0.5, 0), (1, 0), (0.6, 1)]
    if W > H:
        paper(img, 14, dy - 4, 54, 34, L); paper(img, 26, dy + 4, 54, 34, L[2:], "b23a2e")
        paper(img, W - 84, dy - 2, 54, 40, L[1:], "4d7a3a")
        rubber(img, 96, dy - 4, "4d7a3a", "2c4a21"); rubber(img, W - 118, dy - 4, "b23a2e", "6d2019")
        # 가족 사진
        fam = Image.open(os.path.join(HERE, "..", "godot", "images", "family.png")).convert("RGB").resize((32, 24), Image.BOX)
        px, py = W - 46, dy - 14
        rect(img, px - 3, py - 3, px + 35, py + 31, "0a0d10"); rect(img, px - 4, py - 4, px + 34, py + 30, "e6dfc8")
        fa = np.array(fam, float)
        ww = min(32, W - px); img[py:py + 24, px:px + ww] = fa[:, :ww]
    else:
        paper(img, 6, dy + 2, 50, 34, L, "b23a2e"); paper(img, W - 56, dy + 2, 50, 34, L[1:], "4d7a3a")
        rubber(img, 58, dy - 3, "4d7a3a", "2c4a21"); rubber(img, W - 76, dy - 3, "b23a2e", "6d2019")
    # 심사관의 뒷모습
    s = head_s
    hx = (X - cx) / s; hy = (Y - head_y) / s
    head = (np.abs(hx / 0.98) ** 2.4 + np.abs((hy - 0.02) / 1.18) ** 2.4) < 1
    head |= (np.hypot((np.abs(hx) - 1.0) / 0.2, (hy - 0.22) / 0.34) < 1)                     # 귀
    head |= (np.abs(hx) < 0.55 + np.clip(hy - 1.1, 0, 9) * 0.25) & (hy > 0.7) & (hy < 1.8)          # 목
    sh = 1.42 + 0.62 * np.clip(np.abs(hx) / 2.7, 0, 1) ** 2.6
    body = (hy > sh) & (np.abs(hx) < 2.75 + np.clip(hy - 2, 0, 9) * 0.1)
    fig = head | body
    put(img, grow(fig, 1), rgb("05070a"))
    put(img, fig, rgb("0b0f14"))
    hair = head & (hy < 0.62 + 0.1 * np.sin(hx * 9)) & (np.abs(hx) < 1.0)
    put(img, hair, ramp(0.25 + 0.3 * np.sin(hx * 7 + hy * 2) - hy * 0.25, ["0b0d11", "14161b", "20222a"]))
    put(img, body, ramp(0.55 - (hy - sh) * 0.7, ["0b1013", "121b1e", "1c2a2d"]))
    # 화면 빛을 받은 가장자리
    up = fig.copy(); up[1:] &= ~fig[:-1]
    side = fig.copy(); side[:, 1:] &= ~fig[:, :-1]
    s2 = fig.copy(); s2[:, :-1] &= ~fig[:, 1:]
    rim = up | ((side | s2) & (hy < 0.6))
    put(img, rim, rgb("e8a63f"))
    r2 = np.zeros_like(rim); r2[1:] = rim[:-1]; put(img, r2 & fig & ~rim, rgb("7d5424"))
    seam = body & (np.abs(hx) < 0.03) ; put(img, seam, rgb("0a0e11"))
    # 로고 (가장 위)
    for s_, y, sc in lines:
        logo(img, s_, cx, y, sc)
    # 가장자리 어둡게
    vg = np.clip(1.28 - 0.62 * np.hypot((X - cx) / (W / 2), (Y - H / 2) / (H / 2)) ** 2.2, 0.45, 1)
    th = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
    vg = np.floor(vg * 8 + th) / 8
    img *= np.clip(vg, 0, 1)[:, :, None]
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))


wide = scene(480, 270, (52, 8, 428, 222), (240, 74, 104, 38), [("THE MODERATOR", 126, 3)], 206, 21)
sq = scene(270, 270, (3, 8, 267, 222), (135, 66, 84, 32), [("THE", 107, 2), ("MODERATOR", 133, 3)], 206, 20)
wide.resize((1920, 1080), Image.NEAREST).save(os.path.join(HERE, "keyart_16x9.png"), optimize=True)
for n, im, s in (("16x9", wide, (1920, 1080)), ("1x1", sq, (1080, 1080))):      # 용량 제한이 있을 때 쓰는 JPG
    im.resize(s, Image.NEAREST).save(os.path.join(HERE, "keyart_%s.jpg" % n), quality=95, subsampling=0)
sq.resize((1080, 1080), Image.NEAREST).save(os.path.join(HERE, "keyart_1x1.png"), optimize=True)
